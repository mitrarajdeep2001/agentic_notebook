import json
import re
from fastapi import APIRouter, Depends, HTTPException, Query, status
from fastapi.responses import Response
import aiosqlite

from app.auth import get_current_user
from app.database import get_db
from app.services.export_service import render_notebook_pdf, render_notebook_zip, render_page_png


router = APIRouter(prefix="/api", tags=["exports"])


def _safe_filename(name: str) -> str:
    cleaned = re.sub(r"[^A-Za-z0-9._-]+", "_", name).strip("_")
    return cleaned or "notebook"


async def _fetch_notebook_and_pages(
    db: aiosqlite.Connection, notebook_id: str, user_id: str
) -> tuple[dict, list[dict]]:
    nb_cur = await db.execute(
        "SELECT * FROM notebooks WHERE id = ? AND user_id = ?", (notebook_id, user_id)
    )
    nb = await nb_cur.fetchone()
    if not nb:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Notebook not found.")

    p_cur = await db.execute(
        "SELECT * FROM pages WHERE notebook_id = ? ORDER BY page_number ASC",
        (notebook_id,),
    )
    pages = []
    for r in await p_cur.fetchall():
        pages.append(
            {
                "id": r["id"],
                "notebook_id": r["notebook_id"],
                "page_number": r["page_number"],
                "title": r["title"],
                "template": r["template"],
                "elements": json.loads(r["elements_json"] or "[]"),
                "background_color": r["background_color"],
            }
        )
    return dict(nb), pages


@router.get("/notebooks/{notebook_id}/export/pdf")
async def export_pdf(
    notebook_id: str,
    user: aiosqlite.Row = Depends(get_current_user),
    db: aiosqlite.Connection = Depends(get_db),
):
    nb, pages = await _fetch_notebook_and_pages(db, notebook_id, user["id"])
    pdf_bytes = render_notebook_pdf(nb["title"], pages)
    fname = f"{_safe_filename(nb['title'])}.pdf"
    return Response(
        content=pdf_bytes,
        media_type="application/pdf",
        headers={"Content-Disposition": f'attachment; filename="{fname}"'},
    )


@router.get("/notebooks/{notebook_id}/export/png")
async def export_png(
    notebook_id: str,
    page_id: str | None = Query(default=None),
    user: aiosqlite.Row = Depends(get_current_user),
    db: aiosqlite.Connection = Depends(get_db),
):
    nb, pages = await _fetch_notebook_and_pages(db, notebook_id, user["id"])
    if not pages:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="No pages to export.")

    target = pages[0]
    if page_id:
        matches = [p for p in pages if p["id"] == page_id]
        if matches:
            target = matches[0]

    png_bytes = render_page_png(nb["title"], target)
    fname = f"{_safe_filename(nb['title'])}_page_{target['page_number']}.png"
    return Response(
        content=png_bytes,
        media_type="image/png",
        headers={"Content-Disposition": f'attachment; filename="{fname}"'},
    )


@router.get("/notebooks/{notebook_id}/export/zip")
async def export_zip(
    notebook_id: str,
    user: aiosqlite.Row = Depends(get_current_user),
    db: aiosqlite.Connection = Depends(get_db),
):
    nb, pages = await _fetch_notebook_and_pages(db, notebook_id, user["id"])
    zip_bytes = render_notebook_zip(nb, pages)
    fname = f"{_safe_filename(nb['title'])}.zip"
    return Response(
        content=zip_bytes,
        media_type="application/zip",
        headers={"Content-Disposition": f'attachment; filename="{fname}"'},
    )


@router.get("/share/{slug}")
async def get_shared_notebook(slug: str, db: aiosqlite.Connection = Depends(get_db)):
    cur = await db.execute(
        "SELECT * FROM notebooks WHERE share_slug = ? AND is_public = 1",
        (slug,),
    )
    nb = await cur.fetchone()
    if not nb:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Shared notebook not found or sharing is disabled.",
        )

    p_cur = await db.execute(
        "SELECT * FROM pages WHERE notebook_id = ? ORDER BY page_number ASC",
        (nb["id"],),
    )
    pages = [
        {
            "id": r["id"],
            "notebook_id": r["notebook_id"],
            "page_number": r["page_number"],
            "title": r["title"],
            "template": r["template"],
            "elements": json.loads(r["elements_json"] or "[]"),
            "background_color": r["background_color"],
            "created_at": r["created_at"],
            "updated_at": r["updated_at"],
        }
        for r in await p_cur.fetchall()
    ]
    return {
        "id": nb["id"],
        "title": nb["title"],
        "emoji": nb["emoji"],
        "cover_style": nb["cover_style"],
        "default_template": nb["default_template"],
        "share_slug": nb["share_slug"],
        "pages": pages,
        "updated_at": nb["updated_at"],
    }
