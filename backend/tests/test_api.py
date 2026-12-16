import io
import zipfile
import pytest
from fastapi.testclient import TestClient

from app.config import settings
from app.main import app


@pytest.fixture()
def client(tmp_path):
    settings.db_path = str(tmp_path / "test_notebook.db")
    with TestClient(app) as c:
        yield c


def test_health_and_templates(client: TestClient):
    res = client.get("/health")
    assert res.status_code == 200
    assert res.json()["status"] == "ok"

    tpl_res = client.get("/api/templates")
    assert tpl_res.status_code == 200
    templates = tpl_res.json()["templates"]
    assert len(templates) == 15
    assert any(t["id"] == "cornell_notes" for t in templates)


def test_auth_register_login_and_quotas(client: TestClient):
    # Weak password rejected
    bad = client.post(
        "/api/auth/register",
        json={"full_name": "Ada", "email": "ada@example.com", "password": "weak"},
    )
    assert bad.status_code in (400, 422)

    # Valid registration
    reg = client.post(
        "/api/auth/register",
        json={"full_name": "Ada Lovelace", "email": "ada@example.com", "password": "Password123"},
    )
    assert reg.status_code == 201
    token = reg.json()["access_token"]
    headers = {"Authorization": f"Bearer {token}"}

    # Free plan allows 2 notebooks
    nb1 = client.post("/api/notebooks", json={"title": "Notebook 1", "default_template": "dotted"}, headers=headers)
    nb2 = client.post("/api/notebooks", json={"title": "Notebook 2", "default_template": "lined"}, headers=headers)
    nb3 = client.post("/api/notebooks", json={"title": "Notebook 3", "default_template": "grid"}, headers=headers)
    assert nb1.status_code == 201
    assert nb2.status_code == 201
    assert nb3.status_code == 402

    # Enable CloudHike BYO Backend removes limits
    upd = client.patch(
        "/api/settings",
        json={"byo_backend_enabled": True, "byo_server_url": "https://my-cloudhike.example.com"},
        headers=headers,
    )
    assert upd.status_code == 200
    assert upd.json()["byo_backend_enabled"] is True

    nb3_ok = client.post("/api/notebooks", json={"title": "Notebook 3", "default_template": "grid"}, headers=headers)
    assert nb3_ok.status_code == 201


def test_demo_workspace_agent_exports_share_and_schedules(client: TestClient):
    demo = client.post("/api/auth/demo")
    assert demo.status_code == 200
    token = demo.json()["access_token"]
    headers = {"Authorization": f"Bearer {token}"}

    # List notebooks
    nbs = client.get("/api/notebooks", headers=headers).json()
    assert len(nbs) >= 2
    bio = next(n for n in nbs if "Biology" in n["title"])

    # Public share endpoint works without auth
    share_res = client.get(f"/api/share/{bio['share_slug']}")
    assert share_res.status_code == 200
    assert len(share_res.json()["pages"]) >= 2

    # Get full notebook and run AI agent chat + browser + voice
    full_nb = client.get(f"/api/notebooks/{bio['id']}", headers=headers).json()
    page_id = full_nb["pages"][0]["id"]

    chat_res = client.post(
        f"/api/notebooks/{bio['id']}/agent/run",
        json={"page_id": page_id, "prompt": "Explain the water cycle as a sketchnote", "mode": "chat"},
        headers=headers,
    )
    assert chat_res.status_code == 200
    assert len(chat_res.json()["generated_elements"]) >= 4

    browser_res = client.post(
        f"/api/notebooks/{bio['id']}/agent/run",
        json={"page_id": page_id, "prompt": "best study techniques", "mode": "browser"},
        headers=headers,
    )
    assert browser_res.status_code == 200
    assert len(browser_res.json()["sources"]) >= 2

    voice_res = client.post(
        f"/api/notebooks/{bio['id']}/agent/voice",
        json={"page_id": page_id, "transcript": "remind me to email the lab results", "style": "handwritten"},
        headers=headers,
    )
    assert voice_res.status_code == 200
    assert len(voice_res.json()["generated_elements"]) == 1

    # Exports: PDF, PNG, ZIP
    pdf_res = client.get(f"/api/notebooks/{bio['id']}/export/pdf", headers=headers)
    assert pdf_res.status_code == 200
    assert pdf_res.content.startswith(b"%PDF")

    png_res = client.get(f"/api/notebooks/{bio['id']}/export/png?page_id={page_id}", headers=headers)
    assert png_res.status_code == 200
    assert png_res.content.startswith(b"\x89PNG")

    zip_res = client.get(f"/api/notebooks/{bio['id']}/export/zip", headers=headers)
    assert zip_res.status_code == 200
    with zipfile.ZipFile(io.BytesIO(zip_res.content)) as zf:
        names = zf.namelist()
        assert "notebook.json" in names
        assert "notes.md" in names
        assert "notebook.pdf" in names

    # Schedules: list and run immediately
    scheds = client.get("/api/schedules", headers=headers).json()
    assert len(scheds) >= 3
    run_res = client.post(f"/api/schedules/{scheds[0]['id']}/run", headers=headers)
    assert run_res.status_code == 200
    assert run_res.json()["status"] == "success"
    assert run_res.json()["elements_added"] >= 1
