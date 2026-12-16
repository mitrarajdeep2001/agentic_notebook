import json
import re
import uuid
import httpx

from app.config import settings


def _eid() -> str:
    return str(uuid.uuid4())


def _extract_topic(prompt: str) -> str:
    cleaned = re.sub(
        r"^(explain|summarize|create|make|build|write|draw|turn|generate|research|plan)\s+",
        "",
        prompt.strip(),
        flags=re.IGNORECASE,
    )
    cleaned = re.sub(r"\s+(as a sketchnote|into study notes|on this page|for me)$", "", cleaned, flags=re.IGNORECASE)
    return cleaned[:48].strip().title() or "Study Notes"


def _built_in_generate(prompt: str, template: str, existing_count: int) -> tuple[str, list[dict], list[dict]]:
    low = prompt.lower()
    y_offset = 40.0 if existing_count == 0 else min(420.0, 60.0 + existing_count * 45.0)
    topic = _extract_topic(prompt)

    steps = [
        {"title": "Read the page and template", "status": "done"},
        {"title": f"Planned layout for {template.replace('_', ' ')}", "status": "done"},
        {"title": "Drew structured visual blocks & connectors", "status": "done"},
        {"title": "Wrote key points and summary sticky", "status": "done"},
    ]

    if "water cycle" in low:
        elements = [
            {
                "id": _eid(),
                "type": "text",
                "x": 56,
                "y": y_offset,
                "width": 380,
                "height": 46,
                "color": "#0F172A",
                "text": "The Water Cycle",
                "font_style": "handwritten",
                "font_size": 32,
                "highlighted": True,
                "highlight_color": "#BAE6FD",
                "z_index": existing_count + 1,
            },
            {
                "id": _eid(),
                "type": "shape",
                "x": 56,
                "y": y_offset + 68,
                "width": 180,
                "height": 88,
                "shape_kind": "rounded",
                "color": "#0284C7",
                "fill_color": "#E0F2FE",
                "stroke_width": 2.0,
                "text": "☀️ Evaporation\nSun warms surface water into vapor",
                "font_size": 13,
                "z_index": existing_count + 2,
            },
            {
                "id": _eid(),
                "type": "arrow",
                "x": 244,
                "y": y_offset + 112,
                "width": 44,
                "height": 18,
                "color": "#0284C7",
                "stroke_width": 2.5,
                "points": [{"x": 244, "y": y_offset + 112}, {"x": 288, "y": y_offset + 112}],
                "z_index": existing_count + 3,
            },
            {
                "id": _eid(),
                "type": "shape",
                "x": 296,
                "y": y_offset + 68,
                "width": 180,
                "height": 88,
                "shape_kind": "rounded",
                "color": "#6366F1",
                "fill_color": "#EEF2FF",
                "stroke_width": 2.0,
                "text": "☁️ Condensation\nCooling vapor forms cloud droplets",
                "font_size": 13,
                "z_index": existing_count + 4,
            },
            {
                "id": _eid(),
                "type": "arrow",
                "x": 484,
                "y": y_offset + 112,
                "width": 44,
                "height": 18,
                "color": "#6366F1",
                "stroke_width": 2.5,
                "points": [{"x": 484, "y": y_offset + 112}, {"x": 528, "y": y_offset + 112}],
                "z_index": existing_count + 5,
            },
            {
                "id": _eid(),
                "type": "shape",
                "x": 536,
                "y": y_offset + 68,
                "width": 180,
                "height": 88,
                "shape_kind": "rounded",
                "color": "#059669",
                "fill_color": "#D1FAE5",
                "stroke_width": 2.0,
                "text": "🌧️ Precipitation\nRain & snow replenish rivers & soil",
                "font_size": 13,
                "z_index": existing_count + 6,
            },
            {
                "id": _eid(),
                "type": "sticky",
                "x": 56,
                "y": y_offset + 180,
                "width": 290,
                "height": 115,
                "color": "#78350F",
                "fill_color": "#FEF08A",
                "text": "Key Insight ✏️\nCollection & runoff complete the continuous cycle powered by solar energy and gravity.",
                "font_style": "handwritten",
                "font_size": 14,
                "z_index": existing_count + 7,
            },
        ]
        reply = "Sketched the Water Cycle flow diagram with editable shapes, arrows, and a handwritten recap sticky."
        return reply, steps, elements

    if any(k in low for k in ("weekly", "daily", "plan", "to-do", "todo", "schedule")):
        elements = [
            {
                "id": _eid(),
                "type": "text",
                "x": 56,
                "y": y_offset,
                "width": 360,
                "height": 46,
                "color": "#0F172A",
                "text": topic,
                "font_style": "handwritten",
                "font_size": 30,
                "highlighted": True,
                "highlight_color": "#DDD6FE",
                "z_index": existing_count + 1,
            },
            {
                "id": _eid(),
                "type": "table",
                "x": 56,
                "y": y_offset + 64,
                "width": 470,
                "height": 170,
                "color": "#334155",
                "fill_color": "#F8FAFC",
                "rows": [
                    ["Focus Area", "Action Item", "Status"],
                    ["Deep Work", "Draft core architecture & specs", "In Progress"],
                    ["Review", "Verify tests & edge cases", "Planned"],
                    ["Ship", "Publish update & share notes", "Queued"],
                ],
                "z_index": existing_count + 2,
            },
            {
                "id": _eid(),
                "type": "sticky",
                "x": 550,
                "y": y_offset + 64,
                "width": 200,
                "height": 150,
                "color": "#065F46",
                "fill_color": "#D1FAE5",
                "text": "Top 3 Priorities ✅\n• Finish key milestone\n• Review notes\n• Schedule next sprint",
                "font_style": "handwritten",
                "font_size": 14,
                "z_index": existing_count + 3,
            },
        ]
        reply = f"Built an editable action table and priority sticky for '{topic}'."
        return reply, steps, elements

    if any(k in low for k in ("code", "python", "api", "algorithm", "flutter", "technical")):
        elements = [
            {
                "id": _eid(),
                "type": "text",
                "x": 56,
                "y": y_offset,
                "width": 400,
                "height": 44,
                "color": "#0F172A",
                "text": topic,
                "font_style": "handwritten",
                "font_size": 30,
                "highlighted": True,
                "highlight_color": "#E0E7FF",
                "z_index": existing_count + 1,
            },
            {
                "id": _eid(),
                "type": "code",
                "x": 56,
                "y": y_offset + 62,
                "width": 460,
                "height": 145,
                "language": "python",
                "text": f"# {topic}\ndef run_workflow(items: list[str]) -> dict:\n    return {{'count': len(items), 'status': 'ready'}}\n\nprint(run_workflow(['notes', 'diagrams', 'agent']))",
                "z_index": existing_count + 2,
            },
            {
                "id": _eid(),
                "type": "sticky",
                "x": 538,
                "y": y_offset + 62,
                "width": 210,
                "height": 145,
                "color": "#5B21B6",
                "fill_color": "#EDE9FE",
                "text": "Architecture Note 💡\nKeep canvas elements declarative JSON so the AI agent & UI stay in sync.",
                "font_style": "handwritten",
                "font_size": 14,
                "z_index": existing_count + 3,
            },
        ]
        reply = f"Added a highlighted header, syntax-styled code snippet, and architecture sticky for '{topic}'."
        return reply, steps, elements

    # General intelligent sketchnote generator for any prompt
    elements = [
        {
            "id": _eid(),
            "type": "text",
            "x": 56,
            "y": y_offset,
            "width": 420,
            "height": 46,
            "color": "#0F172A",
            "text": topic,
            "font_style": "handwritten",
            "font_size": 32,
            "highlighted": True,
            "highlight_color": "#FEF08A",
            "z_index": existing_count + 1,
        },
        {
            "id": _eid(),
            "type": "shape",
            "x": 56,
            "y": y_offset + 66,
            "width": 195,
            "height": 84,
            "shape_kind": "rounded",
            "color": "#6366F1",
            "fill_color": "#EEF2FF",
            "stroke_width": 2.0,
            "text": f"1. Core Concept\nFoundations of {topic[:24]}",
            "font_size": 13,
            "z_index": existing_count + 2,
        },
        {
            "id": _eid(),
            "type": "arrow",
            "x": 259,
            "y": y_offset + 108,
            "width": 46,
            "height": 18,
            "color": "#8B5CF6",
            "stroke_width": 2.5,
            "points": [{"x": 259, "y": y_offset + 108}, {"x": 305, "y": y_offset + 108}],
            "z_index": existing_count + 3,
        },
        {
            "id": _eid(),
            "type": "shape",
            "x": 313,
            "y": y_offset + 66,
            "width": 195,
            "height": 84,
            "shape_kind": "rounded",
            "color": "#D946EF",
            "fill_color": "#FAE8FF",
            "stroke_width": 2.0,
            "text": "2. Key Mechanism\nHow components interact",
            "font_size": 13,
            "z_index": existing_count + 4,
        },
        {
            "id": _eid(),
            "type": "arrow",
            "x": 516,
            "y": y_offset + 108,
            "width": 46,
            "height": 18,
            "color": "#D946EF",
            "stroke_width": 2.5,
            "points": [{"x": 516, "y": y_offset + 108}, {"x": 562, "y": y_offset + 108}],
            "z_index": existing_count + 5,
        },
        {
            "id": _eid(),
            "type": "shape",
            "x": 570,
            "y": y_offset + 66,
            "width": 195,
            "height": 84,
            "shape_kind": "rounded",
            "color": "#10B981",
            "fill_color": "#D1FAE5",
            "stroke_width": 2.0,
            "text": "3. Practical Output\nReal-world takeaway",
            "font_size": 13,
            "z_index": existing_count + 6,
        },
        {
            "id": _eid(),
            "type": "text",
            "x": 56,
            "y": y_offset + 174,
            "width": 410,
            "height": 120,
            "color": "#1E293B",
            "text": f"Key Takeaways\n• Visualizes '{prompt[:60]}'\n• All blocks, arrows & notes can be dragged or edited\n• Ask the agent anytime to expand or refine any section",
            "font_style": "sans",
            "font_size": 14,
            "z_index": existing_count + 7,
        },
        {
            "id": _eid(),
            "type": "sticky",
            "x": 500,
            "y": y_offset + 174,
            "width": 250,
            "height": 120,
            "color": "#78350F",
            "fill_color": "#FEF08A",
            "text": f"Recap ✏️\n{topic}: break complex ideas into connected visual steps.",
            "font_style": "handwritten",
            "font_size": 14,
            "z_index": existing_count + 8,
        },
    ]
    reply = f"Done! Created a 3-part sketchnote diagram, key takeaways, and a recap sticky for '{topic}'."
    return reply, steps, elements


