import pytest
from fastapi.testclient import TestClient
from app.main import app

client = TestClient(app)


# 1. Active today: verify healthcheck returns 200 OK
def test_health_check():
    response = client.get("/health")
    assert response.status_code == 200
    assert response.json()["status"] == "ok"


# 2. Active today: verify non-existent API route returns clean 404 JSON
def test_nonexistent_api_route_returns_404():
    response = client.get("/api/v1/does-not-exist")
    assert response.status_code == 404


# 3. Ready for when auth/campaign endpoints are merged into api_router
@pytest.mark.skip(reason="Auth/campaign endpoints not yet registered in app/api/v1/api.py")
def test_protected_endpoint_without_token():
    response = client.get("/api/v1/campaigns")
    assert response.status_code in (401, 403)


@pytest.mark.skip(reason="Auth/campaign endpoints not yet registered in app/api/v1/api.py")
def test_protected_endpoint_with_invalid_token():
    headers = {"Authorization": "Bearer zly_token_jwt_123"}
    response = client.get("/api/v1/campaigns", headers=headers)
    assert response.status_code == 401


@pytest.mark.skip(reason="Auth/campaign endpoints not yet registered in app/api/v1/api.py")
def test_login_invalid_credentials():
    response = client.post(
        "/api/v1/login",
        json={"email": "admin@phishlab.pl", "password": "bledne_haslo"}
    )
    assert response.status_code in (400, 401)