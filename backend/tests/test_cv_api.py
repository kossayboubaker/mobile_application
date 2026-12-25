"""Tests API — Phase 5 Computer Vision & 3D Fitness (séquences synthétiques)."""

import math
import os
import tempfile

import pytest

from helpers import auth_header, cleanup_emails, register_user, unique_email


def _pt(x, y, confidence=0.92):
    return {"x": round(x, 5), "y": round(y, 5), "confidence": confidence}


def _knee_point(theta, hip=(0.5, 0.62), ankle=(0.5, 0.9), length=0.2):
    half = math.hypot(hip[0] - ankle[0], hip[1] - ankle[1]) / 2
    offset = math.sqrt(max(0.0, length * length - half * half))
    forward = min(half / math.tan(math.radians(theta) / 2), offset) if theta < 179.5 else 0.0
    return hip[0] + forward, (hip[1] + ankle[1]) / 2


def _squat_frame(theta, torso_deg=0.0):
    hip = (0.5, 0.62)
    ankle = (0.5, 0.9)
    knee = _knee_point(theta)
    angle = math.radians(torso_deg)
    shoulder = (hip[0] + 0.32 * math.sin(angle), hip[1] - 0.32 * math.cos(angle))
    return {
        "leftShoulder": _pt(*shoulder),
        "leftHip": _pt(*hip),
        "leftKnee": _pt(*knee),
        "leftAnkle": _pt(*ankle),
    }


def _lunge_frame(theta):
    hip = (0.5, 0.62)
    ankle = (0.5, 0.9)
    knee = _knee_point(theta)
    return {
        "leftShoulder": _pt(0.5, 0.30),
        "leftHip": _pt(*hip),
        "leftKnee": _pt(*knee),
        "leftAnkle": _pt(*ankle),
        "rightShoulder": _pt(0.5, 0.30),
        "rightHip": _pt(*hip),
        "rightKnee": _pt(0.5, 0.76),
        "rightAnkle": _pt(*ankle),
    }


def _push_frame(theta, sag=0.0):
    shoulder = (0.3, 0.6)
    hip = (0.5, 0.6 + sag)
    ankle = (0.75, 0.6)
    elbow = (0.3, 0.8)
    angle = math.radians(-90 + theta)
    wrist = (elbow[0] + 0.2 * math.cos(angle), elbow[1] + 0.2 * math.sin(angle))
    return {
        "leftShoulder": _pt(*shoulder),
        "leftElbow": _pt(*elbow),
        "leftWrist": _pt(*wrist),
        "leftHip": _pt(*hip),
        "leftAnkle": _pt(*ankle),
    }


def _curl_frame(theta):
    shoulder = (0.5, 0.35)
    hip = (0.5, 0.6)
    elbow = (0.5, 0.55)
    angle = math.radians(-90 + theta)
    wrist = (elbow[0] + 0.2 * math.cos(angle), elbow[1] + 0.2 * math.sin(angle))
    return {
        "leftShoulder": _pt(*shoulder),
        "leftHip": _pt(*hip),
        "leftElbow": _pt(*elbow),
        "leftWrist": _pt(*wrist),
    }


def _press_frame(theta):
    shoulder = (0.5, 0.40)
    hip = (0.5, 0.62)
    elbow = (0.5, 0.20) if theta > 150 else (0.63, 0.48)
    dx, dy = shoulder[0] - elbow[0], shoulder[1] - elbow[1]
    norm = math.hypot(dx, dy)
    ux, uy = dx / norm, dy / norm
    angle = math.radians(-theta)
    wrist = (
        elbow[0] + 0.16 * (ux * math.cos(angle) - uy * math.sin(angle)),
        elbow[1] + 0.16 * (ux * math.sin(angle) + uy * math.cos(angle)),
    )
    return {
        "leftShoulder": _pt(*shoulder),
        "leftHip": _pt(*hip),
        "leftElbow": _pt(*elbow),
        "leftWrist": _pt(*wrist),
    }


def _plank_frame(hip_y=0.6):
    return {
        "leftShoulder": _pt(0.3, 0.6),
        "leftElbow": _pt(0.3, 0.78),
        "leftWrist": _pt(0.42, 0.78),
        "leftHip": _pt(0.5, hip_y),
        "leftAnkle": _pt(0.75, 0.6),
    }


