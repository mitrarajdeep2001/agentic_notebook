import json
import uuid
from datetime import datetime, timezone
import aiosqlite


def _id() -> str:
    return str(uuid.uuid4())


def _now() -> str:
    return datetime.now(timezone.utc).isoformat()


def build_photosynthesis_elements() -> list[dict]:
    return [
        {
            "id": _id(),
            "type": "text",
            "x": 56,
            "y": 42,
            "width": 360,
            "height": 48,
            "color": "#0F172A",
            "text": "Photosynthesis",
            "font_style": "handwritten",
            "font_size": 34,
            "highlighted": True,
            "highlight_color": "#FEF08A",
            "z_index": 1,
        },
        {
            "id": _id(),
            "type": "text",
            "x": 56,
            "y": 96,
            "width": 380,
            "height": 30,
            "color": "#64748B",
            "text": "how plants turn sunlight into food",
            "font_style": "handwritten",
            "font_size": 18,
            "highlighted": False,
            "z_index": 2,
        },
        {
            "id": _id(),
            "type": "shape",
            "x": 56,
            "y": 154,
            "width": 175,
            "height": 86,
            "shape_kind": "rounded",
            "color": "#F59E0B",
            "fill_color": "#FEF3C7",
            "stroke_width": 2.0,
            "text": "☀️ Light energy\nCaptured by chlorophyll",
            "font_style": "sans",
            "font_size": 13,
            "z_index": 3,
        },
        {
            "id": _id(),
            "type": "arrow",
            "x": 238,
            "y": 197,
            "width": 52,
            "height": 20,
            "color": "#6366F1",
            "stroke_width": 2.5,
            "points": [{"x": 238, "y": 197}, {"x": 290, "y": 197}],
            "z_index": 4,
        },
        {
            "id": _id(),
            "type": "shape",
            "x": 298,
            "y": 154,
            "width": 185,
            "height": 86,
            "shape_kind": "rounded",
            "color": "#10B981",
            "fill_color": "#D1FAE5",
            "stroke_width": 2.0,
            "text": "🌿 Chloroplast\nCO₂ + H₂O reaction",
            "font_style": "sans",
            "font_size": 13,
            "z_index": 5,
        },
        {
            "id": _id(),
            "type": "arrow",
            "x": 490,
            "y": 197,
            "width": 52,
            "height": 20,
            "color": "#6366F1",
            "stroke_width": 2.5,
            "points": [{"x": 490, "y": 197}, {"x": 542, "y": 197}],
            "z_index": 6,
        },
        {
            "id": _id(),
            "type": "shape",
            "x": 550,
            "y": 154,
            "width": 180,
            "height": 86,
            "shape_kind": "rounded",
            "color": "#8B5CF6",
            "fill_color": "#EDE9FE",
            "stroke_width": 2.0,
            "text": "🍬 Glucose + O₂\nStored chemical energy",
            "font_style": "sans",
            "font_size": 13,
            "z_index": 7,
        },
        {
            "id": _id(),
            "type": "text",
            "x": 56,
            "y": 276,
            "width": 410,
            "height": 150,
            "color": "#1E293B",
            "text": "Key points\n• Light-dependent reactions occur in thylakoid membranes\n• Calvin cycle fixes CO₂ into glucose in the stroma\n• Oxygen is released as a vital byproduct",
            "font_style": "sans",
            "font_size": 14,
            "highlighted": False,
            "z_index": 8,
        },
        {
            "id": _id(),
            "type": "sticky",
            "x": 500,
            "y": 276,
            "width": 230,
            "height": 140,
            "color": "#78350F",
            "fill_color": "#FEF08A",
            "text": "Recap ✏️\n\n6CO₂ + 6H₂O + light\n→ C₆H₁₂O₆ + 6O₂",
            "font_style": "handwritten",
            "font_size": 15,
            "z_index": 9,
        },
        {
            "id": _id(),
            "type": "equation",
            "x": 56,
            "y": 448,
            "width": 410,
            "height": 64,
            "color": "#312E81",
            "fill_color": "#EEF2FF",
            "latex": r"6CO_2 + 6H_2O + h\nu \longrightarrow C_6H_{12}O_6 + 6O_2",
            "text": "6CO₂ + 6H₂O + hν  ⟶  C₆H₁₂O₆ + 6O₂",
            "z_index": 10,
        },
    ]


