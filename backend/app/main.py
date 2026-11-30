import mimetypes
import os
from pathlib import Path

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from fastapi.staticfiles import StaticFiles

from app.middleware import ApiProtectionMiddleware
from app.routes.api import router

production = os.getenv("APP_ENV", "development").lower() == "production"
app = FastAPI(
    title="SunoDobara API",
    version="1.0.0",
    docs_url=None if production else "/docs",
    redoc_url=None if production else "/redoc",
    openapi_url=None if production else "/openapi.json",
)
app.add_middleware(ApiProtectionMiddleware)
app.add_middleware(
    CORSMiddleware,
    allow_origins=[os.getenv("WEB_ORIGIN", "http://localhost:8080")],
    allow_methods=["GET", "POST"],
    allow_headers=["Content-Type"],
)
app.include_router(router)


@app.get("/health")
async def health():
    return {"status": "ok"}


web_root = Path(os.getenv("WEB_ROOT", Path(__file__).resolve().parents[1] / "web"))
if web_root.is_dir():
    mimetypes.add_type("application/wasm", ".wasm")
    mimetypes.add_type("text/javascript", ".js")
    app.mount("/", StaticFiles(directory=web_root, html=True), name="web")