SQUAT_CYCLE = [170] * 5 + [160, 150, 140, 128, 116, 104, 96] + [90, 88, 90] + [104, 116, 128, 140, 150, 160, 168] + [170] * 4
PUSH_CYCLE = [170] * 5 + [158, 146, 134, 122, 110, 98, 90] + [86, 85, 86] + [98, 110, 122, 134, 146, 156, 168] + [170] * 4
CURL_CYCLE = [160] * 6 + [150, 132, 112, 92, 72, 50] + [45, 44, 45] + [72, 92, 112, 132, 148, 158] + [162] * 4
PRESS_CYCLE = [170] * 5 + [160, 148, 136, 124, 112, 100, 90] + [88, 87, 88] + [100, 112, 124, 136, 148, 160, 168] + [170] * 4


def _frames(builder, angles, step=0.1):
    return [{"t": round(index * step, 2), "landmarks": builder(angle)} for index, angle in enumerate(angles)]


def test_cv_endpoints_require_auth(client):
    for path in (
        "/api/athlete/cv/exercises",
        "/api/athlete/cv/anatomy",
        "/api/athlete/cv/anatomy/squat",
        "/api/athlete/cv/sessions",
        "/api/athlete/cv/analytics",
    ):
        assert client.get(path).status_code == 401, path
    assert client.post("/api/athlete/cv/analyze", json={"frames": []}).status_code == 401
    assert client.post("/api/athlete/cv/sessions", json={}).status_code == 401


def test_cv_exercises_and_anatomy(client):
    email = unique_email("cv-anatomy")
    try:
        token = register_user(client, email)["token"]
        headers = auth_header(token)

        response = client.get("/api/athlete/cv/exercises", headers=headers)
        assert response.status_code == 200, response.text
        data = response.json()
        ids = [item["id"] for item in data["items"]]
        assert ids == ["squat", "push_up", "biceps_curl", "shoulder_press", "lunge", "plank"]
        assert data["disclaimer"]
        assert "available" in data["videoAnalysis"]

        response = client.get("/api/athlete/cv/anatomy", headers=headers)
        assert response.status_code == 200, response.text
        anatomy = response.json()
        assert anatomy["model"]["asset"] == "assets/models/anatomy_body.glb"
        assert anatomy["model"]["nodeCount"] == 41
        groups = {item["id"]: item for item in anatomy["groups"]}
        assert len(groups) == 10
        assert set(groups) == {
            "chest",
            "back",
            "shoulders",
            "biceps",
            "triceps",
            "abs",
            "quadriceps",
            "hamstrings",
            "glutes",
            "calves",
        }
        for group in anatomy["groups"]:
            assert group["role"] == "inactive"
            assert group["gltfNodes"]
            assert group["muscles"]
            assert group["associatedExercises"]
        assert anatomy["exercise"] is None

        response = client.get("/api/athlete/cv/anatomy/squat", headers=headers)
        assert response.status_code == 200, response.text
        squat = response.json()
        roles = squat["exercise"]["roles"]
        assert roles["quadriceps"] == "primary"
        assert roles["glutes"] == "primary"
        assert roles["hamstrings"] == "secondary"
        assert roles["back"] == "secondary"
        assert roles["abs"] == "stabilizer"
        assert squat["exercise"]["associatedExercises"]
        first = squat["exercise"]["associatedExercises"][0]
        assert "squat" in first["name"].lower() and "hasVideo" in first
        assert any("squat" in item["name"].lower() for item in groups["quadriceps"]["associatedExercises"])

        assert client.get("/api/athlete/cv/anatomy/inconnu", headers=headers).status_code == 400
    finally:
        cleanup_emails([email])