def build_water_cycle_elements() -> list[dict]:
    return [
        {
            "id": _id(),
            "type": "text",
            "x": 56,
            "y": 40,
            "width": 360,
            "height": 48,
            "color": "#0F172A",
            "text": "The Water Cycle",
            "font_style": "handwritten",
            "font_size": 34,
            "highlighted": True,
            "highlight_color": "#BAE6FD",
            "z_index": 1,
        },
        {
            "id": _id(),
            "type": "shape",
            "x": 56,
            "y": 124,
            "width": 190,
            "height": 95,
            "shape_kind": "rounded",
            "color": "#0284C7",
            "fill_color": "#E0F2FE",
            "stroke_width": 2.0,
            "text": "🌊 Evaporation\nSolar heat lifts vapor from oceans & lakes",
            "font_size": 13,
            "z_index": 2,
        },
        {
            "id": _id(),
            "type": "arrow",
            "x": 254,
            "y": 170,
            "width": 50,
            "height": 20,
            "color": "#0284C7",
            "stroke_width": 2.5,
            "points": [{"x": 254, "y": 170}, {"x": 304, "y": 170}],
            "z_index": 3,
        },
        {
            "id": _id(),
            "type": "shape",
            "x": 312,
            "y": 124,
            "width": 190,
            "height": 95,
            "shape_kind": "rounded",
            "color": "#6366F1",
            "fill_color": "#EEF2FF",
            "stroke_width": 2.0,
            "text": "☁️ Condensation\nVapor cools high up & forms clouds",
            "font_size": 13,
            "z_index": 4,
        },
        {
            "id": _id(),
            "type": "arrow",
            "x": 510,
            "y": 170,
            "width": 50,
            "height": 20,
            "color": "#6366F1",
            "stroke_width": 2.5,
            "points": [{"x": 510, "y": 170}, {"x": 560, "y": 170}],
            "z_index": 5,
        },
        {
            "id": _id(),
            "type": "shape",
            "x": 568,
            "y": 124,
            "width": 190,
            "height": 95,
            "shape_kind": "rounded",
            "color": "#059669",
            "fill_color": "#D1FAE5",
            "stroke_width": 2.0,
            "text": "🌧️ Precipitation\nRain & snow return fresh water to land",
            "font_size": 13,
            "z_index": 6,
        },
        {
            "id": _id(),
            "type": "sticky",
            "x": 56,
            "y": 264,
            "width": 280,
            "height": 130,
            "color": "#831843",
            "fill_color": "#FCE7F3",
            "text": "Voice Note 🎙️\n\n“...remind me to email the lab results before Friday's hydrology seminar.”",
            "font_style": "handwritten",
            "font_size": 15,
            "z_index": 7,
        },
    ]


