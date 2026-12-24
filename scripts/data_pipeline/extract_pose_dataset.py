"""Extract pose landmarks and motion features from the prepared video dataset.

Uses MediaPipe PoseLandmarker (lite) with OpenCV frame sampling. Produces
per-clip temporal features (joint angles, kinematics, motion energy) and
compact angle series for repetition-cycle analysis.
"""

from __future__ import annotations

import json
import math
import sys
import time
from pathlib import Path
from typing import Any

import cv2
import mediapipe as mp
import numpy as np
from mediapipe.tasks import python as mpp
from mediapipe.tasks.python import vision

ROOT_DIR = Path(__file__).resolve().parents[2]
CATALOG_PATH = ROOT_DIR / "data" / "processed" / "video_catalog.json"
MODEL_PATH = ROOT_DIR / "data" / "raw" / "models" / "pose_landmarker_lite.task"
OUTPUT_PATH = ROOT_DIR / "data" / "processed" / "cv_pose_features.json"
MODEL_URL = (
    "https://storage.googleapis.com/mediapipe-models/pose_landmarker/"
    "pose_landmarker_lite/float16/latest/pose_landmarker_lite.task"
)
SAMPLES_PER_VIDEO = 24


def ensure_model() -> None:
    if MODEL_PATH.exists() and MODEL_PATH.stat().st_size > 100_000:
        return
    import urllib.request

    MODEL_PATH.parent.mkdir(parents=True, exist_ok=True)
    request = urllib.request.Request(MODEL_URL, headers={"User-Agent": "SportEnergy/1.0"})
    with urllib.request.urlopen(request, timeout=60) as response:
        MODEL_PATH.write_bytes(response.read())


def angle(a: np.ndarray, b: np.ndarray, c: np.ndarray) -> float:
    ba = a - b
    bc = c - b
    norm = np.linalg.norm(ba) * np.linalg.norm(bc)
    if norm < 1e-6:
        return float("nan")
    cosine = float(np.dot(ba, bc) / norm)
    return float(math.degrees(math.acos(max(-1.0, min(1.0, cosine)))))


def safe_angle(points: dict[int, tuple[float, float, float]], i: int, j: int, k: int) -> float:
    a, b, c = points.get(i), points.get(j), points.get(k)
    if a is None or b is None or c is None:
        return float("nan")
    if min(a[2], b[2], c[2]) < 0.25:
        return float("nan")
    return angle(np.array(a[:2]), np.array(b[:2]), np.array(c[:2]))


def nan_stats(values: list[float]) -> dict[str, float]:
    clean = [v for v in values if v is not None and math.isfinite(v)]
    if not clean:
        return {"mean": 0.0, "std": 0.0, "min": 0.0, "max": 0.0, "range": 0.0, "p10": 0.0, "p90": 0.0}
    arr = np.array(clean, dtype=float)
    return {
        "mean": round(float(arr.mean()), 2),
        "std": round(float(arr.std()), 2),
        "min": round(float(arr.min()), 2),
        "max": round(float(arr.max()), 2),
        "range": round(float(arr.max() - arr.min()), 2),
        "p10": round(float(np.percentile(arr, 10)), 2),
        "p90": round(float(np.percentile(arr, 90)), 2),
    }


