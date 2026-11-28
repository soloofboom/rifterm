"""Tests du client HTTP : header X-API-Key, erreurs FR, réponse brute."""

import httpx
import pytest

from rifterm.client import DEFAULT_BASE_URL, RifApiError, base_url, get


def test_default_base_url_est_lerif_app(monkeypatch):
    """Verrouille le domaine par défaut : lerif.ca répond 301 et cassait tout."""
    monkeypatch.delenv("RIFTERM_API_URL", raising=False)
    assert DEFAULT_BASE_URL == "https://lerif.app"
    assert base_url() == "https://lerif.app"


def test_301_est_suivi_vers_la_cible(monkeypatch):
    """Une redirection 301 doit être suivie (ceinture si le domaine rebouge)."""
    monkeypatch.setenv("RIFTERM_API_URL", "https://lerif.ca")
    seen: list[str] = []

    def handler(request: httpx.Request) -> httpx.Response:
        seen.append(str(request.url))
        if len(seen) == 1:
            return httpx.Response(301, headers={"Location": "https://lerif.app/api/v1/heat"})
        return httpx.Response(200, json={"success": True})

    resp = get("/heat", api_key="rif_abc123", transport=httpx.MockTransport(handler))
    assert resp.status_code == 200
    assert str(resp.url) == "https://lerif.app/api/v1/heat"
    assert seen == [
        "https://lerif.ca/api/v1/heat",
        "https://lerif.app/api/v1/heat",
    ]


def test_get_sends_api_key_and_ua(monkeypatch):
    monkeypatch.setenv("RIFTERM_API_URL", "https://test.local")

    def handler(request: httpx.Request) -> httpx.Response:
        assert request.headers["X-API-Key"] == "rif_abc123"
        assert request.headers["User-Agent"].startswith("rifterm/")
        return httpx.Response(200, json={"success": True})

    resp = get("/health", api_key="rif_abc123", transport=httpx.MockTransport(handler))
    assert resp.status_code == 200


def test_get_without_key_sends_no_header(monkeypatch):
    monkeypatch.setenv("RIFTERM_API_URL", "https://test.local")

    def handler(request: httpx.Request) -> httpx.Response:
        assert "X-API-Key" not in request.headers
        return httpx.Response(200, json={"success": True})

    resp = get("/health", transport=httpx.MockTransport(handler))
    assert resp.status_code == 200


def test_base_url_refuse_le_clair_hors_localhost(monkeypatch):
    monkeypatch.setenv("RIFTERM_API_URL", "http://evil.example")

    with pytest.raises(RifApiError, match="https"):
        get("/heat", transport=httpx.MockTransport(lambda r: httpx.Response(200)))


def test_base_url_accepte_http_sur_localhost(monkeypatch):
    monkeypatch.setenv("RIFTERM_API_URL", "http://localhost:8000")

    resp = get("/heat", transport=httpx.MockTransport(lambda r: httpx.Response(200)))
    assert resp.status_code == 200


def test_401_raises_invalide(monkeypatch):
    monkeypatch.setenv("RIFTERM_API_URL", "https://test.local")

    def handler(request: httpx.Request) -> httpx.Response:
        return httpx.Response(401, json={"success": False})

    with pytest.raises(RifApiError, match="invalide"):
        get("/health", api_key="rif_mauvaise", transport=httpx.MockTransport(handler))


def test_403_raises_pro_plus(monkeypatch):
    monkeypatch.setenv("RIFTERM_API_URL", "https://test.local")

    def handler(request: httpx.Request) -> httpx.Response:
        return httpx.Response(403, json={"success": False})

    with pytest.raises(RifApiError, match="PRO\\+"):
        get("/health", api_key="rif_gratuite", transport=httpx.MockTransport(handler))


def test_403_pointe_vers_lerif_app(monkeypatch):
    monkeypatch.setenv("RIFTERM_API_URL", "https://test.local")

    def handler(request: httpx.Request) -> httpx.Response:
        return httpx.Response(403, json={"success": False})

    with pytest.raises(RifApiError, match="lerif\\.app/rifterm"):
        get("/health", api_key="rif_gratuite", transport=httpx.MockTransport(handler))


def test_429_raises_quota(monkeypatch):
    monkeypatch.setenv("RIFTERM_API_URL", "https://test.local")

    def handler(request: httpx.Request) -> httpx.Response:
        return httpx.Response(429, json={"success": False})

    with pytest.raises(RifApiError, match="[Qq]uota"):
        get("/health", api_key="rif_ok", transport=httpx.MockTransport(handler))


def test_500_raises_souci(monkeypatch):
    monkeypatch.setenv("RIFTERM_API_URL", "https://test.local")

    def handler(request: httpx.Request) -> httpx.Response:
        return httpx.Response(503, json={})

    with pytest.raises(RifApiError, match="souci"):
        get("/health", transport=httpx.MockTransport(handler))
