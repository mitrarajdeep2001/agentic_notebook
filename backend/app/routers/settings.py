from fastapi import APIRouter, Depends
import aiosqlite

from app.auth import get_current_user, row_to_user_out
from app.database import get_db
from app.schemas import SettingsUpdateRequest, UserOut


router = APIRouter(prefix="/api/settings", tags=["settings"])


@router.get("", response_model=UserOut)
async def get_settings(user: aiosqlite.Row = Depends(get_current_user)):
    return row_to_user_out(user)


@router.patch("", response_model=UserOut)
async def update_settings(
    payload: SettingsUpdateRequest,
    user: aiosqlite.Row = Depends(get_current_user),
    db: aiosqlite.Connection = Depends(get_db),
):
    full_name = payload.full_name.strip() if payload.full_name is not None else user["full_name"]
    plan = payload.plan if payload.plan in ("free", "monthly", "yearly") else user["plan"]
    limit = 5 if plan == "free" else (20 if plan == "monthly" else 30)

    byo_enabled = (
        int(payload.byo_backend_enabled)
        if payload.byo_backend_enabled is not None
        else user["byo_backend_enabled"]
    )
    byo_server_url = (
        payload.byo_server_url.strip()
        if payload.byo_server_url is not None
        else user["byo_server_url"]
    )
    byo_api_key = payload.byo_api_key if payload.byo_api_key is not None else user["byo_api_key"]
    openai_key = payload.openai_api_key if payload.openai_api_key is not None else user["openai_api_key"]
    gemini_key = payload.gemini_api_key if payload.gemini_api_key is not None else user["gemini_api_key"]
    browserbase_key = (
        payload.browserbase_api_key
        if payload.browserbase_api_key is not None
        else user["browserbase_api_key"]
    )
    fish_audio_key = (
        payload.fish_audio_api_key
        if payload.fish_audio_api_key is not None
        else user["fish_audio_api_key"]
    )

    await db.execute(
        """
        UPDATE users
        SET full_name = ?, plan = ?, ai_generations_limit = ?,
            byo_backend_enabled = ?, byo_server_url = ?, byo_api_key = ?,
            openai_api_key = ?, gemini_api_key = ?, browserbase_api_key = ?, fish_audio_api_key = ?
        WHERE id = ?
        """,
        (
            full_name,
            plan,
            limit,
            byo_enabled,
            byo_server_url,
            byo_api_key,
            openai_key,
            gemini_key,
            browserbase_key,
            fish_audio_key,
            user["id"],
        ),
    )
    await db.commit()

    cur = await db.execute("SELECT * FROM users WHERE id = ?", (user["id"],))
    return row_to_user_out(await cur.fetchone())
