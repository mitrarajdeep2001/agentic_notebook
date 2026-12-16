TEMPLATES = [
    {"id": "blank", "name": "Blank", "description": "A clean page with no guides", "category": "Basic"},
    {"id": "lined", "name": "Lined", "description": "Ruled lines for writing", "category": "Basic"},
    {"id": "grid", "name": "Grid", "description": "Squares for sketches and tables", "category": "Basic"},
    {"id": "dotted", "name": "Dotted", "description": "Dot grid for bullet journaling", "category": "Basic"},
    {"id": "daily_planner", "name": "Daily planner", "description": "Schedule, priorities and to-dos", "category": "Planners"},
    {"id": "weekly_planner", "name": "Weekly planner", "description": "Seven days at a glance", "category": "Planners"},
    {"id": "monthly_planner", "name": "Monthly planner", "description": "Calendar grid with goals", "category": "Planners"},
    {"id": "content_planner", "name": "Content planner", "description": "Ideas, platforms and status", "category": "Creators"},
    {"id": "brainstorm", "name": "Brainstorm", "description": "Mind map around one idea", "category": "Creators"},
    {"id": "idea_journal", "name": "Idea journal", "description": "Capture sparks as cards", "category": "Creators"},
    {"id": "study_notes", "name": "Study notes", "description": "Headings, key points, recap", "category": "Learning"},
    {"id": "cornell_notes", "name": "Cornell notes", "description": "Cues, notes and summary", "category": "Learning"},
    {"id": "research", "name": "Research", "description": "Question, sources, findings", "category": "Learning"},
    {"id": "project_plan", "name": "Project plan", "description": "Milestones and a task board", "category": "Developers"},
    {"id": "technical_notes", "name": "Technical notes", "description": "Context, code and decisions", "category": "Developers"},
]

TEMPLATE_IDS = {t["id"] for t in TEMPLATES}
