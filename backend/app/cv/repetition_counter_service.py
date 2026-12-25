"""Comptage de répétitions et détection de phases par machine à états avec hystérésis.

Le compteur fonctionne sur une série d'angles lissée et horodatée. Un cycle n'est
compté que si l'articulation atteint la zone fléchie (plusieurs trames consécutives)
puis revient complètement en position étendue. Les tentatives incomplètes sont
signalées sans être comptées.
"""

MIN_FRAMES_IN_ZONE = 2


def count_repetitions(
    angles: list[float | None],
    times: list[float],
    *,
    extended_angle: float,
    movement_start: float,
    flexed_angle: float,
) -> dict:
    phase = "ready"
    flexed_frames = 0
    extended_frames = 0
    reps: list[dict] = []
    incomplete_attempts = 0
    cycle_start: float | None = None
    cycle_min: float | None = None
    cycle_max: float | None = None
    timeline: list[str] = []
    valid_min: float | None = None
    valid_max: float | None = None

    for index, raw_angle in enumerate(angles):
        if raw_angle is None:
            timeline.append(phase)
            continue
        angle = float(raw_angle)
        time_value = float(times[index]) if index < len(times) else float(index)
        valid_min = angle if valid_min is None else min(valid_min, angle)
        valid_max = angle if valid_max is None else max(valid_max, angle)

        if phase == "ready":
            if angle < movement_start:
                phase = "descending"
                cycle_start = time_value
                cycle_min = angle
                cycle_max = angle
                flexed_frames = 0
                extended_frames = 0
        elif phase == "descending":
            cycle_min = angle if cycle_min is None else min(cycle_min, angle)
            cycle_max = angle if cycle_max is None else max(cycle_max, angle)
            if angle <= flexed_angle:
                flexed_frames += 1
                if flexed_frames >= MIN_FRAMES_IN_ZONE:
                    phase = "flexed"
                    extended_frames = 0
            else:
                flexed_frames = 0
                if angle >= extended_angle:
                    incomplete_attempts += 1
                    phase = "ready"
                    cycle_start = None
                    cycle_min = None
                    cycle_max = None
        elif phase == "flexed":
            cycle_min = angle if cycle_min is None else min(cycle_min, angle)
            cycle_max = angle if cycle_max is None else max(cycle_max, angle)
            if angle >= extended_angle:
                extended_frames += 1
                if extended_frames >= MIN_FRAMES_IN_ZONE:
                    start_value = cycle_start if cycle_start is not None else time_value
                    min_value = cycle_min if cycle_min is not None else angle
                    max_value = cycle_max if cycle_max is not None else angle
                    reps.append(
                        {
                            "index": len(reps) + 1,
                            "startSeconds": round(start_value, 2),
                            "endSeconds": round(time_value, 2),
                            "durationSeconds": round(max(0.0, time_value - start_value), 2),
                            "minAngle": round(min_value, 1),
                            "maxAngle": round(max_value, 1),
                            "amplitudeDegrees": round(max(0.0, max_value - min_value), 1),
                        }
                    )
                    phase = "ready"
                    flexed_frames = 0
                    extended_frames = 0
                    cycle_start = None
                    cycle_min = None
                    cycle_max = None
            else:
                extended_frames = 0
        timeline.append(phase)

    amplitude = None
    if valid_min is not None and valid_max is not None:
        amplitude = round(max(0.0, valid_max - valid_min), 1)

    return {
        "repetitions": len(reps),
        "reps": reps,
        "incompleteAttempts": incomplete_attempts,
        "minAngle": None if valid_min is None else round(valid_min, 1),
        "maxAngle": None if valid_max is None else round(valid_max, 1),
        "amplitudeDegrees": amplitude,
        "timeline": timeline,
    }


def hold_seconds(valid_flags: list[bool], times: list[float]) -> float:
    """Durée cumulée (secondes) des périodes consécutives où la posture est valide."""
    total = 0.0
    hold_start: float | None = None
    last_time: float | None = None
    for index, is_valid in enumerate(valid_flags):
        current = float(times[index]) if index < len(times) else float(index)
        if is_valid:
            if hold_start is None:
                hold_start = current
            last_time = current
        elif hold_start is not None and last_time is not None:
            total += max(0.0, last_time - hold_start)
            hold_start = None
            last_time = None
    if hold_start is not None and last_time is not None:
        total += max(0.0, last_time - hold_start)
    return round(total, 2)
