from typing import Any
from pydantic import BaseModel, EmailStr, Field


class UserOut(BaseModel):
    id: str
    email: str
    full_name: str
    auth_provider: str
    plan: str
    ai_generations_used: int
    ai_generations_limit: int
    byo_backend_enabled: bool
    byo_server_url: str
    has_openai_key: bool = False
    has_gemini_key: bool = False
    has_browserbase_key: bool = False
    has_fish_audio_key: bool = False
    created_at: str


class RegisterRequest(BaseModel):
    full_name: str = Field(min_length=1, max_length=120)
    email: EmailStr
    password: str = Field(min_length=8, max_length=128)


class LoginRequest(BaseModel):
    email: EmailStr
    password: str


class TokenResponse(BaseModel):
    access_token: str
    token_type: str = "bearer"
    user: UserOut


class CanvasElement(BaseModel):
    id: str
    type: str  # stroke, highlighter, text, sticky, shape, arrow, table, code, equation, link, image
    x: float = 0.0
    y: float = 0.0
    width: float = 200.0
    height: float = 100.0
    rotation: float = 0.0
    color: str = "#111827"
    fill_color: str = "#FEF08A"
    stroke_width: float = 2.5
    text: str = ""
    font_style: str = "sans"  # sans, handwritten, mono
    font_size: float = 16.0
    highlighted: bool = False
    highlight_color: str = "#FEF08A"
    points: list[dict[str, float]] = Field(default_factory=list)
    shape_kind: str = "rect"  # rect, rounded, circle, diamond
    rows: list[list[str]] = Field(default_factory=list)
    language: str = "python"
    latex: str = ""
    url: str = ""
    meta: dict[str, Any] = Field(default_factory=dict)
    z_index: int = 0


class NotebookCreate(BaseModel):
    title: str = Field(min_length=1, max_length=200)
    emoji: str = "📓"
    cover_style: str = "violet"
    default_template: str = "dotted"


class NotebookUpdate(BaseModel):
    title: str | None = None
    emoji: str | None = None
    cover_style: str | None = None
    default_template: str | None = None
    is_public: bool | None = None


class PageOut(BaseModel):
    id: str
    notebook_id: str
    page_number: int
    title: str
    template: str
    elements: list[dict[str, Any]]
    background_color: str
    created_at: str
    updated_at: str


class NotebookOut(BaseModel):
    id: str
    user_id: str
    title: str
    emoji: str
    cover_style: str
    default_template: str
    is_public: bool
    share_slug: str
    page_count: int = 0
    created_at: str
    updated_at: str
    pages: list[PageOut] = Field(default_factory=list)


class PageCreate(BaseModel):
    title: str = "Untitled Page"
    template: str | None = None
    elements: list[dict[str, Any]] = Field(default_factory=list)


class PageUpdate(BaseModel):
    title: str | None = None
    template: str | None = None
    elements: list[dict[str, Any]] | None = None
    background_color: str | None = None


class AgentRunRequest(BaseModel):
    page_id: str
    prompt: str = Field(min_length=1, max_length=4000)
    mode: str = "chat"  # chat, browser, voice
    append_to_page: bool = True


class VoiceTranscribeRequest(BaseModel):
    page_id: str
    transcript: str = Field(default="", max_length=4000)
    style: str = "handwritten"  # handwritten, sticky, structured


class AgentMessageOut(BaseModel):
    id: str
    notebook_id: str
    page_id: str | None
    role: str
    mode: str
    content: str
    steps: list[dict[str, Any]]
    generated_elements: list[dict[str, Any]]
    sources: list[dict[str, Any]]
    created_at: str


class ScheduledTaskCreate(BaseModel):
    notebook_id: str
    page_id: str | None = None
    name: str = Field(min_length=1, max_length=160)
    prompt: str = Field(min_length=1, max_length=2000)
    schedule_label: str = "Every day · 8:00"
    cron_expr: str = "0 8 * * *"
    enabled: bool = True


class ScheduledTaskUpdate(BaseModel):
    name: str | None = None
    prompt: str | None = None
    schedule_label: str | None = None
    cron_expr: str | None = None
    enabled: bool | None = None


class TaskRunOut(BaseModel):
    id: str
    task_id: str
    status: str
    summary: str
    elements_added: int
    duration_ms: int
    ran_at: str


class ScheduledTaskOut(BaseModel):
    id: str
    user_id: str
    notebook_id: str
    notebook_title: str = ""
    page_id: str | None
    name: str
    prompt: str
    schedule_label: str
    cron_expr: str
    enabled: bool
    last_status: str
    last_run_at: str | None
    created_at: str
    runs: list[TaskRunOut] = Field(default_factory=list)


class SettingsUpdateRequest(BaseModel):
    full_name: str | None = None
    plan: str | None = None
    byo_backend_enabled: bool | None = None
    byo_server_url: str | None = None
    byo_api_key: str | None = None
    openai_api_key: str | None = None
    gemini_api_key: str | None = None
    browserbase_api_key: str | None = None
    fish_audio_api_key: str | None = None
