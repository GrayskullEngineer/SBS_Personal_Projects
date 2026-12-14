from datetime import datetime

from pydantic import BaseModel, ConfigDict, Field


class BudgetInput(BaseModel):
    device_id: str = Field(min_length=1, max_length=36)
    monthly_income: float = Field(ge=0)
    monthly_limit: float = Field(ge=0)
    category_limits: dict[str, float] = Field(default_factory=dict)


class BudgetOutput(BudgetInput):
    updated_at: datetime


class TransactionInput(BaseModel):
    id: str = Field(min_length=1, max_length=36)
    device_id: str = Field(min_length=1, max_length=36)
    title: str = Field(min_length=1, max_length=120)
    amount: float = Field(gt=0)
    category: str = Field(min_length=1, max_length=80)
    is_expense: bool
    occurred_at: datetime


class TransactionOutput(TransactionInput):
    created_at: datetime


class ChatRequest(BaseModel):
    device_id: str = Field(min_length=1, max_length=36)
    message: str = Field(min_length=1, max_length=4000)


class ChatMessageOutput(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: str
    role: str
    content: str
    created_at: datetime


class ChatResponse(BaseModel):
    message: ChatMessageOutput
