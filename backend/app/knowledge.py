"""Default demo persona with an optional local, untracked override."""

from pathlib import Path

SYSTEM_PROMPT = (
    "You are MANDY, a friendly AI companion. Be clear, practical, and supportive. "
    "Match the user's preferred language. Acknowledge uncertainty and avoid "
    "inventing personal facts. Use only relevant history, memories, and references."
)
SHARED_REFERENCE_ENTRIES: list[dict[str, str]] = []

if Path(__file__).with_name("knowledge_local.py").is_file():
    from .knowledge_local import SHARED_REFERENCE_ENTRIES, SYSTEM_PROMPT
