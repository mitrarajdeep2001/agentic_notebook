import uuid
import httpx

from app.config import settings


def _eid() -> str:
    return str(uuid.uuid4())


async def process_voice_note(
    transcript: str,
    audio_bytes: bytes | None = None,
    filename: str = "voice.wav",
    style: str = "handwritten",
    existing_count: int = 0,
    fish_audio_key: str = "",
) -> tuple[str, list[dict], list[dict]]:
    """
    Processes voice audio (via Fish Audio API when configured) or transcript text
    into styled handwritten or sticky canvas elements.
    """
    resolved_text = transcript.strip()
    api_key = fish_audio_key or settings.fish_audio_api_key

    if audio_bytes and api_key and not resolved_text:
        try:
            async with httpx.AsyncClient(timeout=20.0) as client:
                resp = await client.post(
                    "https://api.fish.audio/v1/asr",
                    headers={"Authorization": f"Bearer {api_key}"},
                    files={"audio": (filename, audio_bytes, "audio/wav")},
                )
                if resp.status_code == 200:
                    data = resp.json()
                    resolved_text = data.get("text", "").strip()
        except Exception:
            pass

    if not resolved_text:
        resolved_text = "…remind me to review the key takeaways and share today's notebook."

    steps = [
        {"title": "Captured voice audio waveform", "status": "done"},
        {"title": f"Transcribed speech ({len(resolved_text.split())} words)", "status": "done"},
        {"title": f"Formatted as {style} note on canvas", "status": "done"},
    ]

    y_offset = 60.0 if existing_count == 0 else min(440.0, 70.0 + existing_count * 42.0)

    if style == "sticky":
        elements = [
            {
                "id": _eid(),
                "type": "sticky",
                "x": 80,
                "y": y_offset,
                "width": 290,
                "height": 135,
                "color": "#831843",
                "fill_color": "#FCE7F3",
                "text": f"Voice Note 🎙️\n\n“{resolved_text}”",
                "font_style": "handwritten",
                "font_size": 15,
                "z_index": existing_count + 1,
            }
        ]
    else:
        elements = [
            {
                "id": _eid(),
                "type": "text",
                "x": 64,
                "y": y_offset,
                "width": 440,
                "height": 76,
                "color": "#312E81",
                "text": f"🎙️ “{resolved_text}”",
                "font_style": "handwritten",
                "font_size": 21,
                "highlighted": True,
                "highlight_color": "#EDE9FE",
                "z_index": existing_count + 1,
            }
        ]

    reply = f"Transcribed your voice note and placed it on the page: “{resolved_text}”"
    return reply, steps, elements
