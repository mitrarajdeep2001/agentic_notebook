import json
import uuid
from fastapi import APIRouter, Depends, File, Form, HTTPException, UploadFile, status
import aiosqlite

from app.auth import check_ai_quota, get_current_user, utcnow_iso
from app.database import get_db
from app.schemas import AgentMessageOut, AgentRunRequest, VoiceTranscribeRequest
from app.services.agent_service import run_notebook_agent
from app.services.browser_research import run_cloud_browser_research
from app.services.voice_service import process_voice_note


router = APIRouter(prefix="/api/notebooks/{notebook_id}/agent", tags=["agent"])


def _row_to_message(row: aiosqlite.Row) -> AgentMessageOut:
    return AgentMessageOut(
        id=row["id"],
        notebook_id=row["notebook_id"],
        page_id=row["page_id"],
        role=row["role"],
        mode=row["mode"],
        content=row["content"],
        steps=json.loads(row["steps_json"] or "[]"),
        generated_elements=json.loads(row["generated_elements_json"] or "[]"),
        sources=json.loads(row["sources_json"] or "[]"),
        created_at=row["created_at"],
    )


async def _verify_notebook_and_page(
    db: aiosqlite.Connection, notebook_id: str, page_id: str, user_id: str
) -> aiosqlite.Row:
    nb_cur = await db.execute(
        "SELECT id FROM notebooks WHERE id = ? AND user_id = ?", (notebook_id, user_id)
    )
    if not await nb_cur.fetchone():
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Notebook not found.")

    p_cur = await db.execute(
        "SELECT * FROM pages WHERE id = ? AND notebook_id = ?", (page_id, notebook_id)
    )
    page = await p_cur.fetchone()
    if not page:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Page not found.")
    return page


@router.get("/messages", response_model=list[AgentMessageOut])
async def get_agent_messages(
    notebook_id: str,
    user: aiosqlite.Row = Depends(get_current_user),
    db: aiosqlite.Connection = Depends(get_db),
):
    nb_cur = await db.execute(
        "SELECT id FROM notebooks WHERE id = ? AND user_id = ?", (notebook_id, user["id"])
    )
    if not await nb_cur.fetchone():
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Notebook not found.")

    cur = await db.execute(
        "SELECT * FROM agent_messages WHERE notebook_id = ? ORDER BY created_at ASC",
        (notebook_id,),
    )
    return [_row_to_message(r) for r in await cur.fetchall()]


@router.post("/run")
async def run_agent(
    notebook_id: str,
    payload: AgentRunRequest,
    user: aiosqlite.Row = Depends(get_current_user),
    db: aiosqlite.Connection = Depends(get_db),
):
    check_ai_quota(user)
    page = await _verify_notebook_and_page(db, notebook_id, payload.page_id, user["id"])
    existing_elements = json.loads(page["elements_json"] or "[]")

    sources: list[dict] = []
    if payload.mode == "browser":
        reply, steps, new_elements, sources = await run_cloud_browser_research(
            query=payload.prompt,
            existing_count=len(existing_elements),
            browserbase_api_key=user["browserbase_api_key"],
        )
    else:
        reply, steps, new_elements = await run_notebook_agent(
            prompt=payload.prompt,
            template=page["template"],
            existing_elements=existing_elements,
            user_openai_key=user["openai_api_key"],
            user_gemini_key=user["gemini_api_key"],
        )

    now = utcnow_iso()
    user_msg_id = str(uuid.uuid4())
    assistant_msg_id = str(uuid.uuid4())

    await db.execute(
        """
        INSERT INTO agent_messages (id, notebook_id, page_id, role, mode, content, steps_json, generated_elements_json, sources_json, created_at)
        VALUES (?, ?, ?, 'user', ?, ?, '[]', '[]', '[]', ?)
        """,
        (user_msg_id, notebook_id, page["id"], payload.mode, payload.prompt, now),
    )
    await db.execute(
        """
        INSERT INTO agent_messages (id, notebook_id, page_id, role, mode, content, steps_json, generated_elements_json, sources_json, created_at)
        VALUES (?, ?, ?, 'assistant', ?, ?, ?, ?, ?, ?)
        """,
        (
            assistant_msg_id,
            notebook_id,
            page["id"],
            payload.mode,
            reply,
            json.dumps(steps),
            json.dumps(new_elements),
            json.dumps(sources),
            now,
        ),
    )

    updated_elements = existing_elements + new_elements if payload.append_to_page else existing_elements
    if payload.append_to_page:
        await db.execute(
            "UPDATE pages SET elements_json = ?, updated_at = ? WHERE id = ?",
            (json.dumps(updated_elements), now, page["id"]),
        )
        await db.execute("UPDATE notebooks SET updated_at = ? WHERE id = ?", (now, notebook_id))

    if not bool(user["byo_backend_enabled"]):
        await db.execute(
            "UPDATE users SET ai_generations_used = ai_generations_used + 1 WHERE id = ?",
            (user["id"],),
        )

    await db.commit()

    m_cur = await db.execute("SELECT * FROM agent_messages WHERE id = ?", (assistant_msg_id,))
    assistant_msg = _row_to_message(await m_cur.fetchone())

    return {
        "message": assistant_msg,
        "generated_elements": new_elements,
        "page_elements": updated_elements,
        "sources": sources,
    }


