"""Small web service used to demonstrate CI/CD, Kubernetes and monitoring."""
import hashlib
import os
import socket
import time

from flask import Flask, Response, g, jsonify, request
from prometheus_client import CONTENT_TYPE_LATEST, Counter, Histogram, generate_latest

app = Flask(__name__)
VERSION = os.getenv("APP_VERSION", "dev")

REQUESTS = Counter("http_requests_total", "Total HTTP requests", ["method", "path", "status"])
LATENCY = Histogram("http_request_duration_seconds", "Request latency in seconds", ["path"])

# Probes and scrapes are left out so they do not dilute the error rate.
UNTRACKED = {"/metrics", "/health", "/ready"}


@app.before_request
def start_timer():
    g.start = time.perf_counter()


@app.after_request
def record_metrics(response):
    # Use the route pattern, not the raw URL, to keep the number of series small.
    path = request.url_rule.rule if request.url_rule else "unmatched"
    if path not in UNTRACKED:
        REQUESTS.labels(request.method, path, response.status_code).inc()
        LATENCY.labels(path).observe(time.perf_counter() - g.start)
    return response


@app.get("/")
def index():
    return jsonify(message="DevOps mini project", version=VERSION, pod=socket.gethostname())


@app.get("/health")
def health():
    return jsonify(status="ok")


@app.get("/ready")
def ready():
    return jsonify(status="ready")


@app.get("/version")
def version():
    return jsonify(version=VERSION)


@app.get("/work")
def work():
    """Burns a little CPU so that autoscaling can be demonstrated."""
    digest = b"seed"
    for _ in range(100_000):
        digest = hashlib.sha256(digest).digest()
    return jsonify(result=digest.hex()[:16])


@app.get("/error")
def error():
    """Always fails, to demonstrate the error-rate alert."""
    return jsonify(error="simulated failure"), 500


@app.get("/metrics")
def metrics():
    return Response(generate_latest(), content_type=CONTENT_TYPE_LATEST)
