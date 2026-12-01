import pytest
from fastapi.testclient import TestClient
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker
from sqlalchemy.pool import StaticPool

from app.main import app
from app.core.database import Base, get_db

# Tymczasowa baza SQLite w pamięci tylko na czas testów (nie rusza głównej bazy)
SQLALCHEMY_DATABASE_URL = "sqlite:///:memory:"
engine = create_engine(
    SQLALCHEMY_DATABASE_URL,
    connect_args={"check_same_thread": False},
    poolclass=StaticPool,
)
TestingSessionLocal = sessionmaker(autocommit=False, autoflush=False, bind=engine)


def override_get_db():
    db = TestingSessionLocal()
    try:
        yield db
    finally:
        db.close()


app.dependency_overrides[get_db] = override_get_db
Base.metadata.create_all(bind=engine)

client = TestClient(app)


# 1. Healthcheck
def test_health_check():
    response = client.get("/health")
    assert response.status_code == 200
    assert response.json()["status"] == "ok"


# 2. Nieistniejący endpoint -> 404
def test_nonexistent_route_returns_404():
    response = client.get("/api/v1/nieistniejacy-zasob")
    assert response.status_code == 404


# 3. Wejście na chroniony endpoint /auth/me BEZ tokena -> 401 lub 403
def test_protected_me_without_token():
    response = client.get("/api/v1/auth/me")
    assert response.status_code in (401, 403)


# 4. Wejście na /auth/me ze sfałszowanym tokenem JWT -> 401
def test_protected_me_with_invalid_token():
    headers = {"Authorization": "Bearer zly_token_jwt_123"}
    response = client.get("/api/v1/auth/me", headers=headers)
    assert response.status_code == 401


# 5. Próba utworzenia kampanii BEZ tokena -> 401 lub 403
def test_create_campaign_without_token():
    payload = {
        "name": "Test Phishing",
        "template_id": 1,
        "target_department": "IT",
    }
    response = client.post("/api/v1/campaigns/", json=payload)
    assert response.status_code in (401, 403)


# 6. Logowanie ze złym hasłem -> 401
def test_login_invalid_credentials():
    response = client.post(
        "/api/v1/auth/login",
        json={"email": "niema@phishlab.pl", "password": "bledne_haslo"},
    )
    assert response.status_code == 401


# 7. Pełny przepływ: rejestracja -> logowanie -> pobranie profilu /auth/me (200 OK)
def test_register_login_and_get_me():
    # Rejestracja
    reg_res = client.post(
        "/api/v1/auth/register",
        json={
            "username": "testadmin",
            "email": "testadmin@phishlab.pl",
            "password": "SuperSecretPassword123!",
        },
    )
    assert reg_res.status_code == 200

    # Logowanie
    login_res = client.post(
        "/api/v1/auth/login",
        json={
            "email": "testadmin@phishlab.pl",
            "password": "SuperSecretPassword123!",
        },
    )
    assert login_res.status_code == 200
    token = login_res.json()["access_token"]

    # Dostęp do chronionego endpointu z tokenem
    me_res = client.get(
        "/api/v1/auth/me",
        headers={"Authorization": f"Bearer {token}"},
    )
    assert me_res.status_code == 200
    assert me_res.json()["email"] == "testadmin@phishlab.pl"