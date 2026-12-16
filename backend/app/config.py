from pathlib import Path
from pydantic_settings import BaseSettings, SettingsConfigDict


BASE_DIR = Path(__file__).resolve().parent.parent
DATA_DIR = BASE_DIR / "data"
DATA_DIR.mkdir(parents=True, exist_ok=True)


class Settings(BaseSettings):
    app_name: str = "Agentic Notebook API"
    secret_key: str = "agentic-notebook-dev-secret-change-in-production"
    algorithm: str = "HS256"
    access_token_expire_minutes: int = 60 * 24 * 7

    db_path: str = str(DATA_DIR / "agentic_notebook.db")

    openai_api_key: str = ""
    gemini_api_key: str = ""
    browserbase_api_key: str = ""
    browserbase_project_id: str = ""
    fish_audio_api_key: str = ""

    model_config = SettingsConfigDict(
        env_file=str(BASE_DIR / ".env"),
        env_file_encoding="utf-8",
        extra="ignore",
    )


settings = Settings()