async def _try_openai(prompt: str, template: str, api_key: str) -> tuple[str, list[dict], list[dict]] | None:
    system_prompt = (
        "You are the Inkfolio Notebook Agent. Return ONLY valid JSON with keys: "
        "`reply` (string), `steps` (array of {title, status:'done'}), and `elements` (array of 3-6 canvas objects "
        "with keys: id, type in ['text','shape','arrow','sticky','code','equation'], x, y, width, height, color, fill_color, text, font_style in ['sans','handwritten','mono'], font_size, highlighted)."
    )
    try:
        async with httpx.AsyncClient(timeout=20.0) as client:
            resp = await client.post(
                "https://api.openai.com/v1/chat/completions",
                headers={"Authorization": f"Bearer {api_key}"},
                json={
                    "model": "gpt-4o-mini",
                    "response_format": {"type": "json_object"},
                    "messages": [
                        {"role": "system", "content": system_prompt},
                        {"role": "user", "content": f"Template: {template}\nPrompt: {prompt}"},
                    ],
                },
            )
            if resp.status_code != 200:
                return None
            data = resp.json()
            raw = data["choices"][0]["message"]["content"]
            parsed = json.loads(raw)
            elements = parsed.get("elements", [])
            for el in elements:
                el.setdefault("id", _eid())
            return parsed.get("reply", "Updated page!"), parsed.get("steps", []), elements
    except Exception:
        return None


