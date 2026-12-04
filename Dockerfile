FROM python:3.12-slim
WORKDIR /app
ENV PYTHONDONTWRITEBYTECODE=1 PYTHONUNBUFFERED=1

COPY app/requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt
COPY app/app.py .

ARG APP_VERSION=dev
ENV APP_VERSION=$APP_VERSION

# Run as a non-root user (numeric, so Kubernetes can verify it).
USER 10001
EXPOSE 8000
# One worker keeps the in-memory metrics consistent; threads handle concurrency.
CMD ["gunicorn", "--bind", "0.0.0.0:8000", "--workers", "1", "--threads", "8", "--worker-tmp-dir", "/dev/shm", "app:app"]
