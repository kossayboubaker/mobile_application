"""Analyse du mouvement : phases, amplitude, erreurs techniques et qualité estimée.

Toutes les sorties sont déterministes et dérivées des angles articulaires. Le score
de qualité est une heuristique géométrique explicite (voir `_quality_score`), pas
une vérité clinique. Une répétition incomplète n'est jamais comptée.
"""

from . import exercise_recognition_service, pose_service, repetition_counter_service
from .repetition_counter_service import count_repetitions, hold_seconds
from .specs import DISCLAIMER, EXERCISES, get_spec

PHASE_LABELS = {
    "ready": "Position de départ",
    "descending": "Descente",
    "flexed": "Position basse",
}


def _smooth_with_gaps(values: list[float | None], window: int = 3) -> list[float | None]:
    result: list[float | None] = [None] * len(values)
    index = 0
    while index < len(values):
        if values[index] is None:
            index += 1
            continue
        end = index
        while end < len(values) and values[end] is not None:
            end += 1
        segment = [float(value) for value in values[index:end] if value is not None]
        smoothed = pose_service.smooth(segment, window)
        for offset, value in enumerate(smoothed):
            result[index + offset] = value
        index = end
    return result


def _quality_label(score: float | None) -> str | None:
    if score is None:
        return None
    if score >= 85:
        return "Très bon"
    if score >= 70:
        return "Bon"
    if score >= 50:
        return "Correct"
    return "À améliorer"


def _series_fraction(
    frames: list[dict[str, dict]],
    extractor,
    predicate,
) -> float | None:
    values = [extractor(frame) for frame in frames]
    present = [value for value in values if value is not None]
    if not present:
        return None
    return sum(1 for value in present if predicate(value)) / len(present)


def _error(code: str, spec: dict, count: int = 1) -> dict:
    return {
        "code": code,
        "label": spec["errors"].get(code, code),
        "count": max(1, int(count)),
    }


def _empty_result(message: str, recognized: bool = True, exercise_id: str | None = None) -> dict:
    spec = EXERCISES.get(exercise_id or "")
    return {
        "recognized": recognized,
        "exerciseId": exercise_id,
        "exerciseName": spec["name_fr"] if spec else None,
        "source": "sequence",
        "method": exercise_recognition_service.METHOD,
        "disclaimer": DISCLAIMER,
        "message": message,
        "repetitions": 0,
        "reps": [],
        "holdSeconds": 0.0 if spec and spec["isometric"] else None,
        "amplitudeDegrees": None,
        "minAngle": None,
        "maxAngle": None,
        "qualityScore": None,
        "qualityLabel": None,
        "errors": [],
        "advice": [],
        "confidence": None,
        "validFrames": 0,
        "totalFrames": 0,
        "durationSeconds": None,
        "incompleteAttempts": 0,
        "muscles": spec["muscles"] if spec else None,
    }


def analyze_sequence(
    frames: list[dict[str, dict]],
    times: list[float],
    exercise_id: str | None = None,
    recognition: dict | None = None,
) -> dict:
    total_frames = len(frames)
    if total_frames == 0:
        return _empty_result("Aucune trame exploitable fournie.")

    chosen_id = None
    if exercise_id:
        spec = get_spec(exercise_id)
        if spec is None:
            raise ValueError(f"Exercice inconnu : {exercise_id}.")
        chosen_id = spec["id"]
    else:
        recognition = recognition or exercise_recognition_service.recognize_exercise(frames)
        if not recognition.get("recognized"):
            result = _empty_result(
                "Mouvement non reconnu de façon fiable : place la caméra de profil ou de face "
                "avec le corps entier visible et réalise plusieurs répétitions.",
                recognized=False,
            )
            result["recognition"] = recognition
            result["totalFrames"] = total_frames
            return result
        chosen_id = recognition["exerciseId"]

    spec = EXERCISES[chosen_id]
    chain = spec["chain"]
    raw_angles: list[float | None] = []
    confidences: list[float] = []
    for frame in frames:
        result = pose_service.chain_angle(frame, chain)
        if result is None:
            raw_angles.append(None)
        else:
            raw_angles.append(result[0])
            confidences.append(result[1])

    valid_frames = len(confidences)
    duration = round(max(0.0, times[-1] - times[0]), 2) if len(times) >= 2 else None
    confidence = round(sum(confidences) / len(confidences), 2) if confidences else None

    if valid_frames < 3:
        result = _empty_result(
            "Trop peu de trames valides : vérifie le cadrage, la luminosité et la visibilité "
            "des articulations.",
            exercise_id=chosen_id,
        )
        result.update(
            {
                "totalFrames": total_frames,
                "validFrames": valid_frames,
                "confidence": confidence,
                "durationSeconds": duration,
                "recognition": recognition,
            }
        )
        return result

    smoothed = _smooth_with_gaps(raw_angles)
    if spec["isometric"]:
        result = _analyze_isometric(frames, smoothed, times, spec)
    else:
        result = _analyze_dynamic(frames, smoothed, times, spec)

    result.update(
        {
            "recognized": True,
            "exerciseId": chosen_id,
            "exerciseName": spec["name_fr"],
            "totalFrames": total_frames,
            "validFrames": valid_frames,
            "confidence": confidence,
            "durationSeconds": duration,
            "recognition": recognition,
        }
    )
    return result


