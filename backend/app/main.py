from contextlib import asynccontextmanager
from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from app.database import init_db
from app.routers import agent, auth, exports, notebooks, schedules, settings
from app.services.scheduler_service import scheduler, sync_scheduler_from_db


@asynccontextmanager
async def lifespan(_app: FastAPI):
    await init_db()
    if not scheduler.running:
        scheduler.start()
    await sync_scheduler_from_db()
    try:
        yield
    finally:
        if scheduler.running:
            scheduler.shutdown(wait=False)


app = FastAPI(
    title="Agentic Notebook (Inkfolio) API",
    version="1.0.0",
    lifespan=lifespan,
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(auth.router)
app.include_router(notebooks.router)
app.include_router(agent.router)
app.include_router(schedules.router)
app.include_router(exports.router)
app.include_router(settings.router)


@app.get("/health")
async def health():
    return {"status": "ok", "service": "agentic-notebook-backend"}
