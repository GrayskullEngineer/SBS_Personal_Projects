import os

import anthropic


async def generate_chat_reply(
    message: str,
    budget_context: str,
    history: list[dict[str, str]],
) -> str:
    api_key = os.getenv("ANTHROPIC_API_KEY")
    if not api_key:
        raise RuntimeError("ANTHROPIC_API_KEY is not configured")

    client = anthropic.AsyncAnthropic(api_key=api_key)
    model = os.getenv("ANTHROPIC_MODEL", "claude-sonnet-4-5")
    messages = [*history, {"role": "user", "content": message}]

    response = await client.messages.create(
        model=model,
        max_tokens=500,
        system=(
            "You are a practical personal budget assistant. "
            "Use the provided budget context, explain tradeoffs clearly, and "
            "never claim to have performed a bank transaction. "
            f"Current budget context: {budget_context}"
        ),
        messages=messages,
    )

    if not response.content or not hasattr(response.content[0], "text"):
        raise RuntimeError("Anthropic returned an empty response")
    return response.content[0].text
