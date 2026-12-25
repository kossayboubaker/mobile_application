"""Service de pose : normalisation des points articulaires, angles et séries temporelles.

Entrée : landmarks nommés (leftShoulder, ... rightAnkle) au format normalisé
{x, y, confidence} comme ceux fournis par ML Kit côté téléphone ou MediaPipe côté
serveur. Les calculs sont déterministes et sans modèle supplémentaire.
"""

import math

from .specs import LANDMARK_NAMES, MIN_CONFIDENCE


def parse_point(raw) -> dict | None:
    if not isinstance(raw, dict):
        return None
    x = raw.get("x")
    y = raw.get("y")
    confidence = raw.get("confidence", 1.0)
    if not isinstance(x, (int, float)) or not isinstance(y, (int, float)):
        return None
    if not isinstance(confidence, (int, float)):
        confidence = 0.0
    if not (math.isfinite(x) and math.isfinite(y) and math.isfinite(confidence)):
        return None
    return {
        "x": float(x),
        "y": float(y),
        "confidence": max(0.0, min(1.0, float(confidence))),
    }


def parse_frame(raw) -> dict[str, dict]:
    """Retourne uniquement les points valides d'une trame."""
    if not isinstance(raw, dict):
        return {}
    landmarks = raw.get("landmarks", raw)
    if not isinstance(landmarks, dict):
        return {}
    parsed: dict[str, dict] = {}
    for name in LANDMARK_NAMES:
        point = parse_point(landmarks.get(name))
        if point is not None:
            parsed[name] = point
    return parsed


def joint_angle(first: dict, vertex: dict, last: dict) -> float:
    """Angle en degrés au sommet `vertex` formé par first-vertex-last (0..180)."""
    ax = first["x"] - vertex["x"]
    ay = first["y"] - vertex["y"]
    bx = last["x"] - vertex["x"]
    by = last["y"] - vertex["y"]
    dot = ax * bx + ay * by
    len_a = math.hypot(ax, ay)
    len_b = math.hypot(bx, by)
    if len_a == 0 or len_b == 0:
        return math.nan
    cosine = max(-1.0, min(1.0, dot / (len_a * len_b)))
    return math.degrees(math.acos(cosine))


def chain_angle(
    frame: dict[str, dict],
    chain: tuple[str, str, str],
) -> tuple[float, float] | None:
    """Meilleur angle (côté gauche ou droit) pour une chaîne (Début, Sommet, Fin).

    Retourne (angle, confiance minimale de la chaîne) ou None si aucun côté n'est
    suffisamment visible.
    """
    start, vertex, end = chain
    best: tuple[float, float] | None = None
    for side in ("left", "right"):
        names = (f"{side}{start}", f"{side}{vertex}", f"{side}{end}")
        points = [frame.get(name) for name in names]
        if any(point is None for point in points):
            continue
        confidence = min(point["confidence"] for point in points)  # type: ignore[index]
        if confidence < MIN_CONFIDENCE:
            continue
        angle = joint_angle(points[0], points[1], points[2])  # type: ignore[arg-type]
        if not math.isfinite(angle):
            continue
        if best is None or confidence > best[1]:
            best = (angle, confidence)
    return best


def body_alignment(frame: dict[str, dict]) -> float | None:
    """Alignement du corps : angle épaule-hanche-cheville (180 = parfaitement aligné)."""
    values: list[float] = []
    for side in ("left", "right"):
        shoulder = frame.get(f"{side}Shoulder")
        hip = frame.get(f"{side}Hip")
        ankle = frame.get(f"{side}Ankle")
        if shoulder is None or hip is None or ankle is None:
            continue
        if min(shoulder["confidence"], hip["confidence"], ankle["confidence"]) < MIN_CONFIDENCE:
            continue
        angle = joint_angle(shoulder, hip, ankle)
        if math.isfinite(angle):
            values.append(angle)
    if not values:
        return None
    return sum(values) / len(values)


def torso_angle(frame: dict[str, dict]) -> float | None:
    """Angle du tronc : épaule-hanche-genou (180 debout droit)."""
    result = chain_angle(frame, ("Shoulder", "Hip", "Knee"))
    return result[0] if result else None


def upper_arm_angle(frame: dict[str, dict]) -> float | None:
    """Angle du bras : hanche-épaule-coude (mesure l'oscillation du bras)."""
    result = chain_angle(frame, ("Hip", "Shoulder", "Elbow"))
    return result[0] if result else None


def body_orientation(frame: dict[str, dict]) -> str | None:
    """Orientation dominante du corps dans l'image : 'vertical', 'horizontal' ou None."""
    vectors: list[tuple[float, float]] = []
    for side in ("left", "right"):
        shoulder = frame.get(f"{side}Shoulder")
        hip = frame.get(f"{side}Hip")
        if shoulder is None or hip is None:
            continue
        vectors.append((hip["x"] - shoulder["x"], hip["y"] - shoulder["y"]))
    if not vectors:
        return None
    dx = sum(abs(v[0]) for v in vectors) / len(vectors)
    dy = sum(abs(v[1]) for v in vectors) / len(vectors)
    if dx == 0 and dy == 0:
        return None
    return "horizontal" if dx > dy else "vertical"


def mean_confidence(frame: dict[str, dict], names: tuple[str, ...] | None = None) -> float | None:
    selected = [frame[name] for name in (names or LANDMARK_NAMES) if name in frame]
    if not selected:
        return None
    return sum(point["confidence"] for point in selected) / len(selected)


def smooth(values: list[float], window: int = 3) -> list[float]:
    """Moyenne glissante simple (fenêtre centrée réduite aux bornes)."""
    if window <= 1 or not values:
        return list(values)
    result: list[float] = []
    half = window // 2
    for index in range(len(values)):
        start = max(0, index - half)
        end = min(len(values), index + half + 1)
        chunk = values[start:end]
        result.append(sum(chunk) / len(chunk))
    return result


def extract_series(
    frames: list[dict[str, dict]],
    chain: tuple[str, str, str],
) -> tuple[list[float | None], list[float]]:
    """Série d'angles (None si trame non exploitable) et confiances associées."""
    angles: list[float | None] = []
    confidences: list[float] = []
    for frame in frames:
        result = chain_angle(frame, chain)
        if result is None:
            angles.append(None)
        else:
            angles.append(result[0])
            confidences.append(result[1])
    return angles, confidences