def test_cv_analyze_squat_and_validation(client):
    email = unique_email("cv-squat")
    try:
        token = register_user(client, email)["token"]
        headers = auth_header(token)

        sequence = _frames(_squat_frame, SQUAT_CYCLE)
        response = client.post("/api/athlete/cv/analyze", json={"frames": sequence}, headers=headers)
        assert response.status_code == 200, response.text
        data = response.json()
        assert data["recognized"] is True
        assert data["exerciseId"] == "squat"
        assert data["repetitions"] == 1
        assert data["incompleteAttempts"] == 0
        assert data["meanRepAmplitudeDegrees"] is not None and data["meanRepAmplitudeDegrees"] >= 70
        assert data["amplitudeDegrees"] is not None
        assert data["qualityScore"] is not None and data["qualityScore"] >= 85
        assert data["errors"] == []
        assert data["phases"]["ready"] > 0 and data["phases"]["flexed"] > 0
        assert data["confidence"] is not None and 0.55 <= data["confidence"] <= 1.0
        assert data["validFrames"] == len(sequence)
        assert data["totalFrames"] == len(sequence)
        assert data["disclaimer"]
        assert data["recognition"]["exerciseId"] == "squat"
        assert data["recognition"]["confidence"] >= 0.5

        response = client.post(
            "/api/athlete/cv/analyze", json={"exerciseId": "squat", "frames": sequence}, headers=headers
        )
        assert response.status_code == 200
        assert response.json()["exerciseId"] == "squat"

        # Mauvais tronc : détection d'erreur sans inventer de score parfait
        lean_sequence = _frames(lambda angle: _squat_frame(angle, torso_deg=75), SQUAT_CYCLE)
        response = client.post(
            "/api/athlete/cv/analyze",
            json={"exerciseId": "squat", "frames": lean_sequence},
            headers=headers,
        )
        assert response.status_code == 200, response.text
        lean = response.json()
        assert "tronc_incline" in [item["code"] for item in lean["errors"]]
        assert lean["repetitions"] == 1
        assert lean["qualityScore"] < 100

        # Répétition incomplète : jamais comptée, aucun score de qualité inventé
        incomplete = [170] * 5 + [150, 130, 120, 115, 120, 135, 150, 160, 170, 170]
        response = client.post(
            "/api/athlete/cv/analyze",
            json={"exerciseId": "squat", "frames": _frames(_squat_frame, incomplete)},
            headers=headers,
        )
        assert response.status_code == 200, response.text
        partial = response.json()
        assert partial["repetitions"] == 0
        assert partial["incompleteAttempts"] >= 1
        assert partial["qualityScore"] is None
        assert "Aucune répétition complète" in partial["message"]

        # Validation
        assert client.post("/api/athlete/cv/analyze", json={"frames": "x"}, headers=headers).status_code == 400
        assert (
            client.post(
                "/api/athlete/cv/analyze", json={"exerciseId": "burpee", "frames": sequence}, headers=headers
            ).status_code
            == 400
        )
        assert (
            client.post("/api/athlete/cv/analyze", json={"frames": [1, 2]}, headers=headers).status_code == 400
        )
        assert (
            client.post(
                "/api/athlete/cv/analyze", json={"frames": [], "frameRate": 0}, headers=headers
            ).status_code
            == 400
        )
        assert (
            client.post(
                "/api/athlete/cv/analyze", json={"frames": [{"t": -1, "landmarks": {}}]}, headers=headers
            ).status_code
            == 400
        )
        assert (
            client.post(
                "/api/athlete/cv/analyze", json={"frames": [{}] * 6001}, headers=headers
            ).status_code
            == 400
        )
        empty = client.post("/api/athlete/cv/analyze", json={"frames": []}, headers=headers)
        assert empty.status_code == 200
        assert empty.json()["recognized"] is False or empty.json()["repetitions"] == 0
    finally:
        cleanup_emails([email])


@pytest.mark.parametrize(
    ("exercise_id", "builder", "cycle", "expected_key"),
    [
        ("push_up", _push_frame, PUSH_CYCLE, "repetitions"),
        ("biceps_curl", _curl_frame, CURL_CYCLE, "repetitions"),
        ("shoulder_press", _press_frame, PRESS_CYCLE, "repetitions"),
        ("lunge", _lunge_frame, SQUAT_CYCLE, "repetitions"),
    ],
)
def test_cv_analyze_dynamic_exercises(client, exercise_id, builder, cycle, expected_key):
    email = unique_email(f"cv-{exercise_id}")
    try:
        token = register_user(client, email)["token"]
        headers = auth_header(token)
        sequence = _frames(builder, cycle)
        response = client.post("/api/athlete/cv/analyze", json={"frames": sequence}, headers=headers)
        assert response.status_code == 200, response.text
        data = response.json()
        assert data["recognized"] is True, data.get("recognition")
        assert data["exerciseId"] == exercise_id
        assert data[expected_key] == 1
        assert data["qualityScore"] is not None and data["qualityScore"] > 0
        assert data["meanRepAmplitudeDegrees"] is not None and data["meanRepAmplitudeDegrees"] > 30
    finally:
        cleanup_emails([email])


def test_cv_analyze_plank_isometric(client):
    email = unique_email("cv-plank")
    try:
        token = register_user(client, email)["token"]
        headers = auth_header(token)
        good = [{"t": round(index * 0.1, 2), "landmarks": _plank_frame()} for index in range(40)]
        response = client.post("/api/athlete/cv/analyze", json={"frames": good}, headers=headers)
        assert response.status_code == 200, response.text
        data = response.json()
        assert data["recognized"] is True
        assert data["exerciseId"] == "plank"
        assert data["repetitions"] == 0
        assert data["holdSeconds"] >= 3.0
        assert data["qualityScore"] is not None
        assert data["meanRepAmplitudeDegrees"] is None
        assert data["errors"] == []

        bad = [{"t": round(index * 0.1, 2), "landmarks": _plank_frame(hip_y=0.7)} for index in range(20)]
        response = client.post(
            "/api/athlete/cv/analyze", json={"exerciseId": "plank", "frames": bad}, headers=headers
        )
        assert response.status_code == 200, response.text
        sagging = response.json()
        assert sagging["holdSeconds"] == 0.0
        assert sagging["qualityScore"] is None
        assert "alignement_hanches" in [item["code"] for item in sagging["errors"]]
        assert sagging["message"]
    finally:
        cleanup_emails([email])


