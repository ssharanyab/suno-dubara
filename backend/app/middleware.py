import math
import time
from collections import OrderedDict
from datetime import date, datetime, timezone
from typing import Any

from starlette.responses import JSONResponse

from app.config import settings


class RequestQuota:
    def __init__(self, requests_per_minute: int, daily_cap: int) -> None:
        self.requests_per_minute = requests_per_minute
        self.daily_cap = daily_cap
        self._clients: OrderedDict[str, tuple[float, float]] = OrderedDict()
        self._day: date | None = None
        self._daily_requests = 0

    def check(
        self,
        client_ip: str,
        *,
        now: float | None = None,
        today: date | None = None,
    ) -> tuple[str | None, int]:
        current_time = time.monotonic() if now is None else now
        current_day = datetime.now(timezone.utc).date() if today is None else today
        if self._day != current_day:
            self._day = current_day
            self._daily_requests = 0
        if self._daily_requests >= self.daily_cap:
            tomorrow = datetime.combine(current_day, datetime.min.time(), timezone.utc)
            return "daily", max(1, math.ceil((tomorrow.timestamp() + 86400) - time.time()))

        tokens, updated = self._clients.get(
            client_ip, (float(self.requests_per_minute), current_time)
        )
        tokens = min(
            float(self.requests_per_minute),
            tokens + max(0.0, current_time - updated) * self.requests_per_minute / 60,
        )
        if tokens < 1:
            retry_after = max(
                1, math.ceil((1 - tokens) * 60 / self.requests_per_minute)
            )
            self._clients[client_ip] = (tokens, current_time)
            self._clients.move_to_end(client_ip)
            return "ip", retry_after

        if client_ip not in self._clients and len(self._clients) >= 10_000:
            self._clients.popitem(last=False)
        self._clients[client_ip] = (tokens - 1, current_time)
        self._clients.move_to_end(client_ip)
        self._daily_requests += 1
        return None, 0


class _BodyTooLarge(Exception):
    pass


class ApiProtectionMiddleware:
    def __init__(self, app: Any) -> None:
        self.app = app
        self.quota = RequestQuota(
            settings.requests_per_minute, settings.daily_request_cap
        )

    async def __call__(self, scope: dict, receive: Any, send: Any) -> None:
        if (
            scope["type"] != "http"
            or not scope["path"].startswith("/api/")
            or scope["method"] == "OPTIONS"
        ):
            await self.app(scope, receive, send)
            return

        is_upload = scope["path"] == "/api/transcribe"
        body_limit = (
            settings.max_audio_bytes + 64 * 1024
            if is_upload
            else settings.max_text_request_bytes
        )
        content_lengths = [
            value for name, value in scope["headers"] if name.lower() == b"content-length"
        ]
        if len(content_lengths) > 1:
            await JSONResponse(
                {"detail": "Invalid Content-Length header."}, status_code=400
            )(scope, receive, send)
            return
        if content_lengths:
            try:
                content_length = int(content_lengths[0])
            except ValueError:
                content_length = -1
            if content_length < 0:
                await JSONResponse(
                    {"detail": "Invalid Content-Length header."}, status_code=400
                )(scope, receive, send)
                return
            if content_length > body_limit:
                await JSONResponse(
                    {"detail": "Request body is too large."}, status_code=413
                )(scope, receive, send)
                return

        client = scope.get("client")
        client_ip = str(client[0]) if client else "unknown"
        limited, retry_after = self.quota.check(client_ip)
        if limited == "ip":
            await JSONResponse(
                {"detail": "Too many requests from this address."},
                status_code=429,
                headers={"Retry-After": str(retry_after)},
            )(scope, receive, send)
            return
        if limited == "daily":
            await JSONResponse(
                {"detail": "The daily request limit has been reached."},
                status_code=429,
                headers={"Retry-After": str(retry_after)},
            )(scope, receive, send)
            return

        received = 0

        async def limited_receive() -> dict:
            nonlocal received
            message = await receive()
            if message["type"] == "http.request":
                received += len(message.get("body", b""))
                if received > body_limit:
                    raise _BodyTooLarge
            return message

        try:
            await self.app(scope, limited_receive, send)
        except _BodyTooLarge:
            await JSONResponse(
                {"detail": "Request body is too large."}, status_code=413
            )(scope, receive, send)
