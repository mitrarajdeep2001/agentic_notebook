from datetime import datetime, timedelta, timezone
import re
from fastapi import Depends, HTTPException, status
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from jose import JWTError, jwt
from passlib.context import CryptContext
import aiosqlite

from app.config import settings
from app.database import get_db
from app.schemas import UserOut


pwd_context = CryptContext(schemes=["bcrypt"], deprecated="auto")
bearer_scheme = HTTPBearer(auto_error=False)


def utcnow_iso() -> str:
    return datetime.now(timezone.utc).isoformat()


def validate_password_strength(password: str) -> None:
    if len(password) < 8:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Password must be at least 8 characters long.",
        )
    if not re.search(r"[A-Za-z]", password):
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Password must contain at least one letter.",
        )
    if not re.search(r"[0-9]", password):
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Password must contain at least one number.",
        )


def hash_password(password: str) -> str:
    return pwd_context.hash(password)


def verify_password(plain_password: str, password_hash: str) -> bool:
    return pwd_context.verify(plain_password, password_hash)


def create_access_token(user_id: str) -> str:
    expire = datetime.now(timezone.utc) + timedelta(minutes=settings.access_token_expire_minutes)
    payload = {"sub": user_id, "exp": expire}
    return jwt.encode(payload, settings.secret_key, algorithm=settings.algorithm)


def row_to_user_out(row: aiosqlite.Row) -> UserOut:
    return UserOut(
        id=row["id"],
        email=row["email"],
        full_name=row["full_name"],
        auth_provider=row["auth_provider"],
        plan=row["plan"],
        ai_generations_used=row["ai_generations_used"],
        ai_generations_limit=row["ai_generations_limit"],
        byo_backend_enabled=bool(row["byo_backend_enabled"]),
        byo_server_url=row["byo_server_url"],
        has_openai_key=bool(row["openai_api_key"] or settings.openai_api_key),
        has_gemini_key=bool(row["gemini_api_key"] or settings.gemini_api_key),
        has_browserbase_key=bool(row["browserbase_api_key"] or settings.browserbase_api_key),
        has_fish_audio_key=bool(row["fish_audio_api_key"] or settings.fish_audio_api_key),
        created_at=row["created_at"],
    )


async def get_current_user(
    credentials: HTTPAuthorizationCredentials | None = Depends(bearer_scheme),
    db: aiosqlite.Connection = Depends(get_db),
) -> aiosqlite.Row:
    if not credentials or not credentials.credentials:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Authentication required.",
        )
    try:
        payload = jwt.decode(
            credentials.credentials, settings.secret_key, algorithms=[settings.algorithm]
        )
        user_id = payload.get("sub")
        if not user_id:
            raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Invalid token.")
    except JWTError as exc:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid or expired token.",
        ) from exc

    cursor = await db.execute("SELECT * FROM users WHERE id = ?", (user_id,))
    user = await cursor.fetchone()
    if not user:
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="User not found.")
    return user


def check_ai_quota(user: aiosqlite.Row) -> None:
    if bool(user["byo_backend_enabled"]):
        return
    if user["plan"] == "free" and user["ai_generations_used"] >= user["ai_generations_limit"]:
        raise HTTPException(
            status_code=status.HTTP_402_PAYMENT_REQUIRED,
            detail="Free plan limit of 5 AI generations reached. Upgrade your plan or connect CloudHike BYO Backend in Settings.",
        )
    if user["plan"] == "monthly" and user["ai_generations_used"] >= 20:
        raise HTTPException(
            status_code=status.HTTP_402_PAYMENT_REQUIRED,
            detail="Monthly plan limit of 20 AI generations reached.",
        )
    if user["plan"] == "yearly" and user["ai_generations_used"] >= 30:
        raise HTTPException(
            status_code=status.HTTP_402_PAYMENT_REQUIRED,
            detail="Yearly plan limit of 30 AI generations reached.",
        )


def check_notebook_quota(user: aiosqlite.Row, current_count: int) -> None:
    if bool(user["byo_backend_enabled"]):
        return
    if user["plan"] == "free" and current_count >= 2:
        raise HTTPException(
            status_code=status.HTTP_402_PAYMENT_REQUIRED,
            detail="Free plan allows up to 2 notebooks. Upgrade to Monthly/Yearly or connect your CloudHike BYO Backend.",
        )
