import os
from typing import List, Literal
from fastapi import FastAPI, Header, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field
from openai import OpenAI

app = FastAPI(title="JARVIS API", version="1.0.0")

# Restrict origins in production to your actual app/web origins.
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],  # Development only; replace before production.
    allow_credentials=False,
    allow_methods=["GET", "POST"],
    allow_headers=["Authorization", "Content-Type"],
)

SYSTEM_INSTRUCTIONS = """
You are JARVIS, a precise, calm, capable personal AI assistant.
Use concise, useful answers. Address the user respectfully.
You may explain how to perform device actions, but do not claim to have
executed actions unless a trusted tool reports success. Never request or
expose API keys, passwords, or private credentials. For consequential actions,
ask for confirmation and explain the effect first.
"""

class Message(BaseModel):
    role: Literal["user", "assistant"]
    content: str = Field(min_length=1, max_length=12000)

class ChatRequest(BaseModel):
    messages: List[Message] = Field(min_length=1, max_length=30)

class ChatResponse(BaseModel):
    reply: str

def verify_token(authorization: str | None):
    expected = os.getenv("JARVIS_APP_TOKEN")
    if not expected:
        raise HTTPException(status_code=500, detail="Server authentication is not configured.")
    if authorization != f"Bearer {expected}":
        raise HTTPException(status_code=401, detail="Unauthorized")

@app.get("/health")
def health():
    return {"status": "online", "assistant": "JARVIS"}

@app.post("/chat", response_model=ChatResponse)
def chat(payload: ChatRequest, authorization: str | None = Header(default=None)):
    verify_token(authorization)
    api_key = os.getenv("OPENAI_API_KEY")
    if not api_key:
        raise HTTPException(status_code=500, detail="AI service is not configured.")

    client = OpenAI(api_key=api_key)
    transcript = "\n".join(
        f"{'User' if item.role == 'user' else 'JARVIS'}: {item.content}"
        for item in payload.messages
    )
    try:
        response = client.responses.create(
            model=os.getenv("OPENAI_MODEL", "gpt-6.3-astra"),
            instructions=SYSTEM_INSTRUCTIONS,
            input=transcript,
        )
        return ChatResponse(reply=response.output_text or "I couldn't produce a response.")
    except Exception:
        # Avoid leaking provider errors, credentials, or internal details.
        raise HTTPException(status_code=502, detail="The AI service is temporarily unavailable.")
