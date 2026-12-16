import json
import time
import uuid
from datetime import datetime, timezone
from apscheduler.schedulers.asyncio import AsyncIOScheduler
from apscheduler.triggers.cron import CronTrigger

from app.database import open_connection
from app.services.agent_service import run_notebook_agent


scheduler = AsyncIOScheduler(timezone="UTC")


def _now() -> str:
    return datetime.now(timezone.utc).isoformat()


async def execute_scheduled_task_by_id(task_id: str) -> dict | None:
    started = time.perf_counter()
    db = await open_connection()
    try:
        cur = await db.execute("SELECT * FROM scheduled_tasks WHERE id = ?", (task_id,))
        task = await cur.fetchone()
        if not task:
            return None

        u_cur = await db.execute("SELECT * FROM users WHERE id = ?", (task["user_id"],))
        user = await u_cur.fetchone()

        if task["page_id"]:
            p_cur = await db.execute("SELECT * FROM pages WHERE id = ?", (task["page_id"],))
            page = await p_cur.fetchone()
        else:
            p_cur = await db.execute(
                "SELECT * FROM pages WHERE notebook_id = ? ORDER BY page_number ASC LIMIT 1",
                (task["notebook_id"],),
            )
            page = await p_cur.fetchone()

        if not page:
            return None

        existing = json.loads(page["elements_json"] or "[]")
        reply, _steps, new_elements = await run_notebook_agent(
            prompt=task["prompt"],
            template=page["template"],
            existing_elements=existing,
            user_openai_key=user["openai_api_key"] if user else "",
            user_gemini_key=user["gemini_api_key"] if user else "",
        )
        merged = existing + new_elements
        now = _now()

        await db.execute(
            "UPDATE pages SET elements_json = ?, updated_at = ? WHERE id = ?",
            (json.dumps(merged), now, page["id"]),
        )
        await db.execute(
            "UPDATE notebooks SET updated_at = ? WHERE id = ?",
            (now, task["notebook_id"]),
        )
        duration_ms = int((time.perf_counter() - started) * 1000)
        run_id = str(uuid.uuid4())
        await db.execute(
            """
            INSERT INTO task_runs (id, task_id, status, summary, elements_added, duration_ms, ran_at)
            VALUES (?, ?, 'success', ?, ?, ?, ?)
            """,
            (run_id, task_id, reply[:240], len(new_elements), duration_ms, now),
        )
        await db.execute(
            "UPDATE scheduled_tasks SET last_status = 'success', last_run_at = ? WHERE id = ?",
            (now, task_id),
        )
        await db.commit()
        return {
            "id": run_id,
            "task_id": task_id,
            "status": "success",
            "summary": reply[:240],
            "elements_added": len(new_elements),
            "duration_ms": duration_ms,
            "ran_at": now,
        }
    except Exception as exc:
        now = _now()
        run_id = str(uuid.uuid4())
        await db.execute(
            """
            INSERT INTO task_runs (id, task_id, status, summary, elements_added, duration_ms, ran_at)
            VALUES (?, ?, 'error', ?, 0, 0, ?)
            """,
            (run_id, task_id, str(exc)[:240], now),
        )
        await db.execute(
            "UPDATE scheduled_tasks SET last_status = 'error', last_run_at = ? WHERE id = ?",
            (now, task_id),
        )
        await db.commit()
        return None
    finally:
        await db.close()


def register_job(task_id: str, cron_expr: str, enabled: bool) -> None:
    job_id = f"task_{task_id}"
    if scheduler.get_job(job_id):
        scheduler.remove_job(job_id)
    if not enabled:
        return
    try:
        trigger = CronTrigger.from_crontab(cron_expr)
    except Exception:
        trigger = CronTrigger.from_crontab("0 8 * * *")
    scheduler.add_job(
        execute_scheduled_task_by_id,
        trigger=trigger,
        args=[task_id],
        id=job_id,
        replace_existing=True,
    )


def unregister_job(task_id: str) -> None:
    job_id = f"task_{task_id}"
    if scheduler.get_job(job_id):
        scheduler.remove_job(job_id)


async def sync_scheduler_from_db() -> None:
    db = await open_connection()
    try:
        cur = await db.execute("SELECT id, cron_expr, enabled FROM scheduled_tasks WHERE enabled = 1")
        rows = await cur.fetchall()
        for r in rows:
            register_job(r["id"], r["cron_expr"], bool(r["enabled"]))
    finally:
        await db.close()
