import json
import uuid
from fastapi import APIRouter, Depends, HTTPException, status
import aiosqlite

from app.auth import check_notebook_quota, get_current_user, utcnow_iso
from app.database import get_db
from app.models import TEMPLATE_IDS, TEMPLATES
from app.schemas import NotebookCreate, NotebookOut, NotebookUpdate, PageCreate, PageOut, PageUpdate


router = APIRouter(prefix="/api", tags=["notebooks"])


def _row_to_page(row: aiosqlite.Row) -> PageOut:
    return PageOut(
        id=row["id"],
        notebook_id=row["notebook_id"],
        page_number=row["page_number"],
        title=row["title"],
        template=row["template"],
        elements=json.loads(row["elements_json"] or "[]"),
        background_color=row["background_color"],
        created_at=row["created_at"],
        updated_at=row["updated_at"],
    )


async def _load_notebook(db: aiosqlite.Connection, notebook_id: str, user_id: str) -> NotebookOut:
    cur = await db.execute(
        "SELECT * FROM notebooks WHERE id = ? AND user_id = ?",
        (notebook_id, user_id),
    )
    nb = await cur.fetchone()
    if not nb:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Notebook not found.")

    p_cur = await db.execute(
        "SELECT * FROM pages WHERE notebook_id = ? ORDER BY page_number ASC",
        (notebook_id,),
    )
    pages = [_row_to_page(r) for r in await p_cur.fetchall()]
    return NotebookOut(
        id=nb["id"],
        user_id=nb["user_id"],
        title=nb["title"],
        emoji=nb["emoji"],
        cover_style=nb["cover_style"],
        default_template=nb["default_template"],
        is_public=bool(nb["is_public"]),
        share_slug=nb["share_slug"],
        page_count=len(pages),
        created_at=nb["created_at"],
        updated_at=nb["updated_at"],
        pages=pages,
    )


@router.get("/templates")
async def list_templates():
    return {"templates": TEMPLATES}


@router.get("/notebooks", response_model=list[NotebookOut])
async def list_notebooks(
    user: aiosqlite.Row = Depends(get_current_user),
    db: aiosqlite.Connection = Depends(get_db),
):
    cur = await db.execute(
        """
        SELECT n.*, COUNT(p.id) AS page_count
        FROM notebooks n
        LEFT JOIN pages p ON p.notebook_id = n.id
        WHERE n.user_id = ?
        GROUP BY n.id
        ORDER BY n.updated_at DESC
        """,
        (user["id"],),
    )
    rows = await cur.fetchall()
    return [
        NotebookOut(
            id=r["id"],
            user_id=r["user_id"],
            title=r["title"],
            emoji=r["emoji"],
            cover_style=r["cover_style"],
            default_template=r["default_template"],
            is_public=bool(r["is_public"]),
            share_slug=r["share_slug"],
            page_count=r["page_count"],
            created_at=r["created_at"],
            updated_at=r["updated_at"],
            pages=[],
        )
        for r in rows
    ]


@router.post("/notebooks", response_model=NotebookOut, status_code=status.HTTP_201_CREATED)
async def create_notebook(
    payload: NotebookCreate,
    user: aiosqlite.Row = Depends(get_current_user),
    db: aiosqlite.Connection = Depends(get_db),
):
    c_cur = await db.execute("SELECT COUNT(*) AS cnt FROM notebooks WHERE user_id = ?", (user["id"],))
    count_row = await c_cur.fetchone()
    check_notebook_quota(user, count_row["cnt"])

    template = payload.default_template if payload.default_template in TEMPLATE_IDS else "dotted"
    nb_id = str(uuid.uuid4())
    page_id = str(uuid.uuid4())
    now = utcnow_iso()
    slug = f"{nb_id[:8]}"

    await db.execute(
        """
        INSERT INTO notebooks (id, user_id, title, emoji, cover_style, default_template, is_public, share_slug, created_at, updated_at)
        VALUES (?, ?, ?, ?, ?, ?, 0, ?, ?, ?)
        """,
        (nb_id, user["id"], payload.title.strip(), payload.emoji, payload.cover_style, template, slug, now, now),
    )
    await db.execute(
        """
        INSERT INTO pages (id, notebook_id, page_number, title, template, elements_json, background_color, created_at, updated_at)
        VALUES (?, ?, 1, 'Page 1', ?, '[]', '#FFFFFF', ?, ?)
        """,
        (page_id, nb_id, template, now, now),
    )
    await db.commit()
    return await _load_notebook(db, nb_id, user["id"])


@router.get("/notebooks/{notebook_id}", response_model=NotebookOut)
async def get_notebook(
    notebook_id: str,
    user: aiosqlite.Row = Depends(get_current_user),
    db: aiosqlite.Connection = Depends(get_db),
):
    return await _load_notebook(db, notebook_id, user["id"])


