# Budget Planner

A Flutter mobile budget planner with local persistence, PostgreSQL sync, and an
Anthropic-powered budget coach.

## Project structure

- `mobile/` - Flutter app for Android and iOS
- `backend/` - FastAPI API with PostgreSQL and Anthropic chat

## Backend

The backend stores budgets, transactions, and chat history by a local device ID.
There is no authentication in the MVP.

### Run with Docker Compose

```bash
cd backend
cp .env.example .env
# Add your Anthropic API key to .env
docker compose up --build
```

The API is available at `http://localhost:8000`.

### Run locally

1. Start PostgreSQL and create a database named `budget_planner`.
2. Create a virtual environment and install dependencies:

```bash
cd backend
python3 -m venv .venv
. .venv/bin/activate
pip install -r requirements.txt
```

3. Configure and run:

```bash
export DATABASE_URL='postgresql+psycopg2://postgres:postgres@localhost:5432/budget_planner'
export ANTHROPIC_API_KEY='your-key'
uvicorn app.main:app --reload
```

The API creates tables automatically on startup.

## Mobile app

```bash
cd mobile
flutter pub get
flutter run
```

The default API URL is `http://localhost:8000`. For Android emulators, use:

```bash
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000
```

The app stores data in `SharedPreferences` and uses the backend when available.
If the server is unavailable, budget and transaction changes remain available
locally.

## Validation

```bash
cd backend
python3 -m pytest -q

cd ../mobile
flutter analyze
flutter test
```
