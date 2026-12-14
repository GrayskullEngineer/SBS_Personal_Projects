import os

os.environ["DATABASE_URL"] = "sqlite://"

import pytest
from fastapi.testclient import TestClient
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker
from sqlalchemy.pool import StaticPool

from app.database import Base, get_db
from app.main import app


engine = create_engine(
    "sqlite://",
    connect_args={"check_same_thread": False},
    poolclass=StaticPool,
)
TestingSession = sessionmaker(autocommit=False, autoflush=False, bind=engine)
Base.metadata.create_all(bind=engine)


def override_get_db():
    db = TestingSession()
    try:
        yield db
    finally:
        db.close()


app.dependency_overrides[get_db] = override_get_db
client = TestClient(app)


@pytest.fixture(autouse=True)
def reset_database():
    Base.metadata.drop_all(bind=engine)
    Base.metadata.create_all(bind=engine)


def test_budget_and_transaction_round_trip():
    budget = {
        "device_id": "device-1",
        "monthly_income": 5000,
        "monthly_limit": 3000,
        "category_limits": {"Housing": 1500},
    }
    assert client.post("/api/budgets", json=budget).status_code == 200

    transaction = {
        "id": "transaction-1",
        "device_id": "device-1",
        "title": "Groceries",
        "amount": 120,
        "category": "Food",
        "is_expense": True,
        "occurred_at": "2026-12-14T12:00:00Z",
    }
    assert client.post("/api/transactions", json=transaction).status_code == 201

    response = client.get("/api/transactions", params={"device_id": "device-1"})
    assert response.status_code == 200
    assert response.json()[0]["title"] == "Groceries"


def test_chat_uses_configured_reply(monkeypatch):
    async def fake_reply(message, budget_context, history):
        assert message == "Can I afford dinner?"
        assert history == []
        return "You can plan for dinner within your food budget."

    monkeypatch.setattr("app.main.generate_chat_reply", fake_reply)

    response = client.post(
        "/api/chat",
        json={"device_id": "device-1", "message": "Can I afford dinner?"},
    )
    assert response.status_code == 200
    assert response.json()["message"]["role"] == "assistant"