def test_cv_sessions_history_analytics_and_isolation(client):
    email_a = unique_email("cv-history-a")
    email_b = unique_email("cv-history-b")
    try:
        token_a = register_user(client, email_a)["token"]
        token_b = register_user(client, email_b)["token"]
        headers_a = auth_header(token_a)
        headers_b = auth_header(token_b)

        response = client.post(
            "/api/athlete/cv/sessions",
            json={
                "exerciseId": "squat",
                "source": "live",
                "durationSeconds": 42.5,
                "repetitions": 12,
                "amplitudeDegrees": 82.0,
                "meanRepAmplitudeDegrees": 78.5,
                "qualityScore": 82.5,
                "qualityLabel": "Bon",
                "errors": [{"code": "amplitude_insuffisante", "label": "Descente trop courte", "count": 2}],
                "confidence": 0.87,
                "validFrames": 120,
                "totalFrames": 150,
                "incompleteAttempts": 1,
                "method": "heuristique_geometrique_v1",
                "modelVersion": "mlkit-pose-accurate-stream-v1",
            },
            headers=headers_a,
        )
        assert response.status_code == 201, response.text
        squat_session = response.json()
        assert squat_session["id"] and squat_session["exerciseName"] == "Squat"
        assert squat_session["repetitions"] == 12
        assert squat_session["errors"][0]["code"] == "amplitude_insuffisante"
        assert squat_session["startedAt"] and squat_session["endedAt"]

        response = client.post(
            "/api/athlete/cv/sessions",
            json={
                "exerciseId": "plank",
                "source": "video",
                "repetitions": 0,
                "holdSeconds": 32.0,
                "qualityScore": 74.0,
                "confidence": 0.8,
            },
            headers=headers_a,
        )
        assert response.status_code == 201, response.text
        plank_session = response.json()
        assert plank_session["exerciseId"] == "plank"

        response = client.get("/api/athlete/cv/sessions", headers=headers_a)
        assert response.status_code == 200
        listing = response.json()
        assert listing["total"] == 2
        assert {item["exerciseId"] for item in listing["items"]} == {"squat", "plank"}

        response = client.get("/api/athlete/cv/sessions?exerciseId=squat", headers=headers_a)
        assert response.json()["total"] == 1

        response = client.get(f"/api/athlete/cv/sessions/{squat_session['id']}", headers=headers_a)
        assert response.status_code == 200 and response.json()["repetitions"] == 12

        # Isolation : un autre utilisateur ne voit ni ne supprime la séance
        assert client.get(f"/api/athlete/cv/sessions/{squat_session['id']}", headers=headers_b).status_code == 404
        assert client.delete(f"/api/athlete/cv/sessions/{squat_session['id']}", headers=headers_b).status_code == 404
        assert client.get("/api/athlete/cv/sessions", headers=headers_b).json()["total"] == 0

        response = client.get("/api/athlete/cv/analytics?period=30d", headers=headers_a)
        assert response.status_code == 200, response.text
        analytics = response.json()
        assert analytics["empty"] is False
        summary = analytics["summary"]
        assert summary["sessions"] == 2
        assert summary["repetitions"] == 12
        assert summary["holdSeconds"] == 32.0
        assert abs(summary["averageQualityScore"] - 78.25) <= 0.1  # (82.5 + 74.0) / 2
        assert summary["averageAmplitudeDegrees"] == 78.5
        charts = analytics["charts"]
        assert len(charts["repsPerSession"]) == 2
        assert len(charts["holdPerSession"]) == 1
        assert len(charts["amplitudeOverTime"]) == 1
        assert len(charts["qualityOverTime"]) == 2
        assert charts["errorDistribution"][0]["code"] == "amplitude_insuffisante"
        assert charts["errorDistribution"][0]["count"] == 2
        breakdown = {item["exerciseId"]: item for item in charts["exerciseBreakdown"]}
        assert breakdown["squat"]["repetitions"] == 12 and breakdown["plank"]["holdSeconds"] == 32.0
        assert charts["heatmap"] and charts["heatmap"][0]["sessions"] >= 1
        assert analytics["comparison"]["previous"]["sessions"] == 0
        assert analytics["comparison"]["deltaPercent"]["sessions"] is None
        assert analytics["totals"]["sessionsInHistory"] == 2

        # Analytique vide pour l'autre utilisateur : aucun chiffre inventé
        other = client.get("/api/athlete/cv/analytics?period=30d", headers=headers_b).json()
        assert other["empty"] is True
        assert other["summary"]["sessions"] == 0
        assert other["summary"]["averageQualityScore"] is None
        assert other["summary"]["averageAmplitudeDegrees"] is None
        assert other["charts"]["heatmap"] == []
        assert other["message"]

        # Validation
        bad_payloads = [
            {"exerciseId": "burpee", "repetitions": 1},
            {"exerciseId": "squat", "repetitions": 0, "qualityScore": 80},
            {"exerciseId": "squat", "source": "magic"},
            {"exerciseId": "squat", "repetitions": -1},
            {"exerciseId": "squat", "qualityScore": 120},
            {"exerciseId": "squat", "errors": "oops"},
            {"exerciseId": "squat", "startedAt": "2026-12-20T10:00:00Z", "endedAt": "2026-12-19T10:00:00Z"},
        ]
        for payload in bad_payloads:
            assert (
                client.post("/api/athlete/cv/sessions", json=payload, headers=headers_a).status_code == 400,
                payload,
            )
        assert client.get("/api/athlete/cv/sessions/not-an-id", headers=headers_a).status_code == 404
        assert client.get("/api/athlete/cv/analytics?period=2y", headers=headers_a).status_code == 400

        response = client.delete(f"/api/athlete/cv/sessions/{squat_session['id']}", headers=headers_a)
        assert response.status_code == 200 and response.json()["deleted"] is True
        assert client.get(f"/api/athlete/cv/sessions/{squat_session['id']}", headers=headers_a).status_code == 404
    finally:
        cleanup_emails([email_a, email_b])