def estimate_reps(series: list[float], visible_rate: float) -> dict[str, Any]:
    clean = [v for v in series if v is not None and math.isfinite(v)]
    if len(clean) < 6 or visible_rate < 0.3:
        return {"reps": 0, "amplitude_deg": 0.0, "confidence": 0.0}
    arr = np.array(clean, dtype=float)
    smoothed = arr
    baseline = float(np.median(smoothed))
    amplitude = float(arr.max() - arr.min())
    if amplitude < 15:
        return {"reps": 0, "amplitude_deg": round(amplitude, 1), "confidence": 0.0}
    # Count cycles as transitions through the baseline with a minimum excursion.
    min_excursion = max(10.0, 0.25 * amplitude)
    state = 0  # 0 unknown, 1 above, -1 below
    half_cycles = 0
    extreme = smoothed[0]
    for value in smoothed:
        if state >= 0:
            extreme = max(extreme, value) if state == 1 else value
        if state == 0:
            if value > baseline + min_excursion:
                state, extreme = 1, value
            elif value < baseline - min_excursion:
                state, extreme = -1, value
            continue
        if state == 1:
            extreme = max(extreme, value)
            if value < baseline - min_excursion:
                half_cycles += 1
                state, extreme = -1, value
        else:
            extreme = min(extreme, value)
            if value > baseline + min_excursion:
                half_cycles += 1
                state, extreme = 1, value
    reps = max(1, round(half_cycles / 2)) if half_cycles >= 1 else 0
    confidence = min(1.0, (amplitude / 70.0)) * visible_rate
    return {
        "reps": int(reps),
        "amplitude_deg": round(amplitude, 2),
        "confidence": round(float(confidence), 3),
    }


