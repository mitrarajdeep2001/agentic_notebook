import io
import json
import zipfile
from PIL import Image, ImageDraw
from reportlab.lib.colors import HexColor
from reportlab.lib.pagesizes import landscape, letter
from reportlab.pdfgen import canvas as pdf_canvas


def _safe_hex(value: str, fallback: str = "#111827") -> str:
    if isinstance(value, str) and value.startswith("#") and len(value) in (4, 7):
        return value
    return fallback


def render_page_png(notebook_title: str, page: dict, width: int = 1200, height: int = 850) -> bytes:
    bg = _safe_hex(page.get("background_color", "#FFFFFF"), "#FFFFFF")
    img = Image.new("RGB", (width, height), bg)
    draw = ImageDraw.Draw(img)

    template = page.get("template", "dotted")
    if template == "dotted":
        for x in range(30, width, 28):
            for y in range(30, height, 28):
                draw.ellipse((x - 1, y - 1, x + 1, y + 1), fill="#CBD5E1")
    elif template in ("lined", "cornell_notes", "study_notes"):
        for y in range(80, height, 34):
            draw.line((36, y, width - 36, y), fill="#E2E8F0", width=1)
        if template == "cornell_notes":
            draw.line((280, 40, 280, height - 120), fill="#FCA5A5", width=2)
            draw.line((36, height - 120, width - 36, height - 120), fill="#93C5FD", width=2)
    elif template == "grid":
        for x in range(30, width, 32):
            draw.line((x, 30, x, height - 30), fill="#E2E8F0", width=1)
        for y in range(30, height, 32):
            draw.line((30, y, width - 30, y), fill="#E2E8F0", width=1)

    # Header bar
    draw.text((36, 18), f"{notebook_title} · Page {page.get('page_number', 1)}: {page.get('title', '')}", fill="#64748B")

    scale_x = width / 860.0
    scale_y = height / 620.0

    for el in page.get("elements", []):
        etype = el.get("type", "text")
        x = int(float(el.get("x", 40)) * scale_x)
        y = int(float(el.get("y", 40)) * scale_y) + 28
        w = int(float(el.get("width", 200)) * scale_x)
        h = int(float(el.get("height", 80)) * scale_y)
        color = _safe_hex(el.get("color", "#111827"))
        fill = _safe_hex(el.get("fill_color", "#FEF08A"), "#FEF08A")
        text = str(el.get("text", ""))

        if etype in ("shape", "sticky", "equation", "link", "code", "table"):
            box_fill = "#0F172A" if etype == "code" else fill
            draw.rounded_rectangle([x, y, x + w, y + h], radius=12, fill=box_fill, outline=color, width=2)
            text_color = "#F8FAFC" if etype == "code" else color
            if etype == "table" and el.get("rows"):
                rows = el.get("rows", [])
                row_h = max(24, h // max(1, len(rows)))
                for r_idx, row in enumerate(rows[:6]):
                    line_txt = "  |  ".join(str(c) for c in row)
                    draw.text((x + 12, y + 10 + r_idx * row_h), line_txt[:75], fill=text_color)
            else:
                for idx, line in enumerate(text.splitlines()[:6]):
                    draw.text((x + 12, y + 12 + idx * 18), line[:68], fill=text_color)
        elif etype == "arrow":
            pts = el.get("points") or [{"x": el.get("x", 40), "y": el.get("y", 40)}, {"x": el.get("x", 40) + 50, "y": el.get("y", 40)}]
            if len(pts) >= 2:
                p1 = (int(pts[0]["x"] * scale_x), int(pts[0]["y"] * scale_y) + 28)
                p2 = (int(pts[-1]["x"] * scale_x), int(pts[-1]["y"] * scale_y) + 28)
                draw.line([p1, p2], fill=color, width=3)
        elif etype in ("stroke", "highlighter"):
            pts = el.get("points", [])
            if len(pts) >= 2:
                mapped = [(int(p["x"] * scale_x), int(p["y"] * scale_y) + 28) for p in pts]
                draw.line(mapped, fill=color, width=4 if etype == "stroke" else 12)
        else:
            if el.get("highlighted"):
                hl = _safe_hex(el.get("highlight_color", "#FEF08A"), "#FEF08A")
                draw.rectangle([x - 4, y - 2, x + min(w, 360), y + 26], fill=hl)
            for idx, line in enumerate(text.splitlines()[:8]):
                draw.text((x, y + idx * 20), line[:80], fill=color)

    buf = io.BytesIO()
    img.save(buf, format="PNG")
    return buf.getvalue()


def render_notebook_pdf(notebook_title: str, pages: list[dict]) -> bytes:
    buf = io.BytesIO()
    page_w, page_h = landscape(letter)
    c = pdf_canvas.Canvas(buf, pagesize=(page_w, page_h))

    scale_x = page_w / 860.0
    scale_y = (page_h - 60) / 620.0

    for page in pages:
        template = page.get("template", "dotted")
        c.setFillColor(HexColor("#FFFFFF"))
        c.rect(0, 0, page_w, page_h, fill=1, stroke=0)

        if template == "dotted":
            c.setFillColor(HexColor("#CBD5E1"))
            for x in range(28, int(page_w) - 20, 22):
                for y in range(28, int(page_h) - 44, 22):
                    c.circle(x, y, 0.8, fill=1, stroke=0)
        elif template in ("lined", "cornell_notes", "study_notes"):
            c.setStrokeColor(HexColor("#E2E8F0"))
            for y in range(40, int(page_h) - 44, 24):
                c.line(24, y, page_w - 24, y)

        c.setFillColor(HexColor("#64748B"))
        c.setFont("Helvetica-Bold", 11)
        c.drawString(28, page_h - 28, f"{notebook_title}  ·  Page {page.get('page_number', 1)}: {page.get('title', '')}")

        for el in page.get("elements", []):
            etype = el.get("type", "text")
            x = float(el.get("x", 40)) * scale_x
            w = float(el.get("width", 200)) * scale_x
            h = float(el.get("height", 80)) * scale_y
            y_top = page_h - 42 - (float(el.get("y", 40)) * scale_y)
            y_bottom = y_top - h
            color = _safe_hex(el.get("color", "#111827"))
            fill = _safe_hex(el.get("fill_color", "#FEF08A"), "#FEF08A")
            text = str(el.get("text", ""))

            if etype in ("shape", "sticky", "equation", "link", "code", "table"):
                c.setFillColor(HexColor("#0F172A" if etype == "code" else fill))
                c.setStrokeColor(HexColor(color))
                c.roundRect(x, y_bottom, w, h, 8, fill=1, stroke=1)
                c.setFillColor(HexColor("#F8FAFC" if etype == "code" else color))
                c.setFont("Courier" if etype == "code" else "Helvetica", 9.5)
                lines = (
                    [" | ".join(str(cell) for cell in r) for r in el.get("rows", [])]
                    if etype == "table" and el.get("rows")
                    else text.splitlines()
                )
                for idx, line in enumerate(lines[:6]):
                    c.drawString(x + 10, y_top - 18 - (idx * 13), line[:68])
            elif etype == "arrow":
                pts = el.get("points") or []
                if len(pts) >= 2:
                    c.setStrokeColor(HexColor(color))
                    c.setLineWidth(2)
                    c.line(
                        pts[0]["x"] * scale_x,
                        page_h - 42 - pts[0]["y"] * scale_y,
                        pts[-1]["x"] * scale_x,
                        page_h - 42 - pts[-1]["y"] * scale_y,
                    )
            else:
                if el.get("highlighted"):
                    c.setFillColor(HexColor(_safe_hex(el.get("highlight_color", "#FEF08A"), "#FEF08A")))
                    c.rect(x - 2, y_top - 18, min(w, 260), 18, fill=1, stroke=0)
                c.setFillColor(HexColor(color))
                c.setFont("Helvetica-Bold" if el.get("highlighted") else "Helvetica", 11 if el.get("highlighted") else 10)
                for idx, line in enumerate(text.splitlines()[:8]):
                    c.drawString(x, y_top - 14 - (idx * 14), line[:85])

        c.showPage()

    c.save()
    return buf.getvalue()


def render_notebook_zip(notebook: dict, pages: list[dict]) -> bytes:
    buf = io.BytesIO()
    title = notebook.get("title", "Notebook")

    md_lines = [f"# {notebook.get('emoji', '📓')} {title}\n"]
    for p in pages:
        md_lines.append(f"\n## Page {p.get('page_number', 1)}: {p.get('title', '')} ({p.get('template', 'dotted')})\n")
        for el in p.get("elements", []):
            txt = str(el.get("text", "")).strip()
            if txt:
                md_lines.append(f"- [{el.get('type', 'note')}] {txt}\n")

    with zipfile.ZipFile(buf, mode="w", compression=zipfile.ZIP_DEFLATED) as zf:
        zf.writestr("notebook.json", json.dumps({"notebook": notebook, "pages": pages}, indent=2))
        zf.writestr("notes.md", "".join(md_lines))
        zf.writestr("notebook.pdf", render_notebook_pdf(title, pages))
        for p in pages:
            png_bytes = render_page_png(title, p)
            zf.writestr(f"pages/page_{p.get('page_number', 1)}.png", png_bytes)

    return buf.getvalue()
