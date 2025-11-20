from fastapi import FastAPI, HTTPException
from pydantic import BaseModel, Field
import os
import requests

app = FastAPI(title="SysHealth Gateway")

FORWARD_URL = os.environ.get("FASTAPI_FORWARD_URL", "http://127.0.0.1:8001/api/logs/")
# Shared secret to authenticate gateway -> backend
GATEWAY_SECRET = os.environ.get("GATEWAY_SECRET", "dev-secret-change-me")

class SystemMetrics(BaseModel):
    timestamp: str
    cpu_percent: float = Field(..., ge=0, le=100)
    ram_percent: float = Field(..., ge=0, le=100)
    disk_percent: float = Field(..., ge=0, le=100)
    uptime_seconds: int = Field(..., ge=0)
    process_count: int = Field(..., ge=0)
    hostname: str | None = None


@app.get("/health")
def health():
    return {"status": "ok"}


@app.post("/ingest")
def ingest(metrics: SystemMetrics):
    data = metrics.dict()
    headers = {"Content-Type": "application/json", "X-GATEWAY-SECRET": GATEWAY_SECRET}
    try:
        resp = requests.post(FORWARD_URL, json=data, timeout=5, headers=headers)
    except requests.RequestException as e:
        raise HTTPException(status_code=502, detail=f"Failed forwarding to backend: {e}")

    if not resp.ok:
        raise HTTPException(status_code=502, detail=f"Backend returned {resp.status_code}: {resp.text}")

    return {"status": "forwarded", "backend_status": resp.status_code}