@router.post("/voice")
async def voice_to_notes(
    notebook_id: str,
    payload: VoiceTranscribeRequest,
    user: aiosqlite.Row = Depends(get_current_user),
    db: aiosqlite.Connection = Depends(get_db),
):
    check_ai_quota(user)
    page = await _verify_notebook_and_page(db, notebook_id, payload.page_id, user["id"])
    existing_elements = json.loads(page["elements_json"] or "[]")

    reply, steps, new_elements = await process_voice_note(
        transcript=payload.transcript,
        style=payload.style,
        existing_count=len(existing_elements),
        fish_audio_key=user["fish_audio_api_key"],
    )

    now = utcnow_iso()
    user_msg_id = str(uuid.uuid4())
    assistant_msg_id = str(uuid.uuid4())
    await db.execute(
        """
        INSERT INTO agent_messages (id, notebook_id, page_id, role, mode, content, steps_json, generated_elements_json, sources_json, created_at)
        VALUES (?, ?, ?, 'user', 'voice', ?, '[]', '[]', '[]', ?)
        """,
        (user_msg_id, notebook_id, page["id"], f"🎙️ {payload.transcript or 'Voice recording'}", now),
    )
    await db.execute(
        """
        INSERT INTO agent_messages (id, notebook_id, page_id, role, mode, content, steps_json, generated_elements_json, sources_json, created_at)
        VALUES (?, ?, ?, 'assistant', 'voice', ?, ?, ?, '[]', ?)
        """,
        (assistant_msg_id, notebook_id, page["id"], reply, json.dumps(steps), json.dumps(new_elements), now),
    )

    updated_elements = existing_elements + new_elements
    await db.execute(
        "UPDATE pages SET elements_json = ?, updated_at = ? WHERE id = ?",
        (json.dumps(updated_elements), now, page["id"]),
    )
    await db.execute("UPDATE notebooks SET updated_at = ? WHERE id = ?", (now, notebook_id))
    if not bool(user["byo_backend_enabled"]):
        await db.execute(
            "UPDATE users SET ai_generations_used = ai_generations_used + 1 WHERE id = ?",
            (user["id"],),
        )
    await db.commit()

    m_cur = await db.execute("SELECT * FROM agent_messages WHERE id = ?", (assistant_msg_id,))
    return {
        "message": _row_to_message(await m_cur.fetchone()),
        "generated_elements": new_elements,
        "page_elements": updated_elements,
    }


@router.post("/voice-upload")
async def voice_upload(
    notebook_id: str,
    page_id: str = Form(...),
    transcript: str = Form(""),
    style: str = Form("handwritten"),
    audio: UploadFile | None = File(default=None),
    user: aiosqlite.Row = Depends(get_current_user),
    db: aiosqlite.Connection = Depends(get_db),
):
    check_ai_quota(user)
    page = await _verify_notebook_and_page(db, notebook_id, page_id, user["id"])
    existing_elements = json.loads(page["elements_json"] or "[]")
    audio_bytes = await audio.read() if audio else None
    filename = audio.filename if audio and audio.filename else "voice.wav"

    reply, steps, new_elements = await process_voice_note(
        transcript=transcript,
        audio_bytes=audio_bytes,
        filename=filename,
        style=style,
        existing_count=len(existing_elements),
        fish_audio_key=user["fish_audio_api_key"],
    )

    now = utcnow_iso()
    updated_elements = existing_elements + new_elements
    await db.execute(
        "UPDATE pages SET elements_json = ?, updated_at = ? WHERE id = ?",
        (json.dumps(updated_elements), now, page["id"]),
    )
    await db.execute("UPDATE notebooks SET updated_at = ? WHERE id = ?", (now, notebook_id))
    await db.commit()

    return {
        "reply": reply,
        "steps": steps,
        "generated_elements": new_elements,
        "page_elements": updated_elements,
    }