def _blank_video_bytes():
    cv2 = pytest.importorskip("cv2")
    import numpy as np

    path = os.path.join(tempfile.gettempdir(), f"se_cv_blank_{os.getpid()}.avi")
    writer = cv2.VideoWriter(path, cv2.VideoWriter_fourcc(*"MJPG"), 10, (160, 120))
    if not writer.isOpened():
        return None
    try:
        for index in range(10):
            writer.write(np.full((120, 160, 3), index * 20, dtype=np.uint8))
    finally:
        writer.release()
    try:
        with open(path, "rb") as handle:
            return handle.read()
    finally:
        os.unlink(path)


def test_cv_analyze_video_validation_and_blank_clip(client):
    email = unique_email("cv-video")
    try:
        token = register_user(client, email)["token"]
        headers = auth_header(token)

        response = client.post(
            "/api/athlete/cv/analyze-video",
            files={"file": ("notes.txt", b"bonjour", "text/plain")},
            headers=headers,
        )
        assert response.status_code == 400

        response = client.post(
            "/api/athlete/cv/analyze-video",
            files={"file": ("vide.mp4", b"", "video/mp4")},
            headers=headers,
        )
        assert response.status_code == 400

        response = client.post(
            "/api/athlete/cv/analyze-video",
            files={"file": ("corrompu.mp4", b"not a real video" * 10, "video/mp4")},
            headers=headers,
        )
        assert response.status_code == 400

        video = _blank_video_bytes()
        if video is None:
            pytest.skip("Codec vidéo indisponible pour générer un clip de test")
        response = client.post(
            "/api/athlete/cv/analyze-video",
            files={"file": ("blank.avi", video, "video/x-msvideo")},
            headers=headers,
        )
        if response.status_code == 503:
            assert "Analyse vidéo indisponible" in response.json()["error"]
        else:
            assert response.status_code == 200, response.text
            data = response.json()
            assert data["source"] == "video"
            assert data["video"]["analyzedFrames"] > 0
            assert data["video"]["framesWithPose"] == 0
            assert data["recognized"] is False
            assert data["repetitions"] == 0
            assert data["qualityScore"] is None
            assert data["recognition"]["exerciseId"] is None

        response = client.post(
            "/api/athlete/cv/analyze-video",
            files={"file": ("blank.avi", video, "video/x-msvideo")},
            data={"exerciseId": "squat"},
            headers=headers,
        )
        if response.status_code == 200:
            data = response.json()
            assert data["exerciseId"] == "squat"
            assert data["repetitions"] == 0
            assert data["qualityScore"] is None
            assert "Trop peu de trames valides" in data["message"]
        else:
            assert response.status_code == 503
    finally:
        cleanup_emails([email])
