import uuid
from fastapi import APIRouter, Depends, HTTPException, status
import aiosqlite

from app.auth import get_current_user, utcnow_iso
from app.database import get_db
from app.schemas import ScheduledTaskCreate, ScheduledTaskOut, ScheduledTaskUpdate, TaskRunOut
from app.services.scheduler_service import execute_scheduled_task_by_id, register_job, unregister_job


router = APIRouter(prefix="/api/schedules", tags=["schedules"])


async def _load_task_out(db: aiosqlite.Connection, row: aiosqlite.Row) -> ScheduledTaskOut:
    nb_cur = await db.execute("SELECT title FROM notebooks WHERE id = ?", (row["notebook_id"],))
    nb = await nb_cur.fetchone()
    r_cur = await db.execute(
        "SELECT * FROM task_runs WHERE task_id = ? ORDER BY ran_at DESC LIMIT 10",
        (row["id"],),
    )
    runs = [
        TaskRunOut(
            id=r["id"],
            task_id=r["task_id"],
            status=r["status"],
            summary=r["summary"],
            elements_added=r["elements_added"],
            duration_ms=r["duration_ms"],
            ran_at=r["ran_at"],
        )
        for r in await r_cur.fetchall()
    ]
    return ScheduledTaskOut(
        id=row["id"],
        user_id=row["user_id"],
        notebook_id=row["notebook_id"],
        notebook_title=nb["title"] if nb else "Notebook",
        page_id=row["page_id"],
        name=row["name"],
        prompt=row["prompt"],
        schedule_label=row["schedule_label"],
        cron_expr=row["cron_expr"],
        enabled=bool(row["enabled"]),
        last_status=row["last_status"],
        last_run_at=row["last_run_at"],
        created_at=row["created_at"],
        runs=runs,
    )


@router.get("", response_model=list[ScheduledTaskOut])
async def list_schedules(
    user: aiosqlite.Row = Depends(get_current_user),
    db: aiosqlite.Connection = Depends(get_db),
):
    cur = await db.execute(
        "SELECT * FROM scheduled_tasks WHERE user_id = ? ORDER BY created_at DESC",
        (user["id"],),
    )
    rows = await cur.fetchall()
    return [await _load_task_out(db, r) for r in rows]


@router.post("", response_model=ScheduledTaskOut, status_code=status.HTTP_201_CREATED)
async def create_schedule(
    payload: ScheduledTaskCreate,
    user: aiosqlite.Row = Depends(get_current_user),
    db: aiosqlite.Connection = Depends(get_db),
):
    nb_cur = await db.execute(
        "SELECT id FROM notebooks WHERE id = ? AND user_id = ?",
        (payload.notebook_id, user["id"]),
    )
    if not await nb_cur.fetchone():
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Notebook not found.")

    task_id = str(uuid.uuid4())
    now = utcnow_iso()
    await db.execute(
        """
        INSERT INTO scheduled_tasks (id, user_id, notebook_id, page_id, name, prompt, schedule_label, cron_expr, enabled, last_status, created_at)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, 'pending', ?)
        """,
        (
            task_id,
            user["id"],
            payload.notebook_id,
            payload.page_id,
            payload.name.strip(),
            payload.prompt.strip(),
            payload.schedule_label.strip(),
            payload.cron_expr.strip(),
            int(payload.enabled),
            now,
        ),
    )
    await db.commit()
    register_job(task_id, payload.cron_expr, payload.enabled)

    cur = await db.execute("SELECT * FROM scheduled_tasks WHERE id = ?", (task_id,))
    return await _load_task_out(db, await cur.fetchone())


@router.patch("/{task_id}", response_model=ScheduledTaskOut)
async def update_schedule(
    task_id: str,
    payload: ScheduledTaskUpdate,
    user: aiosqlite.Row = Depends(get_current_user),
    db: aiosqlite.Connection = Depends(get_db),
):
    cur = await db.execute(
        "SELECT * FROM scheduled_tasks WHERE id = ? AND user_id = ?",
        (task_id, user["id"]),
    )
    row = await cur.fetchone()
    if not row:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Scheduled task not found.")

    name = payload.name.strip() if payload.name is not None else row["name"]
    prompt = payload.prompt.strip() if payload.prompt is not None else row["prompt"]
    schedule_label = payload.schedule_label if payload.schedule_label is not None else row["schedule_label"]
    cron_expr = payload.cron_expr if payload.cron_expr is not None else row["cron_expr"]
    enabled = payload.enabled if payload.enabled is not None else bool(row["enabled"])

    await db.execute(
        """
        UPDATE scheduled_tasks
        SET name = ?, prompt = ?, schedule_label = ?, cron_expr = ?, enabled = ?
        WHERE id = ?
        """,
        (name, prompt, schedule_label, cron_expr, int(enabled), task_id),
    )
    await db.commit()
    register_job(task_id, cron_expr, enabled)

    cur = await db.execute("SELECT * FROM scheduled_tasks WHERE id = ?", (task_id,))
    return await _load_task_out(db, await cur.fetchone())


@router.delete("/{task_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_schedule(
    task_id: str,
    user: aiosqlite.Row = Depends(get_current_user),
    db: aiosqlite.Connection = Depends(get_db),
):
    cur = await db.execute(
        "DELETE FROM scheduled_tasks WHERE id = ? AND user_id = ?",
        (task_id, user["id"]),
    )
    await db.commit()
    if cur.rowcount == 0:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Scheduled task not found.")
    unregister_job(task_id)


@router.post("/{task_id}/run", response_model=TaskRunOut)
async def run_schedule_now(
    task_id: str,
    user: aiosqlite.Row = Depends(get_current_user),
    db: aiosqlite.Connection = Depends(get_db),
):
    cur = await db.execute(
        "SELECT id FROM scheduled_tasks WHERE id = ? AND user_id = ?",
        (task_id, user["id"]),
    )
    if not await cur.fetchone():
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Scheduled task not found.")

    result = await execute_scheduled_task_by_id(task_id)
    if not result:
        raise HTTPException(status_code=status.HTTP_500_INTERNAL_SERVER_ERROR, detail="Task execution failed.")
    return TaskRunOut(**result)