async def seed_demo_workspace(db: aiosqlite.Connection, user_id: str) -> None:
    now = _now()
    bio_id = _id()
    earth_id = _id()

    await db.execute(
        """
        INSERT INTO notebooks (id, user_id, title, emoji, cover_style, default_template, is_public, share_slug, created_at, updated_at)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        """,
        (bio_id, user_id, "Biology · Photosynthesis", "🔬", "violet", "dotted", 1, "biology-demo", now, now),
    )
    await db.execute(
        """
        INSERT INTO notebooks (id, user_id, title, emoji, cover_style, default_template, is_public, share_slug, created_at, updated_at)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        """,
        (earth_id, user_id, "Earth Science Sketchnotes", "🌍", "ocean", "lined", 0, f"earth-{earth_id[:6]}", now, now),
    )

    page1_id = _id()
    page2_id = _id()
    await db.execute(
        """
        INSERT INTO pages (id, notebook_id, page_number, title, template, elements_json, background_color, created_at, updated_at)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
        """,
        (page1_id, bio_id, 1, "Photosynthesis Overview", "dotted", json.dumps(build_photosynthesis_elements()), "#FFFFFF", now, now),
    )
    await db.execute(
        """
        INSERT INTO pages (id, notebook_id, page_number, title, template, elements_json, background_color, created_at, updated_at)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
        """,
        (
            page2_id,
            bio_id,
            2,
            "Lab Notes & Enzyme Kinetics",
            "cornell_notes",
            json.dumps([
                {
                    "id": _id(),
                    "type": "code",
                    "x": 60,
                    "y": 90,
                    "width": 440,
                    "height": 140,
                    "language": "python",
                    "text": "def photosynthetic_rate(light_intensity, co2):\n    return round((light_intensity * co2) / (light_intensity + co2 + 1.0), 3)\n\nprint(photosynthetic_rate(120, 400))",
                    "z_index": 1,
                }
            ]),
            "#FFFFFF",
            now,
            now,
        ),
    )

    earth_page_id = _id()
    await db.execute(
        """
        INSERT INTO pages (id, notebook_id, page_number, title, template, elements_json, background_color, created_at, updated_at)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
        """,
        (earth_page_id, earth_id, 1, "The Water Cycle", "lined", json.dumps(build_water_cycle_elements()), "#FFFFFF", now, now),
    )

    # Seed initial agent conversation on Biology notebook
    await db.execute(
        """
        INSERT INTO agent_messages (id, notebook_id, page_id, role, mode, content, steps_json, generated_elements_json, sources_json, created_at)
        VALUES (?, ?, ?, 'user', 'chat', ?, '[]', '[]', '[]', ?)
        """,
        (_id(), bio_id, page1_id, "Turn chapter 4 into an illustrated study page", now),
    )
    steps = [
        {"title": "Read the page and template", "status": "done"},
        {"title": "Planned a 3-part layout", "status": "done"},
        {"title": "Drew the flow diagram", "status": "done"},
        {"title": "Wrote key points", "status": "done"},
        {"title": "Added a recap sticky", "status": "done"},
    ]
    await db.execute(
        """
        INSERT INTO agent_messages (id, notebook_id, page_id, role, mode, content, steps_json, generated_elements_json, sources_json, created_at)
        VALUES (?, ?, ?, 'assistant', 'chat', ?, ?, '[]', '[]', ?)
        """,
        (
            _id(),
            bio_id,
            page1_id,
            "Done! Every stroke, label and sticky is a real element — drag, recolor or ask me to revise.",
            json.dumps(steps),
            now,
        ),
    )

    # Seed scheduled tasks matching the reference landing page
    t1, t2, t3 = _id(), _id(), _id()
    tasks = [
        (t1, user_id, bio_id, page2_id, "Morning AI trends", "Research latest AI study tools and summarize 3 takeaways", "Weekdays · 8:00", "0 8 * * 1-5", 1, "success", now, now),
        (t2, user_id, bio_id, page1_id, "Weekly review page", "Create a weekly recap sticky note with key biology terms", "Sundays · 18:00", "0 18 * * 0", 1, "success", now, now),
        (t3, user_id, earth_id, earth_page_id, "Daily planner", "Add today's top 3 study priorities to the page", "Every day · 6:30", "30 6 * * *", 0, "pending", None, now),
    ]
    await db.executemany(
        """
        INSERT INTO scheduled_tasks (id, user_id, notebook_id, page_id, name, prompt, schedule_label, cron_expr, enabled, last_status, last_run_at, created_at)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        """,
        tasks,
    )
    await db.execute(
        """
        INSERT INTO task_runs (id, task_id, status, summary, elements_added, duration_ms, ran_at)
        VALUES (?, ?, 'success', 'Added 3 curated notes and recap sticky', 4, 840, ?)
        """,
        (_id(), t1, now),
    )
    await db.execute(
        """
        INSERT INTO task_runs (id, task_id, status, summary, elements_added, duration_ms, ran_at)
        VALUES (?, ?, 'success', 'Refreshed weekly study highlights', 3, 620, ?)
        """,
        (_id(), t2, now),
    )
    await db.commit()