def process_video(path: Path, landmarker: vision.PoseLandmarker) -> dict[str, Any]:
    capture = cv2.VideoCapture(str(path))
    if not capture.isOpened():
        return {"ok": False, "error": "unreadable", "features": {}}
    try:
        frame_count = int(capture.get(cv2.CAP_PROP_FRAME_COUNT) or 0)
        fps = float(capture.get(cv2.CAP_PROP_FPS) or 30.0)
        if frame_count <= 0:
            return {"ok": False, "error": "no_frames", "features": {}}
        sample_count = min(SAMPLES_PER_VIDEO, frame_count)
        indices = np.linspace(0, frame_count - 1, sample_count).astype(int)
        step = max(1, frame_count // max(1, sample_count))

        angle_series: dict[str, list[float]] = {
            "elbow_l": [], "elbow_r": [], "shoulder_l": [], "shoulder_r": [],
            "hip_l": [], "hip_r": [], "knee_l": [], "knee_r": [],
        }
        visibility_series: list[float] = []
        wrist_y: list[float] = []
        ankle_y: list[float] = []
        wrist_range_series: list[float] = []
        hip_y: list[float] = []
        shoulder_y: list[float] = []
        torso_lengths: list[float] = []
        bbox_w: list[float] = []
        bbox_h: list[float] = []
        landmark_matrix: list[np.ndarray] = []
        pixel_motion: list[float] = []
        prev_gray: np.ndarray | None = None
        detected = 0

        key_indices = [0, 11, 12, 13, 14, 15, 16, 23, 24, 25, 26, 27, 28]
        for sample_idx, frame_idx in enumerate(indices):
            capture.set(cv2.CAP_PROP_POS_FRAMES, int(frame_idx))
            ok, frame = capture.read()
            if not ok or frame is None:
                continue
            small = cv2.resize(
                cv2.cvtColor(frame, cv2.COLOR_BGR2GRAY), (96, 54), interpolation=cv2.INTER_AREA
            ).astype(np.float32)
            if prev_gray is not None:
                pixel_motion.append(float(np.abs(small - prev_gray).mean()))
            prev_gray = small

            rgb = cv2.cvtColor(frame, cv2.COLOR_BGR2RGB)
            mp_image = mp.Image(image_format=mp.ImageFormat.SRGB, data=rgb)
            result = landmarker.detect(mp_image)
            if not result.pose_landmarks:
                for key in angle_series:
                    angle_series[key].append(float("nan"))
                visibility_series.append(0.0)
                landmark_matrix.append(np.full(33 * 3, np.nan))
                continue
            landmarks = result.pose_landmarks[0]
            detected += 1
            points: dict[int, tuple[float, float, float]] = {}
            vec = np.zeros(33 * 3, dtype=float)
            for idx, lm in enumerate(landmarks):
                points[idx] = (float(lm.x), float(lm.y), float(lm.visibility))
                vec[idx * 3 : idx * 3 + 3] = (lm.x, lm.y, lm.visibility)
            landmark_matrix.append(vec)
            visibility_series.append(float(np.mean([points[i][2] for i in key_indices if i in points])))

            angle_series["elbow_l"].append(safe_angle(points, 11, 13, 15))
            angle_series["elbow_r"].append(safe_angle(points, 12, 14, 16))
            angle_series["shoulder_l"].append(safe_angle(points, 13, 11, 23))
            angle_series["shoulder_r"].append(safe_angle(points, 14, 12, 24))
            angle_series["hip_l"].append(safe_angle(points, 11, 23, 25))
            angle_series["hip_r"].append(safe_angle(points, 12, 24, 26))
            angle_series["knee_l"].append(safe_angle(points, 23, 25, 27))
            angle_series["knee_r"].append(safe_angle(points, 24, 26, 28))

            shoulder_mid = np.array([(points[11][0] + points[12][0]) / 2, (points[11][1] + points[12][1]) / 2])
            hip_mid = np.array([(points[23][0] + points[24][0]) / 2, (points[23][1] + points[24][1]) / 2])
            torso = float(np.linalg.norm(shoulder_mid - hip_mid))
            torso_lengths.append(torso)
            if torso > 1e-4:
                wrist_y.append((points[15][1] + points[16][1]) / 2)
                ankle_y.append((points[27][1] + points[28][1]) / 2)
                hip_y.append(float(hip_mid[1]))
                shoulder_y.append(float(shoulder_mid[1]))
                wrist_y_points = [points[15][1], points[16][1]]
                wrist_range_series.append(max(wrist_y_points) - min(wrist_y_points))
            xs = [lm.x for lm in landmarks]
            ys = [lm.y for lm in landmarks]
            bbox_w.append(max(xs) - min(xs))
            bbox_h.append(max(ys) - min(ys))

        capture.release()
        detection_rate = detected / max(1, sample_count)
        visibility_mean = float(np.mean(visibility_series)) if visibility_series else 0.0

        features: dict[str, float] = {
            "detection_rate": round(detection_rate, 4),
            "visibility_mean": round(visibility_mean, 4),
            "pixel_motion_mean": round(float(np.mean(pixel_motion)), 3) if pixel_motion else 0.0,
            "pixel_motion_std": round(float(np.std(pixel_motion)), 3) if pixel_motion else 0.0,
            "pixel_motion_max": round(float(np.max(pixel_motion)), 3) if pixel_motion else 0.0,
            "torso_length_mean": round(float(np.mean(torso_lengths)), 4) if torso_lengths else 0.0,
            "torso_length_std": round(float(np.std(torso_lengths)), 4) if torso_lengths else 0.0,
            "bbox_width_std": round(float(np.std(bbox_w)), 4) if bbox_w else 0.0,
            "bbox_height_std": round(float(np.std(bbox_h)), 4) if bbox_h else 0.0,
        }
        angle_stats: dict[str, dict[str, float]] = {}
        for name, series in angle_series.items():
            stats = nan_stats(series)
            angle_stats[name] = stats
            for stat in ("mean", "std", "range", "min", "max"):
                features[f"{name}_{stat}"] = stats[stat]
        for name, series in (
            ("wrist_y", wrist_y), ("ankle_y", ankle_y), ("hip_y", hip_y),
            ("shoulder_y", shoulder_y), ("wrist_range_y", wrist_range_series),
        ):
            stats = nan_stats(series)
            for stat in ("mean", "std", "range"):
                features[f"{name}_{stat}"] = stats[stat]

        # Landmark displacement energy normalized by torso length.
        displacements: list[float] = []
        mean_vectors: list[np.ndarray] = []
        valid_vectors = [v for v in landmark_matrix if not np.isnan(v).all()]
        for i in range(1, len(valid_vectors)):
            delta = valid_vectors[i][: 33 * 3] - valid_vectors[i - 1][: 33 * 3]
            coords = delta.reshape(33, 3)[:25, :2]
            vis_mask = valid_vectors[i].reshape(33, 3)[:25, 2] > 0.25
            if vis_mask.any():
                magnitudes = np.linalg.norm(coords[vis_mask], axis=1)
                displacements.append(float(magnitudes.mean()))
        mean_torso = max(features["torso_length_mean"], 1e-3)
        if displacements:
            norm_disp = np.array(displacements) / mean_torso
            features["landmark_motion_mean"] = round(float(norm_disp.mean()), 4)
            features["landmark_motion_std"] = round(float(norm_disp.std()), 4)
            features["landmark_motion_max"] = round(float(norm_disp.max()), 4)
        else:
            features["landmark_motion_mean"] = 0.0
            features["landmark_motion_std"] = 0.0
            features["landmark_motion_max"] = 0.0

        reps: dict[str, Any] = {}
        for joint in ("knee", "elbow", "shoulder", "hip"):
            left = angle_series[f"{joint}_l"]
            right = angle_series[f"{joint}_r"]
            merged = []
            for l_val, r_val in zip(left, right):
                vals = [v for v in (l_val, r_val) if math.isfinite(v)]
                merged.append(float(np.mean(vals)) if vals else float("nan"))
            reps[joint] = estimate_reps(merged, detection_rate)
            reps[f"{joint}_l"] = estimate_reps(left, detection_rate)
            reps[f"{joint}_r"] = estimate_reps(right, detection_rate)

        return {
            "ok": True,
            "sampled_frames": sample_count,
            "detected_frames": detected,
            "features": features,
            "reps": reps,
            "series": {
                name: [None if not math.isfinite(v) else round(float(v), 1) for v in values]
                for name, values in angle_series.items()
            },
        }
    finally:
        try:
            capture.release()
        except Exception:
            pass


def main() -> int:
    ensure_model()
    catalog = json.loads(CATALOG_PATH.read_text(encoding="utf-8"))
    items = catalog["items"]
    base_options = mpp.BaseOptions(model_asset_path=str(MODEL_PATH))
    options = vision.PoseLandmarkerOptions(
        base_options=base_options,
        running_mode=vision.RunningMode.IMAGE,
        num_poses=1,
        min_pose_detection_confidence=0.4,
        min_pose_presence_confidence=0.4,
    )
    landmarker = vision.PoseLandmarker.create_from_options(options)
    output_items: list[dict[str, Any]] = []
    started = time.time()
    ok_count = 0
    try:
        for idx, item in enumerate(items):
            path = ROOT_DIR / item["local_file"]
            try:
                result = process_video(path, landmarker)
            except Exception as error:  # keep pipeline resilient per clip
                result = {"ok": False, "error": str(error), "features": {}}
            if result.get("ok"):
                ok_count += 1
            output_items.append(
                {
                    "video_id": item["video_id"],
                    "exercise_id": item["exercise_id"],
                    "filename": item["filename"],
                    "split": item["split"],
                    "category": item["category"],
                    "primary_muscles": item["primary_muscles"],
                    "exercise_name": item["exercise_name"],
                    "is_main": item["is_main"],
                    "pose_ok": bool(result.get("ok")),
                    "sampled_frames": result.get("sampled_frames", 0),
                    "detected_frames": result.get("detected_frames", 0),
                    "features": result.get("features", {}),
                    "reps": result.get("reps", {}),
                    "series": result.get("series", {}),
                }
            )
            if (idx + 1) % 10 == 0 or idx + 1 == len(items):
                print(
                    f"[{idx + 1}/{len(items)}] pose_ok={ok_count} "
                    f"elapsed={int(time.time() - started)}s",
                    flush=True,
                )
    finally:
        landmarker.close()

    payload = {
        "generated_at": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()),
        "extractor": "mediapipe PoseLandmarker lite + OpenCV",
        "sampled_frames_per_video": SAMPLES_PER_VIDEO,
        "total_videos": len(output_items),
        "pose_ok": ok_count,
        "items": output_items,
    }
    OUTPUT_PATH.write_text(json.dumps(payload, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    print(f"Pose features written: {OUTPUT_PATH} ({ok_count}/{len(output_items)} pose_ok)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
