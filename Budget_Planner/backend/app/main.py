from collections.abc import AsyncIterator
from contextlib import asynccontextmanager
from datetime import UTC, datetime
from uuid import uuid4

import anthropic
from fastapi import Depends, FastAPI, HTTPException, Query, status
from fastapi.middleware.cors import CORSMiddleware
from sqlalchemy.orm import Session

from app.anthropic_service import generate_chat_reply
from app.database import Base, engine, get_db
from app.models import Budget, ChatMessage, Transaction
from app.schemas import (
    BudgetInput,
    BudgetOutput,
    ChatMessageOutput,
    ChatRequest,
    ChatResponse,
    TransactionInput,
    TransactionOutput,
)


@asynccontextmanager
async def lifespan(_: FastAPI) -> AsyncIterator[None]:
    Base.metadata.create_all(bind=engine)
    yield


app = FastAPI(
    title="Budget Planner API",
    version="1.0.0",
    lifespan=lifespan,
)
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=False,
    allow_methods=["*"],
    allow_headers=["*"],
)


@app.get("/api/health")
def health() -> dict[str, str]:
    return {"status": "ok"}


@app.get("/api/budgets/{device_id}", response_model=BudgetOutput)
def get_budget(device_id: str, db: Session = Depends(get_db)) -> Budget:
    budget = db.get(Budget, device_id)
    if budget is None:
        raise HTTPException(status_code=404, detail="Budget not found")
    return budget


@app.post("/api/budgets", response_model=BudgetOutput)
def save_budget(payload: BudgetInput, db: Session = Depends(get_db)) -> Budget:
    budget = db.get(Budget, payload.device_id)
    if budget is None:
        budget = Budget(id=payload.device_id, device_id=payload.device_id)

    budget.monthly_income = payload.monthly_income
    budget.monthly_limit = payload.monthly_limit
    budget.category_limits = payload.category_limits
    budget.updated_at = datetime.now(UTC)
    db.add(budget)
    db.commit()
    db.refresh(budget)
    return budget


@app.get("/api/transactions", response_model=list[TransactionOutput])
def list_transactions(
    device_id: str = Query(min_length=1),
    db: Session = Depends(get_db),
) -> list[Transaction]:
    return (
        db.query(Transaction)
        .filter(Transaction.device_id == device_id)
        .order_by(Transaction.occurred_at.desc())
        .all()
    )


@app.post(
    "/api/transactions",
    response_model=TransactionOutput,
    status_code=status.HTTP_201_CREATED,
)
def save_transaction(
    payload: TransactionInput,
    db: Session = Depends(get_db),
) -> Transaction:
    transaction = db.get(Transaction, payload.id)
    if transaction is None:
        transaction = Transaction(id=payload.id)

    transaction.device_id = payload.device_id
    transaction.title = payload.title
    transaction.amount = payload.amount
    transaction.category = payload.category
    transaction.is_expense = payload.is_expense
    transaction.occurred_at = payload.occurred_at
    db.add(transaction)
    db.commit()
    db.refresh(transaction)
    return transaction


@app.delete("/api/transactions/{transaction_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_transaction(
    transaction_id: str,
    device_id: str = Query(min_length=1),
    db: Session = Depends(get_db),
) -> None:
    transaction = db.get(Transaction, transaction_id)
    if transaction is None or transaction.device_id != device_id:
        raise HTTPException(status_code=404, detail="Transaction not found")
    db.delete(transaction)
    db.commit()


@app.get("/api/chat", response_model=list[ChatMessageOutput])
def list_chat(
    device_id: str = Query(min_length=1),
    db: Session = Depends(get_db),
) -> list[ChatMessage]:
    return (
        db.query(ChatMessage)
        .filter(ChatMessage.device_id == device_id)
        .order_by(ChatMessage.created_at.asc())
        .limit(100)
        .all()
    )


@app.post("/api/chat", response_model=ChatResponse)
async def chat(payload: ChatRequest, db: Session = Depends(get_db)) -> ChatResponse:
    now = datetime.now(UTC)
    user_message = ChatMessage(
        id=str(uuid4()),
        device_id=payload.device_id,
        role="user",
        content=payload.message,
        created_at=now,
    )
    db.add(user_message)
    db.commit()

    budget = db.get(Budget, payload.device_id)
    budget_context = "No budget has been configured yet."
    if budget is not None:
        budget_context = (
            f"Monthly income: {budget.monthly_income}; "
            f"monthly limit: {budget.monthly_limit}; "
            f"category limits: {budget.category_limits}"
        )

    history = (
        db.query(ChatMessage)
        .filter(ChatMessage.device_id == payload.device_id)
        .order_by(ChatMessage.created_at.desc())
        .limit(20)
        .all()
    )
    history.reverse()
    anthropic_history = [
        {"role": message.role, "content": message.content}
        for message in history
        if message.id != user_message.id
    ]

    try:
        reply = await generate_chat_reply(
            payload.message,
            budget_context,
            anthropic_history,
        )
    except RuntimeError as exc:
        raise HTTPException(status_code=503, detail=str(exc)) from exc
    except anthropic.APIError as exc:
        raise HTTPException(status_code=502, detail="AI provider error") from exc

    assistant_message = ChatMessage(
        id=str(uuid4()),
        device_id=payload.device_id,
        role="assistant",
        content=reply,
        created_at=datetime.now(UTC),
    )
    db.add(assistant_message)
    db.commit()
    db.refresh(assistant_message)
    return ChatResponse(message=ChatMessageOutput.model_validate(assistant_message))
