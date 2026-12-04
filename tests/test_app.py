import pytest

from app import app


@pytest.fixture
def client():
    return app.test_client()


@pytest.mark.parametrize("path", ["/", "/health", "/ready", "/version", "/work"])
def test_endpoints_respond(client, path):
    assert client.get(path).status_code == 200


def test_error_endpoint_returns_500(client):
    assert client.get("/error").status_code == 500


def test_metrics_count_requests(client):
    client.get("/error")
    body = client.get("/metrics").get_data(as_text=True)
    assert 'http_requests_total{method="GET",path="/error",status="500"}' in body
    assert "http_request_duration_seconds_bucket" in body


def test_probes_are_not_counted(client):
    client.get("/health")
    assert 'path="/health"' not in client.get("/metrics").get_data(as_text=True)
