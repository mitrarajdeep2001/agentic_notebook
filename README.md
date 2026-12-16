# Agentic Notebook (Inkfolio) — Flutter + Python (UV)

Full-stack AI-powered notebook platform built with **Flutter** on the frontend and **Python + FastAPI (managed by `uv`)** on the backend.

## Features
- **Landing & Auth (`/`, `/sign-in`, `/sign-up`)**: Paper-minimal SaaS landing page with interactive Photosynthesis workspace preview, 15 template previews, 3 pricing tiers (`Free`, `Monthly`, `Yearly`), FAQ accordion, password strength meter, and one-click Demo Workspace access.
- **Notebook Shelf (`/dashboard`)**: Custom gradient notebook covers with spines, emojis, default template preferences, search, and plan quota enforcement.
- **Interactive Multi-Element Canvas (`/notebook`)**:
  - **15 Page Templates**: `Blank`, `Lined`, `Grid`, `Dotted`, `Daily planner`, `Weekly planner`, `Monthly planner`, `Content planner`, `Brainstorm`, `Idea journal`, `Study notes`, `Cornell notes`, `Research`, `Project plan`, `Technical notes`.
  - **11+ Canvas Tools**: Pen, Highlighter, Handwritten/Sans Text (with marker highlight), Pastel Sticky Notes, Shapes, Arrows, Tables, Syntax-styled Code Blocks, Equations, Link Previews, and Image uploads, with Undo/Redo, Zoom, Drag-to-move, Resize, and Debounced Autosave.
- **Built-in Notebook AI Agent**:
  - **Agent Chat + AI Cursor**: Generates real editable canvas elements (diagrams, arrows, key points, sticky notes) with an animated AI cursor gliding across the page. Works out of the box with a built-in engine, or upgrades to Gemini / OpenAI when API keys are set.
  - **Cloud Browser Research**: Live web search + source extraction (with optional Browserbase integration) that writes cited summaries and link preview cards onto the page.
  - **Voice-to-Notes**: Animated audio waveform + dictation/Fish Audio transcription rendered directly into handwritten or sticky notes.
- **Scheduled AI Tasks (`/schedules`)**: APScheduler-backed recurring agent jobs (`Every day`, `Weekdays`, `Sundays`) with manual `Run now` and execution history.
- **Export & Public Share**: Server-side **PDF** (`reportlab`), **PNG** (`Pillow`), and **ZIP** (`notebook.json` + `notes.md` + `notebook.pdf` + `pages/*.png`) exports, plus read-only `/share/<slug>` links.
- **Settings, Billing & BYO Backend (`/settings`)**: Plan switching and CloudHike-style Bring Your Own Backend toggle to lift plan limits.

---

## Running Locally

### 1. Backend (`backend/` with `uv`)
```powershell
cd backend
uv sync --python C:\Python314\python.exe
uv run --python C:\Python314\python.exe python -m uvicorn app.main:app --host 127.0.0.1 --port 8000 --reload
```
API docs: `http://127.0.0.1:8000/docs`

Run backend tests:
```powershell
cd backend
uv run --python C:\Python314\python.exe python -m pytest -v
```

### 2. Frontend (`frontend/` with Flutter)
```powershell
cd frontend
flutter pub get
flutter run -d chrome
```
Or build for web:
```powershell
cd frontend
flutter build web
```
