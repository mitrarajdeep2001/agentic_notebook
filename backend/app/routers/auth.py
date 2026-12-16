import uuid
from fastapi import APIRouter, Depends, HTTPException, status
import aiosqlite

from app.auth import (
    create_access_token,
    get_current_user,
    hash_password,
    row_to_user_out,
    utcnow_iso,
    validate_password_strength,
    verify_password,
)
from app.database import get_db
from app.schemas import LoginRequest, RegisterRequest, TokenResponse, UserOut
from app.services.seed_service import seed_demo_workspace


router = APIRouter(prefix="/api/auth", tags=["auth"])


@router.post("/register", response_model=TokenResponse, status_code=status.HTTP_201_CREATED)
async def register(payload: RegisterRequest, db: aiosqlite.Connection = Depends(get_db)):
    validate_password_strength(payload.password)
    email = payload.email.lower().strip()

    cur = await db.execute("SELECT id FROM users WHERE email = ?", (email,))
    if await cur.fetchone():
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="An account with this email already exists.",
        )

    user_id = str(uuid.uuid4())
    now = utcnow_iso()
    await db.execute(
        """
        INSERT INTO users (id, email, full_name, password_hash, auth_provider, plan, ai_generations_used, ai_generations_limit, created_at)
        VALUES (?, ?, ?, ?, 'email', 'free', 0, 5, ?)
        """,
        (user_id, email, payload.full_name.strip(), hash_password(payload.password), now),
    )
    await db.commit()

    cur = await db.execute("SELECT * FROM users WHERE id = ?", (user_id,))
    user = await cur.fetchone()
    token = create_access_token(user_id)
    return TokenResponse(access_token=token, user=row_to_user_out(user))


@router.post("/login", response_model=TokenResponse)
async def login(payload: LoginRequest, db: aiosqlite.Connection = Depends(get_db)):
    email = payload.email.lower().strip()
    cur = await db.execute("SELECT * FROM users WHERE email = ?", (email,))
    user = await cur.fetchone()
    if not user or not verify_password(payload.password, user["password_hash"]):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid email or password.",
        )
    token = create_access_token(user["id"])
    return TokenResponse(access_token=token, user=row_to_user_out(user))


@router.post("/demo", response_model=TokenResponse)
async def demo_login(db: aiosqlite.Connection = Depends(get_db)):
    demo_email = "demo@agenticnotebook.ai"
    cur = await db.execute("SELECT * FROM users WHERE email = ?", (demo_email,))
    user = await cur.fetchone()
    if not user:
        user_id = str(uuid.uuid4())
        now = utcnow_iso()
        await db.execute(
            """
            INSERT INTO users (id, email, full_name, password_hash, auth_provider, plan, ai_generations_used, ai_generations_limit, created_at)
            VALUES (?, ?, ?, ?, 'demo', 'monthly', 2, 20, ?)
            """,
            (user_id, demo_email, "Ada Lovelace", hash_password("DemoPass123"), now),
        )
        await db.commit()
        await seed_demo_workspace(db, user_id)
        cur = await db.execute("SELECT * FROM users WHERE id = ?", (user_id,))
        user = await cur.fetchone()

    token = create_access_token(user["id"])
    return TokenResponse(access_token=token, user=row_to_user_out(user))


@router.get("/me", response_model=UserOut)
async def get_me(user: aiosqlite.Row = Depends(get_current_user)):
    return row_to_user_out(user)
