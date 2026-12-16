from collections.abc import AsyncGenerator
from pathlib import Path
import aiosqlite

from app.config import settings


SCHEMA_SQL = """
PRAGMA foreign_keys = ON;

CREATE TABLE IF NOT EXISTS users (
    id TEXT PRIMARY KEY,
    email TEXT UNIQUE NOT NULL,
    full_name TEXT NOT NULL,
    password_hash TEXT NOT NULL,
    auth_provider TEXT NOT NULL DEFAULT 'email',
    plan TEXT NOT NULL DEFAULT 'free',
    ai_generations_used INTEGER NOT NULL DEFAULT 0,
    ai_generations_limit INTEGER NOT NULL DEFAULT 5,
    byo_backend_enabled INTEGER NOT NULL DEFAULT 0,
    byo_server_url TEXT NOT NULL DEFAULT '',
    byo_api_key TEXT NOT NULL DEFAULT '',
    openai_api_key TEXT NOT NULL DEFAULT '',
    gemini_api_key TEXT NOT NULL DEFAULT '',
    browserbase_api_key TEXT NOT NULL DEFAULT '',
    fish_audio_api_key TEXT NOT NULL DEFAULT '',
    created_at TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS notebooks (
    id TEXT PRIMARY KEY,
    user_id TEXT NOT NULL,
    title TEXT NOT NULL,
    emoji TEXT NOT NULL DEFAULT '📓',
    cover_style TEXT NOT NULL DEFAULT 'violet',
    default_template TEXT NOT NULL DEFAULT 'dotted',
    is_public INTEGER NOT NULL DEFAULT 0,
    share_slug TEXT UNIQUE NOT NULL,
    created_at TEXT NOT NULL,
    updated_at TEXT NOT NULL,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS pages (
    id TEXT PRIMARY KEY,
    notebook_id TEXT NOT NULL,
    page_number INTEGER NOT NULL DEFAULT 1,
    title TEXT NOT NULL DEFAULT 'Untitled Page',
    template TEXT NOT NULL DEFAULT 'dotted',
    elements_json TEXT NOT NULL DEFAULT '[]',
    background_color TEXT NOT NULL DEFAULT '#FFFFFF',
    created_at TEXT NOT NULL,
    updated_at TEXT NOT NULL,
    FOREIGN KEY (notebook_id) REFERENCES notebooks(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS agent_messages (
    id TEXT PRIMARY KEY,
    notebook_id TEXT NOT NULL,
    page_id TEXT,
    role TEXT NOT NULL DEFAULT 'user',
    mode TEXT NOT NULL DEFAULT 'chat',
    content TEXT NOT NULL DEFAULT '',
    steps_json TEXT NOT NULL DEFAULT '[]',
    generated_elements_json TEXT NOT NULL DEFAULT '[]',
    sources_json TEXT NOT NULL DEFAULT '[]',
    created_at TEXT NOT NULL,
    FOREIGN KEY (notebook_id) REFERENCES notebooks(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS scheduled_tasks (
    id TEXT PRIMARY KEY,
    user_id TEXT NOT NULL,
    notebook_id TEXT NOT NULL,
    page_id TEXT,
    name TEXT NOT NULL,
    prompt TEXT NOT NULL,
    schedule_label TEXT NOT NULL DEFAULT 'Every day · 8:00',
    cron_expr TEXT NOT NULL DEFAULT '0 8 * * *',
    enabled INTEGER NOT NULL DEFAULT 1,
    last_status TEXT NOT NULL DEFAULT 'pending',
    last_run_at TEXT,
    created_at TEXT NOT NULL,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    FOREIGN KEY (notebook_id) REFERENCES notebooks(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS task_runs (
    id TEXT PRIMARY KEY,
    task_id TEXT NOT NULL,
    status TEXT NOT NULL DEFAULT 'success',
    summary TEXT NOT NULL DEFAULT '',
    elements_added INTEGER NOT NULL DEFAULT 0,
    duration_ms INTEGER NOT NULL DEFAULT 0,
    ran_at TEXT NOT NULL,
    FOREIGN KEY (task_id) REFERENCES scheduled_tasks(id) ON DELETE CASCADE
);
"""


async def open_connection(db_path: str | None = None) -> aiosqlite.Connection:
    target = db_path or settings.db_path
    Path(target).parent.mkdir(parents=True, exist_ok=True)
    conn = await aiosqlite.connect(target)
    conn.row_factory = aiosqlite.Row
    await conn.execute("PRAGMA foreign_keys = ON;")
    return conn


async def init_db(db_path: str | None = None) -> None:
    conn = await open_connection(db_path)
    try:
        await conn.executescript(SCHEMA_SQL)
        await conn.commit()
    finally:
        await conn.close()


async def get_db() -> AsyncGenerator[aiosqlite.Connection, None]:
    conn = await open_connection()
    try:
        yield conn
    finally:
        await conn.close()
