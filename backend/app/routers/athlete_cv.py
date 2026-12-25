"""Endpoints FastAPI — Computer Vision & 3D Fitness (Phase 5, additifs)."""

import os
import tempfile
from pathlib import Path

from fastapi import APIRouter, Depends, File, Form, Request, UploadFile

from ..cv import (
    anatomy_3d_service,
    exercise_recognition_service,
    history_service,
    movement_analysis_service,
    pose_service,
    video_analysis_service,
)
from ..cv.specs import DISCLAIMER, EXERCISES, exercise_ids, get_spec
from ..errors import ApiError
from ..security import require_user
from ..serialization import ok, read_json_body

router = APIRouter(tags=["athlete-cv"])

MAX_FRAMES = 6000
DEFAULT_FRAME_RATE = 10.0
UPLOAD_CHUNK = 1024 * 1024


def _exercise_payload(spec: dict) -> dict:
    return {
        "id": spec["id"],
        "nameFr": spec["name_fr"],
        "camera": spec["camera"],
        "description": spec["description"],
        "chainLabel": spec["chain_label"],
        "isometric": spec["isometric"],
        "targetAmplitude": spec["target_amplitude"],
        "tempoMinSeconds": spec["tempo_min_seconds"],
        "thresholds": {
            "extendedAngle": spec["extended_angle"],
            "movementStart": spec["movement_start"],
            "flexedAngle": spec["flexed_angle"],
        },
        "muscles": spec["muscles"],
        "tips": list(spec["tips"]),
        "errors": [{"code": code, "label": label} for code, label in spec["errors"].items()],
    }


@router.get("/athlete/cv/exercises")
def read_exercises(user: dict = Depends(require_user)):
    return ok(
        {
            "items": [_exercise_payload(EXERCISES[exercise_id]) for exercise_id in exercise_ids()],
            "method": exercise_recognition_service.METHOD,
            "disclaimer": DISCLAIMER,
            "videoAnalysis": video_analysis_service.availability(),
        }
    )


@router.get("/athlete/cv/anatomy")
def read_anatomy(user: dict = Depends(require_user)):
    return ok(anatomy_3d_service.get_anatomy(None))


@router.get("/athlete/cv/anatomy/{exercise_id}")
def read_anatomy_for_exercise(exercise_id: str, user: dict = Depends(require_user)):
    return ok(anatomy_3d_service.get_anatomy(exercise_id))


def _parse_frames(raw_frames, frame_rate: float) -> tuple[list[dict[str, dict]], list[float]]:
    if not isinstance(raw_frames, list):
        raise ApiError(400, "Liste de trames requise (frames).")
    if len(raw_frames) > MAX_FRAMES:
        raise ApiError(400, f"Trop de trames ({MAX_FRAMES} maximum par analyse).")
    frames: list[dict[str, dict]] = []
    times: list[float] = []
    for index, item in enumerate(raw_frames):
        if not isinstance(item, dict):
            raise ApiError(400, "Trame invalide (objet attendu).")
        raw_time = item.get("t")
        if raw_time is None:
            time_value = index / frame_rate
        else:
            if isinstance(raw_time, bool) or not isinstance(raw_time, (int, float)):
                raise ApiError(400, "Horodatage de trame invalide.")
            time_value = float(raw_time)
            if time_value != time_value or time_value < 0:
                raise ApiError(400, "Horodatage de trame invalide.")
        landmarks = item.get("landmarks")
        source = landmarks if isinstance(landmarks, dict) else {
            key: value for key, value in item.items() if key not in ("t", "landmarks")
        }
        frames.append(pose_service.parse_frame(source))
        times.append(time_value)
    return frames, times


@router.post("/athlete/cv/analyze")
async def analyze_sequence(request: Request, user: dict = Depends(require_user)):
    body = await read_json_body(request)
    raw_exercise = body.get("exerciseId")
    exercise_id = None
    if raw_exercise not in (None, ""):
        spec = get_spec(str(raw_exercise))
        if spec is None:
            raise ApiError(400, f"Exercice inconnu : {raw_exercise}.")
        exercise_id = spec["id"]
    frame_rate = body.get("frameRate", DEFAULT_FRAME_RATE)
    if isinstance(frame_rate, bool) or not isinstance(frame_rate, (int, float)) or not (1 <= frame_rate <= 120):
        raise ApiError(400, "Cadence d'images invalide (1 à 120 i/s).")
    frames, times = _parse_frames(body.get("frames"), float(frame_rate))
    recognition = exercise_recognition_service.recognize_exercise(frames) if frames else None
    try:
        result = movement_analysis_service.analyze_sequence(
            frames, times, exercise_id=exercise_id, recognition=recognition
        )
    except ValueError as exc:
        raise ApiError(400, str(exc))
    result["source"] = "sequence"
    result["recognition"] = recognition or result.get("recognition")
    return ok(result)


@router.post("/athlete/cv/analyze-video")
async def analyze_video(
    file: UploadFile = File(...),
    exerciseId: str | None = Form(None),
    user: dict = Depends(require_user),
):
    suffix = video_analysis_service.validate_extension(file.filename)
    buffer = bytearray()
    while True:
        chunk = await file.read(UPLOAD_CHUNK)
        if not chunk:
            break
        buffer.extend(chunk)
        if len(buffer) > video_analysis_service.MAX_VIDEO_BYTES:
            await file.close()
            raise ApiError(413, "Vidéo trop volumineuse (25 Mo maximum).")
    await file.close()
    if not buffer:
        raise ApiError(400, "Fichier vidéo vide.")
    exercise_id = None
    if exerciseId not in (None, ""):
        spec = get_spec(str(exerciseId))
        if spec is None:
            raise ApiError(400, f"Exercice inconnu : {exerciseId}.")
        exercise_id = spec["id"]

    descriptor, temp_name = tempfile.mkstemp(prefix="se_cv_", suffix=suffix)
    temp_path = Path(temp_name)
    try:
        with os.fdopen(descriptor, "wb") as handle:
            handle.write(bytes(buffer))
        try:
            result = video_analysis_service.analyze_video_file(temp_path, exercise_id=exercise_id)
        except video_analysis_service.VideoAnalysisUnavailable as exc:
            raise ApiError(503, f"Analyse vidéo indisponible sur le serveur : {exc}")
    finally:
        try:
            temp_path.unlink()
        except OSError:
            pass
    return ok(result)


@router.get("/athlete/cv/sessions")
def read_sessions(request: Request, user: dict = Depends(require_user)):
    return ok(history_service.list_sessions(user, request.query_params))


@router.post("/athlete/cv/sessions")
async def create_session(request: Request, user: dict = Depends(require_user)):
    body = await read_json_body(request)
    return ok(history_service.create_session(user, body), status_code=201)


@router.get("/athlete/cv/sessions/{session_id}")
def read_session(session_id: str, user: dict = Depends(require_user)):
    return ok(history_service.get_session(user, session_id))


@router.delete("/athlete/cv/sessions/{session_id}")
def remove_session(session_id: str, user: dict = Depends(require_user)):
    return ok(history_service.delete_session(user, session_id))


@router.get("/athlete/cv/analytics")
def read_cv_analytics(request: Request, user: dict = Depends(require_user)):
    return ok(history_service.get_analytics(user, request.query_params))
