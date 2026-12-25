"""Analyse d'une vidéo enregistrée avec MediaPipe Pose Landmarker (lite, local).

Le modèle `data/raw/models/pose_landmarker_lite.task` (Apache-2.0) est exécuté
localement sur le serveur FastAPI : aucune vidéo n'est stockée de façon
permanente (fichier temporaire supprimé après analyse) et les résultats ne
contiennent que des métriques agrégées. Si MediaPipe ou le modèle est absent,
l'endpoint retourne une erreur 503 explicite plutôt qu'une valeur simulée.
"""

from pathlib import Path

from ..errors import ApiError
from . import movement_analysis_service
from .specs import get_spec

REPO_ROOT = Path(__file__).resolve().parents[3]
MODEL_PATH = REPO_ROOT / "data" / "raw" / "models" / "pose_landmarker_lite.task"

MAX_VIDEO_BYTES = 25 * 1024 * 1024
MAX_VIDEO_SECONDS = 60.0
MAX_ANALYZED_FRAMES = 600
DEFAULT_SAMPLE_FPS = 5.0
ALLOWED_EXTENSIONS = (".mp4", ".mov", ".m4v", ".webm", ".avi", ".mkv")
PIPELINE = "mediapipe_pose_landmarker_lite_video"

# Indices MediaPipe Pose (33 points) -> noms normalisés de l'application.
MP_INDEX = {
    "leftShoulder": 11,
    "rightShoulder": 12,
    "leftElbow": 13,
    "rightElbow": 14,
    "leftWrist": 15,
    "rightWrist": 16,
    "leftHip": 23,
    "rightHip": 24,
    "leftKnee": 25,
    "rightKnee": 26,
    "leftAnkle": 27,
    "rightAnkle": 28,
}


class VideoAnalysisUnavailable(RuntimeError):
    pass


def _load_runtime():
    if not MODEL_PATH.exists():
        raise VideoAnalysisUnavailable("Modèle Pose Landmarker absent du serveur.")
    try:
        import cv2
        import mediapipe as mp
        from mediapipe.tasks import python as mp_python
        from mediapipe.tasks.python import vision
    except Exception as exc:  # pragma: no cover - dépend de l'environnement
        raise VideoAnalysisUnavailable("MediaPipe ou OpenCV n'est pas installé sur le serveur.") from exc
    return cv2, mp, mp_python, vision


def availability() -> dict:
    try:
        _load_runtime()
        return {"available": True, "pipeline": PIPELINE, "model": MODEL_PATH.name}
    except VideoAnalysisUnavailable as exc:
        return {"available": False, "reason": str(exc), "pipeline": PIPELINE}


def validate_extension(filename: str | None) -> str:
    suffix = Path(str(filename or "")).suffix.lower()
    if suffix not in ALLOWED_EXTENSIONS:
        raise ApiError(400, "Format vidéo non pris en charge (MP4, MOV, WEBM, AVI ou MKV attendus).")
    return suffix


# Signatures de conteneurs vidéo autorisés (offset attendu, octets attendus).
_VIDEO_CONTAINER_SIGNATURES = (
    (4, b"ftyp"),                  # ISO BMFF : MP4, MOV, M4V
    (0, b"\x1a\x45\xdf\xa3"),      # EBML : WEBM, MKV
    (0, b"RIFF"),                  # RIFF : AVI
)


def looks_like_video(path: Path, probe_bytes: int = 16) -> bool:
    """Vérifie légèrement le conteneur du fichier, sans MediaPipe ni OpenCV.

    Rejette immédiatement un fichier manifestement invalide (400) avant de
    charger le runtime d'analyse, et sans dépendre de la disponibilité du
    modèle ou des bibliothèques sur le serveur.
    """
    try:
        with path.open("rb") as handle:
            header = handle.read(probe_bytes)
    except OSError:
        return False
    return any(header[offset : offset + len(sig)] == sig for offset, sig in _VIDEO_CONTAINER_SIGNATURES)