def _analyze_isometric(
    frames: list[dict[str, dict]],
    smoothed: list[float | None],
    times: list[float],
    spec: dict,
) -> dict:
    alignments = [pose_service.body_alignment(frame) for frame in frames]
    flags: list[bool] = []
    for index, alignment in enumerate(alignments):
        elbow = smoothed[index]
        elbow_ok = elbow is None or 60.0 <= elbow <= 140.0
        flags.append(alignment is not None and alignment >= 155.0 and elbow_ok)
    duration_hold = hold_seconds(flags, times)
    alignment_values = [value for value in alignments if value is not None]
    align_mean = sum(alignment_values) / len(alignment_values) if alignment_values else None
    align_range = (
        max(alignment_values) - min(alignment_values) if len(alignment_values) >= 2 else 0.0
    )
    elbow_values = [value for value in smoothed if value is not None]
    elbow_mean = sum(elbow_values) / len(elbow_values) if elbow_values else None

    errors: list[dict] = []
    if align_mean is not None and align_mean < 155.0:
        errors.append(_error("alignement_hanches", spec))
    if elbow_mean is not None and (elbow_mean < 60.0 or elbow_mean > 140.0):
        errors.append(_error("epaule_non_alignee", spec))

    quality = None
    if duration_hold > 0 and align_mean is not None:
        alignment_score = max(0.0, min(1.0, (align_mean - 140.0) / 35.0))
        stability = max(0.0, 1.0 - min(1.0, align_range / 40.0))
        quality = round(100.0 * (0.75 * alignment_score + 0.25 * stability), 1)

    advice = [item["label"] for item in errors] + list(spec["tips"])
    if duration_hold <= 0:
        message = "Maintien non détecté : aligne épaules, hanches et chevilles."
    else:
        message = None
    return {
        "source": "sequence",
        "method": exercise_recognition_service.METHOD,
        "disclaimer": DISCLAIMER,
        "message": message,
        "repetitions": 0,
        "reps": [],
        "holdSeconds": duration_hold,
        "incompleteAttempts": 0,
        "meanRepAmplitudeDegrees": None,
        "amplitudeDegrees": None,
        "minAngle": round(min(elbow_values), 1) if elbow_values else None,
        "maxAngle": round(max(elbow_values), 1) if elbow_values else None,
        "qualityScore": quality,
        "qualityLabel": _quality_label(quality),
        "errors": errors,
        "advice": advice[:4],
        "muscles": spec["muscles"],
    }


