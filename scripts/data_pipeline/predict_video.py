"""Predict the exercise category for a single video using the trained pose model.

Usage: python scripts/data_pipeline/predict_video.py path/to/video.mp4 [--json]
"""

from __future__ import annotations

import argparse
import json
from pathlib import Path
from typing import Any

import joblib
import numpy as np

import extract_pose_dataset as pose
import train_video_ml as training
from mediapipe.tasks import python as mpp
from mediapipe.tasks.python import vision

ROOT_DIR = Path(__file__).resolve().parents[2]
MODEL_PATH = ROOT_DIR / "data" / "processed" / "models" / "exercise_classifier.joblib"


def predict(video_path: Path, model_bundle: dict[str, Any]) -> dict[str, Any]:
    pose.ensure_model()
    options = vision.PoseLandmarkerOptions(
        base_options=mpp.BaseOptions(model_asset_path=str(pose.MODEL_PATH)),
        running_mode=vision.RunningMode.IMAGE,
        num_poses=1,
        min_pose_detection_confidence=0.4,
        min_pose_presence_confidence=0.4,
    )
    landmarker = vision.PoseLandmarker.create_from_options(options)
    try:
        result = pose.process_video(video_path, landmarker)
    finally:
        landmarker.close()
    if not result.get("ok"):
        return {"ok": False, "error": result.get("error", "pose_failed")}

    feature_names = model_bundle["feature_names"]
    features = result["features"]
    base_features = feature_names[: len(feature_names) - 5]
    matrix = training.build_matrix(
        [{"features": features}],
        base_features,
    )
    model = model_bundle["model"]
    probabilities = model.predict_proba(matrix)[0]
    classes = [str(c) for c in model.classes_]
    ranked = sorted(
        (
            {"category": label, "probability": round(float(prob), 4)}
            for label, prob in zip(classes, probabilities)
        ),
        key=lambda entry: entry["probability"],
        reverse=True,
    )
    return {
        "ok": True,
        "predicted_category": ranked[0]["category"],
        "confidence": ranked[0]["probability"],
        "probabilities": ranked,
        "detection_rate": features.get("detection_rate", 0.0),
        "reps": result.get("reps", {}),
        "features": features,
    }


def main() -> int:
    parser = argparse.ArgumentParser(description="Predict exercise category from pose features")
    parser.add_argument("video", type=Path)
    parser.add_argument("--json", action="store_true", help="Print the full JSON payload")
    args = parser.parse_args()
    if not args.video.exists():
        raise SystemExit(f"Video not found: {args.video}")
    if not MODEL_PATH.exists():
        raise SystemExit("Model missing; run extract_pose_dataset.py then train_video_ml.py first.")
    bundle = joblib.load(MODEL_PATH)
    prediction = predict(args.video, bundle)
    if args.json:
        print(json.dumps(prediction, ensure_ascii=False, indent=2))
    elif prediction.get("ok"):
        print(
            f"{args.video.name}: {prediction['predicted_category']} "
            f"({prediction['confidence']:.2%}) "
            f"pose_detection={prediction['detection_rate']:.0%}"
        )
    else:
        print(f"{args.video.name}: failed ({prediction.get('error')})")
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