def landmarks_from_result(result) -> dict[str, dict]:
    poses = getattr(result, "pose_landmarks", None) or []
    if not poses:
        return {}
    landmarks = poses[0]
    frame: dict[str, dict] = {}
    for name, index in MP_INDEX.items():
        if index >= len(landmarks):
            continue
        landmark = landmarks[index]
        visibility = getattr(landmark, "visibility", 1.0)
        confidence = 1.0 if visibility is None else max(0.0, min(1.0, float(visibility)))
        frame[name] = {
            "x": float(landmark.x),
            "y": float(landmark.y),
            "confidence": confidence,
        }
    return frame


def analyze_video_file(
    path: Path,
    exercise_id: str | None = None,
    sample_fps: float = DEFAULT_SAMPLE_FPS,
) -> dict:
    if exercise_id:
        spec = get_spec(exercise_id)
        if spec is None:
            raise ApiError(400, f"Exercice inconnu : {exercise_id}.")
        exercise_id = spec["id"]

    if not looks_like_video(path):
        raise ApiError(400, "Vidéo illisible ou corrompue.")

    cv2, mp, mp_python, vision = _load_runtime()
    capture = cv2.VideoCapture(str(path))
    if not capture.isOpened():
        capture.release()
        raise ApiError(400, "Vidéo illisible ou corrompue.")

    detector = None
    try:
        fps = float(capture.get(cv2.CAP_PROP_FPS) or 0.0)
        frame_count = int(capture.get(cv2.CAP_PROP_FRAME_COUNT) or 0)
        duration = round(frame_count / fps, 2) if fps > 0 and frame_count > 0 else None
        if duration is not None and duration > MAX_VIDEO_SECONDS:
            raise ApiError(
                400,
                f"Vidéo trop longue ({duration:.0f} s) : {int(MAX_VIDEO_SECONDS)} secondes maximum.",
            )
        if fps <= 0 or fps > 240:
            fps = 0.0
        frame_step = max(1, int(round(fps / sample_fps))) if fps > 0 else 1
        effective_rate = fps / frame_step if fps > 0 else sample_fps

        options = vision.PoseLandmarkerOptions(
            base_options=mp_python.BaseOptions(model_asset_path=str(MODEL_PATH)),
            running_mode=vision.RunningMode.VIDEO,
            num_poses=1,
            min_pose_detection_confidence=0.5,
            min_pose_presence_confidence=0.5,
            min_tracking_confidence=0.5,
        )
        detector = vision.PoseLandmarker.create_from_options(options)

        frames: list[dict[str, dict]] = []
        times: list[float] = []
        frame_index = 0
        previous_timestamp = -1
        truncated = False
        while len(frames) < MAX_ANALYZED_FRAMES:
            ok, bgr = capture.read()
            if not ok:
                break
            time_value = frame_index / fps if fps > 0 else len(frames) / sample_fps
            if time_value > MAX_VIDEO_SECONDS:
                truncated = True
                break
            if frame_index % frame_step == 0:
                rgb = cv2.cvtColor(bgr, cv2.COLOR_BGR2RGB)
                mp_image = mp.Image(image_format=mp.ImageFormat.SRGB, data=rgb)
                timestamp_ms = max(previous_timestamp + 1, int(round(time_value * 1000)))
                previous_timestamp = timestamp_ms
                result = detector.detect_for_video(mp_image, timestamp_ms)
                frames.append(landmarks_from_result(result))
                times.append(round(time_value, 3))
            frame_index += 1
    finally:
        if detector is not None:
            detector.close()
        capture.release()

    if not frames:
        raise ApiError(400, "Aucune image exploitable dans la vidéo.")

    analysis = movement_analysis_service.analyze_sequence(frames, times, exercise_id=exercise_id)
    analysis["source"] = "video"
    analysis["pipeline"] = PIPELINE
    analysis["poseModel"] = "mediapipe_pose_landmarker_lite"
    analysis["video"] = {
        "durationSeconds": duration if duration is not None else round(times[-1] - times[0], 2),
        "fps": round(fps, 2) if fps > 0 else None,
        "sampleFps": round(effective_rate, 2),
        "analyzedFrames": len(frames),
        "framesWithPose": sum(1 for frame in frames if frame),
        "truncated": truncated,
    }
    if truncated:
        analysis["message"] = (
            (analysis.get("message") or "")
            + " Analyse limitée aux "
            + f"{int(MAX_VIDEO_SECONDS)} premières secondes de la vidéo."
        ).strip()
    return analysis
