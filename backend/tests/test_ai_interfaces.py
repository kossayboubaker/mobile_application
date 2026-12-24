import pytest

from app.services.ai_interfaces import SERVICES, ServiceNotIntegratedError
from helpers import auth_header, cleanup_emails, register_user, unique_email


def test_ai_capabilities_requires_auth_and_reports_not_integrated(client):
    assert client.get("/api/athlete/ai/capabilities").status_code == 401
    email = unique_email("f3-ai")
    try:
        token = register_user(client, email)["token"]
        response = client.get("/api/athlete/ai/capabilities", headers=auth_header(token))
        assert response.status_code == 200
        payload = response.json()
        assert "aucun modèle" in payload["disclaimer"].lower()
        services = payload["services"]
        assert len(services) == 5
        keys = {item["service"] for item in services}
        assert keys == {
            "ai_fitness_recommendation",
            "ai_nutrition_recommendation",
            "computer_vision_assessment",
            "predictive_ml",
            "ai_coach",
        }
        for service in services:
            assert service["status"] == "not_integrated"
            assert service["integrated"] is False
            assert service["model"] is None
            assert len(service["requiredData"]) >= 3
            assert len(service["expectedOutputs"]) >= 2
            assert len(service["evaluationData"]) >= 2
            assert "recommendation" not in service or isinstance(service.get("recommendation"), (str, type(None)))
    finally:
        cleanup_emails([email])


def test_ai_interfaces_refuse_to_simulate():
    assert len(SERVICES) == 5
    for service in SERVICES:
        capabilities = service.capabilities()
        assert capabilities["status"] == "not_integrated"
        with pytest.raises(ServiceNotIntegratedError) as error:
            service.run({"userId": "any"})
        assert "aucune réponse simulée" in str(error.value).lower()
