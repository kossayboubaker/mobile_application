"""Reconnaissance d'exercice à partir d'une séquence de points articulaires.

Méthode v1 : règles géométriques déterministes (amplitude des angles, orientation
du corps, asymétrie gauche/droite). Ce n'est pas un modèle ML entraîné : les scores
sont des indices de confiance heuristiques, documentés comme tels.
"""

from . import pose_service
from .specs import EXERCISES

METHOD = "heuristique_geometrique_v1"


def _range(values: list[float | None]) -> float | None:
    present = [value for value in values if value is not None]
    if len(present) < 2:
        return None
    return max(present) - min(present)


def _mean(values: list[float | None]) -> float | None:
    present = [value for value in values if value is not None]
    if not present:
        return None
    return sum(present) / len(present)


def extract_features(frames: list[dict[str, dict]]) -> dict:
    knee_left: list[float | None] = []
    knee_right: list[float | None] = []
    elbow_left: list[float | None] = []
    elbow_right: list[float | None] = []
    body: list[float | None] = []
    torso: list[float | None] = []
    upper_arm: list[float | None] = []
    orientations: list[str | None] = []
    knee_asymmetry: list[float | None] = []

    for frame in frames:
        # asymétrie : angle gauche et droit calculés séparément
        left_knee = _side_angle(frame, "left", ("Hip", "Knee", "Ankle"))
        right_knee = _side_angle(frame, "right", ("Hip", "Knee", "Ankle"))
        knee_left.append(left_knee)
        knee_right.append(right_knee)
        if left_knee is not None and right_knee is not None:
            knee_asymmetry.append(abs(left_knee - right_knee))
        elbow = _both_side_angle(frame, ("Shoulder", "Elbow", "Wrist"))
        elbow_left.append(elbow[0])
        elbow_right.append(elbow[1])
        body.append(pose_service.body_alignment(frame))
        torso.append(pose_service.torso_angle(frame))
        upper_arm.append(pose_service.upper_arm_angle(frame))
        orientations.append(pose_service.body_orientation(frame))

    known_orientations = [item for item in orientations if item is not None]
    horizontal_share = (
        sum(1 for item in known_orientations if item == "horizontal") / len(known_orientations)
        if known_orientations
        else 0.0
    )
    vertical_share = 1.0 - horizontal_share if known_orientations else 0.0

    knee_series = [a if a is not None else b for a, b in zip(knee_left, knee_right)]
    elbow_series = [a if a is not None else b for a, b in zip(elbow_left, elbow_right)]

    return {
        "kneeRange": _range(knee_series),
        "elbowRange": _range(elbow_series),
        "bodyAlignmentMean": _mean(body),
        "bodyAlignmentMin": min((v for v in body if v is not None), default=None),
        "torsoMean": _mean(torso),
        "torsoRange": _range(torso),
        "upperArmRange": _range(upper_arm),
        "orientationHorizontalShare": round(horizontal_share, 3),
        "orientationVerticalShare": round(vertical_share, 3),
        "kneeAsymmetryMax": max((v for v in knee_asymmetry if v is not None), default=0.0),
        "samples": len(frames),
    }


def _side_angle(frame: dict, side: str, chain: tuple[str, str, str]) -> float | None:
    start, vertex, end = chain
    points = [
        frame.get(f"{side}{start}"),
        frame.get(f"{side}{vertex}"),
        frame.get(f"{side}{end}"),
    ]
    if any(point is None for point in points):
        return None
    if min(point["confidence"] for point in points) < 0.55:  # type: ignore[index]
        return None
    angle = pose_service.joint_angle(points[0], points[1], points[2])  # type: ignore[arg-type]
    return angle if angle == angle else None


def _both_side_angle(frame: dict, chain: tuple[str, str, str]) -> tuple[float | None, float | None]:
    return (
        _side_angle(frame, "left", chain),
        _side_angle(frame, "right", chain),
    )


def recognize_exercise(frames: list[dict[str, dict]]) -> dict:
    features = extract_features(frames)
    knee_range = features["kneeRange"] or 0.0
    elbow_range = features["elbowRange"] or 0.0
    upper_arm_range = features["upperArmRange"] or 0.0
    asym = features["kneeAsymmetryMax"] or 0.0
    body_mean = features["bodyAlignmentMean"] or 0.0
    horizontal = features["orientationHorizontalShare"]
    vertical = features["orientationVerticalShare"]

    scores: dict[str, float] = {}

    if vertical >= 0.5 and knee_range >= 30:
        squat_score = 0.6 * min(1.0, (knee_range - 30) / 40) + 0.2 * (1.0 - min(1.0, asym / 25)) + 0.2 * vertical
        lunge_score = 0.55 * min(1.0, (knee_range - 30) / 40) + 0.45 * min(1.0, asym / 45)
        scores["squat"] = round(squat_score, 3)
        scores["lunge"] = round(lunge_score, 3)

    if horizontal >= 0.5:
        if elbow_range >= 30:
            scores["push_up"] = round(
                0.5 * min(1.0, (elbow_range - 30) / 50)
                + 0.3 * horizontal
                + (0.2 if body_mean >= 140 else 0.05),
                3,
            )
        else:
            scores["plank"] = round(
                0.55 * min(1.0, max(0.0, (body_mean - 140) / 30))
                + 0.25 * horizontal
                + 0.2 * (1.0 - min(1.0, elbow_range / 40)),
                3,
            )

    if vertical >= 0.5 and elbow_range >= 30:
        curl_score = (
            0.5 * min(1.0, (elbow_range - 30) / 50)
            + 0.3 * (1.0 - min(1.0, upper_arm_range / 30))
            + 0.2 * vertical
        )
        press_score = (
            0.4 * min(1.0, (elbow_range - 30) / 50)
            + 0.4 * min(1.0, max(0.0, (upper_arm_range - 20) / 55))
            + 0.2 * vertical
        )
        scores["biceps_curl"] = round(curl_score, 3)
        scores["shoulder_press"] = round(press_score, 3)

    best_id = max(scores, key=scores.get) if scores else None
    best_score = scores.get(best_id, 0.0) if best_id else 0.0
    recognized = best_id is not None and best_score >= 0.5
    return {
        "recognized": recognized,
        "exerciseId": best_id if recognized else None,
        "exerciseName": EXERCISES[best_id]["name_fr"] if recognized and best_id else None,
        "confidence": round(best_score, 3),
        "scores": scores,
        "features": features,
        "method": METHOD,
    }
