# MANDY AI Backend

## Run locally
1. Create a virtual environment.
2. Install: `pip install -r requirements.txt`
3. Copy `.env.example` to `.env` and add your NVIDIA API key as `NVIDIA_API_KEY`.
4. Start: `uvicorn app.main:app --reload --host 0.0.0.0 --port 8000`
5. Health check: `GET http://localhost:8000/health`

The backend uses NVIDIA's OpenAI-compatible endpoint with the Nemotron model configured in `.env`. Keep `NVIDIA_API_KEY` on the backend; never put it in Flutter or commit `.env`.
Firebase Authentication owns credentials; Firestore stores private profiles and personal memories; Realtime Database stores per-user chat preferences and conversation history. The SQL database retains shared MANDY reference knowledge and backend account mappings.