async def _try_gemini(prompt: str, template: str, api_key: str) -> tuple[str, list[dict], list[dict]] | None:
    url = f"https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key={api_key}"
    instruction = (
        "You are the Inkfolio Notebook Agent. Respond ONLY with JSON: "
        '{"reply": "...", "steps": [{"title": "...", "status": "done"}], '
        '"elements": [{"type": "text|shape|sticky|code|equation", "x": 60, "y": 60, "width": 260, "height": 90, '
        '"color": "#111827", "fill_color": "#FEF08A", "text": "...", "font_style": "handwritten|sans", "font_size": 15, "highlighted": false}]}. '
        f"Page template: {template}. User request: {prompt}"
    )
    try:
        async with httpx.AsyncClient(timeout=20.0) as client:
            resp = await client.post(
                url,
                json={
                    "contents": [{"parts": [{"text": instruction}]}],
                    "generationConfig": {"responseMimeType": "application/json"},
                },
            )
            if resp.status_code != 200:
                return None
            data = resp.json()
            raw = data["candidates"][0]["content"]["parts"][0]["text"]
            parsed = json.loads(raw)
            elements = parsed.get("elements", [])
            for el in elements:
                el.setdefault("id", _eid())
            return parsed.get("reply", "Updated page!"), parsed.get("steps", []), elements
    except Exception:
        return None


async def run_notebook_agent(
    prompt: str,
    template: str,
    existing_elements: list[dict],
    user_openai_key: str = "",
    user_gemini_key: str = "",
) -> tuple[str, list[dict], list[dict]]:
    openai_key = user_openai_key or settings.openai_api_key
    gemini_key = user_gemini_key or settings.gemini_api_key

    if gemini_key:
        res = await _try_gemini(prompt, template, gemini_key)
        if res:
            return res

    if openai_key:
        res = await _try_openai(prompt, template, openai_key)
        if res:
            return res

    return _built_in_generate(prompt, template, len(existing_elements))