@router.patch("/notebooks/{notebook_id}", response_model=NotebookOut)
async def update_notebook(
    notebook_id: str,
    payload: NotebookUpdate,
    user: aiosqlite.Row = Depends(get_current_user),
    db: aiosqlite.Connection = Depends(get_db),
):
    nb = await _load_notebook(db, notebook_id, user["id"])
    title = payload.title.strip() if payload.title is not None else nb.title
    emoji = payload.emoji if payload.emoji is not None else nb.emoji
    cover_style = payload.cover_style if payload.cover_style is not None else nb.cover_style
    default_template = (
        payload.default_template
        if payload.default_template in TEMPLATE_IDS
        else nb.default_template
    )
    is_public = int(payload.is_public) if payload.is_public is not None else int(nb.is_public)
    now = utcnow_iso()

    await db.execute(
        """
        UPDATE notebooks
        SET title = ?, emoji = ?, cover_style = ?, default_template = ?, is_public = ?, updated_at = ?
        WHERE id = ? AND user_id = ?
        """,
        (title, emoji, cover_style, default_template, is_public, now, notebook_id, user["id"]),
    )
    await db.commit()
    return await _load_notebook(db, notebook_id, user["id"])


@router.delete("/notebooks/{notebook_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_notebook(
    notebook_id: str,
    user: aiosqlite.Row = Depends(get_current_user),
    db: aiosqlite.Connection = Depends(get_db),
):
    cur = await db.execute(
        "DELETE FROM notebooks WHERE id = ? AND user_id = ?",
        (notebook_id, user["id"]),
    )
    await db.commit()
    if cur.rowcount == 0:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Notebook not found.")


@router.post("/notebooks/{notebook_id}/pages", response_model=PageOut, status_code=status.HTTP_201_CREATED)
async def create_page(
    notebook_id: str,
    payload: PageCreate,
    user: aiosqlite.Row = Depends(get_current_user),
    db: aiosqlite.Connection = Depends(get_db),
):
    nb = await _load_notebook(db, notebook_id, user["id"])
    next_num = max((p.page_number for p in nb.pages), default=0) + 1
    template = payload.template if payload.template in TEMPLATE_IDS else nb.default_template
    page_id = str(uuid.uuid4())
    now = utcnow_iso()

    await db.execute(
        """
        INSERT INTO pages (id, notebook_id, page_number, title, template, elements_json, background_color, created_at, updated_at)
        VALUES (?, ?, ?, ?, ?, ?, '#FFFFFF', ?, ?)
        """,
        (page_id, notebook_id, next_num, payload.title, template, json.dumps(payload.elements), now, now),
    )
    await db.execute("UPDATE notebooks SET updated_at = ? WHERE id = ?", (now, notebook_id))
    await db.commit()

    cur = await db.execute("SELECT * FROM pages WHERE id = ?", (page_id,))
    return _row_to_page(await cur.fetchone())


@router.patch("/notebooks/{notebook_id}/pages/{page_id}", response_model=PageOut)
async def update_page(
    notebook_id: str,
    page_id: str,
    payload: PageUpdate,
    user: aiosqlite.Row = Depends(get_current_user),
    db: aiosqlite.Connection = Depends(get_db),
):
    await _load_notebook(db, notebook_id, user["id"])
    cur = await db.execute(
        "SELECT * FROM pages WHERE id = ? AND notebook_id = ?",
        (page_id, notebook_id),
    )
    page = await cur.fetchone()
    if not page:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Page not found.")

    title = payload.title if payload.title is not None else page["title"]
    template = payload.template if payload.template in TEMPLATE_IDS else page["template"]
    elements_json = (
        json.dumps(payload.elements) if payload.elements is not None else page["elements_json"]
    )
    background_color = (
        payload.background_color if payload.background_color is not None else page["background_color"]
    )
    now = utcnow_iso()

    await db.execute(
        """
        UPDATE pages
        SET title = ?, template = ?, elements_json = ?, background_color = ?, updated_at = ?
        WHERE id = ?
        """,
        (title, template, elements_json, background_color, now, page_id),
    )
    await db.execute("UPDATE notebooks SET updated_at = ? WHERE id = ?", (now, notebook_id))
    await db.commit()

    cur = await db.execute("SELECT * FROM pages WHERE id = ?", (page_id,))
    return _row_to_page(await cur.fetchone())


@router.delete("/notebooks/{notebook_id}/pages/{page_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_page(
    notebook_id: str,
    page_id: str,
    user: aiosqlite.Row = Depends(get_current_user),
    db: aiosqlite.Connection = Depends(get_db),
):
    nb = await _load_notebook(db, notebook_id, user["id"])
    if len(nb.pages) <= 1:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Cannot delete the only page in a notebook.",
        )

    cur = await db.execute(
        "DELETE FROM pages WHERE id = ? AND notebook_id = ?",
        (page_id, notebook_id),
    )
    if cur.rowcount == 0:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Page not found.")

    # Renumber remaining pages sequentially
    rem = await db.execute(
        "SELECT id FROM pages WHERE notebook_id = ? ORDER BY page_number ASC",
        (notebook_id,),
    )
    for idx, row in enumerate(await rem.fetchall(), start=1):
        await db.execute("UPDATE pages SET page_number = ? WHERE id = ?", (idx, row["id"]))

    await db.execute("UPDATE notebooks SET updated_at = ? WHERE id = ?", (utcnow_iso(), notebook_id))
    await db.commit()