def _analyze_dynamic(
    frames: list[dict[str, dict]],
    smoothed: list[float | None],
    times: list[float],
    spec: dict,
) -> dict:
    counter = count_repetitions(
        smoothed,
        times,
        extended_angle=spec["extended_angle"],
        movement_start=spec["movement_start"],
        flexed_angle=spec["flexed_angle"],
    )
    reps = counter["reps"]
    errors: list[dict] = []
    target = float(spec["target_amplitude"])
    mean_rep_amplitude = (
        sum(rep["amplitudeDegrees"] for rep in reps) / len(reps) if reps else None
    )
    measured_amplitude = mean_rep_amplitude
    if measured_amplitude is None and counter["amplitudeDegrees"] is not None:
        measured_amplitude = counter["amplitudeDegrees"]

    low_amplitude = (
        measured_amplitude is not None
        and measured_amplitude < target * float(spec["min_amplitude_ratio"])
    )
    if low_amplitude:
        errors.append(
            _error(
                "amplitude_insuffisante",
                spec,
                count=max(1, counter["incompleteAttempts"] or len(reps) or 1),
            )
        )
    elif counter["incompleteAttempts"] > 0 and reps == 0:
        errors.append(_error("amplitude_insuffisante", spec, count=counter["incompleteAttempts"]))

    code = spec["id"]
    if code in ("squat", "lunge"):
        lean_fraction = _series_fraction(
            frames, pose_service.torso_angle, lambda value: value < 70.0
        )
        if lean_fraction is not None and lean_fraction > 0.15:
            errors.append(_error("tronc_incline", spec, count=max(1, round(lean_fraction * 10))))
    elif code == "push_up":
        sag_fraction = _series_fraction(
            frames, pose_service.body_alignment, lambda value: value < 150.0
        )
        if sag_fraction is not None and sag_fraction > 0.15:
            errors.append(_error("alignement_hanches", spec, count=max(1, round(sag_fraction * 10))))
    elif code == "biceps_curl":
        arm_values = [
            value for value in (pose_service.upper_arm_angle(frame) for frame in frames) if value is not None
        ]
        if len(arm_values) >= 2 and (max(arm_values) - min(arm_values)) > 25.0:
            errors.append(_error("bras_oscillant", spec))
    elif code == "shoulder_press":
        torso_values = [
            value for value in (pose_service.torso_angle(frame) for frame in frames) if value is not None
        ]
        if torso_values and (sum(torso_values) / len(torso_values)) < 160.0:
            errors.append(_error("compensation_lombaire", spec))

    fast_reps = [rep for rep in reps if rep["durationSeconds"] < float(spec["tempo_min_seconds"])]
    if fast_reps:
        errors.append(_error("tempo_rapide", spec, count=len(fast_reps)))

    form_score = 1.0
    form_penalty_codes = {
        "tronc_incline",
        "alignement_hanches",
        "bras_oscillant",
        "compensation_lombaire",
    }
    if any(item["code"] in form_penalty_codes for item in errors):
        form_score -= 0.35
    if fast_reps and reps:
        form_score -= 0.15 * (len(fast_reps) / len(reps))
    form_score = max(0.0, min(1.0, form_score))

    quality = None
    message = None
    if counter["repetitions"] > 0 and measured_amplitude is not None:
        amplitude_ratio = max(0.0, min(1.0, measured_amplitude / target)) if target > 0 else 0.0
        quality = round(100.0 * (0.7 * amplitude_ratio + 0.3 * form_score), 1)
    else:
        message = (
            "Aucune répétition complète détectée : le score de qualité n'est pas calculé."
        )

    advice = [item["label"] for item in errors] + list(spec["tips"])
    return {
        "source": "sequence",
        "method": exercise_recognition_service.METHOD,
        "disclaimer": DISCLAIMER,
        "message": message,
        "repetitions": counter["repetitions"],
        "reps": reps,
        "holdSeconds": None,
        "amplitudeDegrees": counter["amplitudeDegrees"],
        "meanRepAmplitudeDegrees": None
        if mean_rep_amplitude is None
        else round(mean_rep_amplitude, 1),
        "minAngle": counter["minAngle"],
        "maxAngle": counter["maxAngle"],
        "qualityScore": quality,
        "qualityLabel": _quality_label(quality),
        "errors": errors,
        "advice": advice[:4],
        "incompleteAttempts": counter["incompleteAttempts"],
        "phases": {
            "ready": counter["timeline"].count("ready"),
            "descending": counter["timeline"].count("descending"),
            "flexed": counter["timeline"].count("flexed"),
        },
        "muscles": spec["muscles"],
    }


def evaluate_frame(frame: dict[str, dict], exercise_id: str) -> dict:
    """Évaluation d'une trame pour le retour temps réel (sans état)."""
    spec = get_spec(exercise_id)
    if spec is None:
        raise ValueError(f"Exercice inconnu : {exercise_id}.")
    result = pose_service.chain_angle(frame, spec["chain"])
    if result is None:
        return {
            "exerciseId": spec["id"],
            "available": False,
            "angleDegrees": None,
            "confidence": None,
            "phase": "Hors cadre",
            "feedback": "Repères articulaires mal visibles : repositionne la caméra.",
        }
    angle, confidence = result
    if spec["isometric"]:
        alignment = pose_service.body_alignment(frame)
        aligned = alignment is not None and alignment >= 155.0
        feedback = (
            "Alignement correct, maintiens la position."
            if aligned
            else "Réaligne épaules, hanches et chevilles."
        )
        phase = "Maintien" if aligned else "Correction"
    elif angle <= spec["flexed_angle"]:
        phase = "Position basse"
        feedback = spec["tips"][0]
    elif angle < spec["movement_start"]:
        phase = "Descente"
        feedback = "Mouvement en cours, contrôle le tempo."
    else:
        phase = "Position de départ"
        feedback = "Prêt pour la prochaine répétition."
    return {
        "exerciseId": spec["id"],
        "available": True,
        "angleDegrees": round(angle, 1),
        "confidence": round(confidence, 2),
        "phase": phase,
        "feedback": feedback,
    }
