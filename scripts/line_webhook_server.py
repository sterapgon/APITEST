#!/usr/bin/env python3
"""
Minimal LINE Official Account webhook receiver.

Usage:
    python scripts/line_webhook_server.py --host 0.0.0.0 --port 8000

Required environment variables:
    LINE_OA_CHANNEL_SECRET          Channel secret from LINE Developers
    LINE_OA_CHANNEL_ACCESS_TOKEN    Channel access token (long-lived)

Optional environment variables:
    LINE_WEBHOOK_REPLY_PREFIX       Text prefix for auto-replies (default: "[Echo]")
    LINE_OA_BASE_URL                Override LINE Messaging API base URL
"""

import argparse
import base64
import hashlib
import hmac
import json
import logging
import os
import sys
from http.server import BaseHTTPRequestHandler, HTTPServer
from typing import Iterable, List, Sequence, Tuple

import requests


LOGGER = logging.getLogger("line_webhook")


def load_config():
    """Read configuration from environment."""
    channel_secret = os.environ.get("LINE_OA_CHANNEL_SECRET", "63d884c06245a58d01620609de4439d0")
    channel_token = os.environ.get("LINE_OA_CHANNEL_ACCESS_TOKEN", "vqjniERYDG6u6uBfRFGOMfwZVbl3n3ngaoxbAbAgvHhKsj94YpN0vXuHAJcl25vD7BGNpfxftsKcbPNF8WyyoOjmXxboyJdL+KB7bQomUDwM3ZwyW2JNMr9QDTVwwHEVxbP+t7BUmsiMaz4Ehye13wdB04t89/1O/w1cDnyilFU=")
    base_url = os.environ.get("LINE_OA_BASE_URL", "https://api.line.me")
    reply_prefix = os.environ.get("LINE_WEBHOOK_REPLY_PREFIX", "[Echo]")
    return {
        "channel_secret": channel_secret,
        "channel_token": channel_token,
        "base_url": base_url.rstrip("/"),
        "reply_prefix": reply_prefix,
    }


def verify_signature(channel_secret: str, body: bytes, signature: str) -> bool:
    """Validate X-Line-Signature header."""
    if not channel_secret:
        return False
    digest = hmac.new(
        channel_secret.encode("utf-8"),
        body,
        hashlib.sha256,
    ).digest()
    expected_signature = base64.b64encode(digest).decode("utf-8")
    return hmac.compare_digest(expected_signature, signature or "")


def chunk_text(text: str, size: int = 900) -> List[str]:
    """Split long text into LINE-safe message chunks."""
    if not text:
        return ["(empty response)"]
    return [text[i : i + size] for i in range(0, len(text), size)]


def send_reply(base_url: str, channel_token: str, reply_token: str, messages: Sequence[str]) -> requests.Response:
    """Send reply messages back to LINE."""
    payload = {
        "replyToken": reply_token,
        "messages": [{"type": "text", "text": message} for message in messages],
    }
    headers = {
        "Authorization": f"Bearer {channel_token}",
        "Content-Type": "application/json",
    }
    url = f"{base_url}/v2/bot/message/reply"
    return requests.post(url, headers=headers, json=payload, timeout=10)


class LineWebhookHandler(BaseHTTPRequestHandler):
    """HTTP handler for LINE webhook callbacks."""

    server_version = "LineWebhookServer/1.0"

    def log_message(self, format: str, *args) -> None:
        LOGGER.info("%s - %s", self.address_string(), format % args)

    def do_GET(self):
        """Health check endpoint."""
        self.send_response(200)
        self.send_header("Content-Type", "application/json")
        self.end_headers()
        self.wfile.write(b'{"status":"ok"}')

    def do_POST(self):
        LOGGER.info("POST %s from %s", self.path, self.address_string())
        LOGGER.debug("Headers: %s", self.headers)

        try:
            config = self.server.config  # type: ignore[attr-defined]
            channel_secret = config["channel_secret"]
            channel_token = config["channel_token"]

            raw_body = self._read_request_body()
            signature = self.headers.get("X-Line-Signature", "")

            if not channel_secret:
                LOGGER.error("LINE_OA_CHANNEL_SECRET is not set.")
                self._send_error(500, "Server misconfiguration")
                return

            if not verify_signature(channel_secret, raw_body, signature):
                LOGGER.warning("Invalid signature from %s", self.address_string())
                self._send_error(403, "Invalid signature")
                return

            body: dict
            if raw_body:
                try:
                    body = json.loads(raw_body.decode("utf-8"))
                except json.JSONDecodeError:
                    LOGGER.exception("Failed to decode request body; continuing with empty payload.")
                    body = {}
            else:
                body = {}

            events = body.get("events", [])
            LOGGER.debug("Received events: %s", json.dumps(events, ensure_ascii=False))

            replies: List[Tuple[str, List[str]]] = []

            for event in events:
                event_type = event.get("type")
                reply_token = event.get("replyToken")
                LOGGER.info("Event type=%s source=%s", event_type, event.get("source"))

                if (
                    event_type == "message"
                    and reply_token
                    and isinstance(event.get("message"), dict)
                    and event["message"].get("type") == "text"
                ):
                    text = event["message"].get("text", "")
                    reply_messages = chunk_text(f"{config['reply_prefix']} {text}".strip())
                    replies.append((reply_token, reply_messages))

            if replies and channel_token:
                for reply_token, messages in replies:
                    for batch in _batched(messages, 5):
                        try:
                            response = send_reply(config["base_url"], channel_token, reply_token, batch)
                            LOGGER.info("Reply status=%s body=%s", response.status_code, response.text)
                        except requests.RequestException:
                            LOGGER.exception("Failed to send reply for token %s", reply_token)
                            break
            elif replies:
                LOGGER.warning("LINE_OA_CHANNEL_ACCESS_TOKEN is not set; skip replies.")

            self.send_response(200)
            self.send_header("Content-Type", "application/json")
            self.end_headers()
            self.wfile.write(b'{"status":"received"}')
        except Exception:  # pylint: disable=broad-except
            LOGGER.exception("Unhandled error while processing POST %s", self.path)
            try:
                self._send_error(500, "Internal server error")
            except Exception:  # pylint: disable=broad-except
                LOGGER.exception("Failed to send error response.")

    def _send_error(self, status_code: int, message: str) -> None:
        self.send_response(status_code)
        self.send_header("Content-Type", "application/json")
        self.end_headers()
        payload = json.dumps({"status": status_code, "message": message}).encode("utf-8")
        self.wfile.write(payload)

    def _read_request_body(self) -> bytes:
        content_length = self.headers.get("Content-Length")
        if content_length is not None:
            try:
                length = int(content_length)
            except ValueError:
                LOGGER.warning("Invalid Content-Length '%s'; treating as 0.", content_length)
                length = 0
            return self.rfile.read(length)

        if self.headers.get("Transfer-Encoding", "").lower() == "chunked":
            LOGGER.debug("Reading chunked request body.")
            chunks: List[bytes] = []
            while True:
                line = self.rfile.readline()
                if not line:
                    break
                chunk_size = line.strip()
                if not chunk_size:
                    continue
                try:
                    size = int(chunk_size, 16)
                except ValueError:
                    LOGGER.warning("Invalid chunk size '%s'; stopping.", chunk_size)
                    break
                if size == 0:
                    # Consume trailing CRLF after last chunk
                    self.rfile.readline()
                    break
                chunks.append(self.rfile.read(size))
                # Consume trailing CRLF
                self.rfile.readline()
            return b"".join(chunks)

        # Fallback: read until EOF (may block if no content length)
        LOGGER.debug("No Content-Length or chunked encoding; reading until EOF.")
        return self.rfile.read()


def _batched(items: Sequence[str], size: int) -> Iterable[Sequence[str]]:
    for index in range(0, len(items), size):
        yield items[index : index + size]


def main():
    parser = argparse.ArgumentParser(description="LINE OA webhook receiver.")
    parser.add_argument("--host", default="127.0.0.1", help="Host to bind (default: 127.0.0.1)")
    parser.add_argument("--port", type=int, default=8000, help="Port to bind (default: 8000)")
    args = parser.parse_args()

    logging.basicConfig(
        level=logging.INFO,
        format="%(asctime)s %(name)s %(levelname)s: %(message)s",
    )

    config = load_config()
    missing = [key for key in ("channel_secret",) if not config[key]]
    if missing:
        LOGGER.error("Missing required configuration: %s", ", ".join(missing))
        return 1

    server = HTTPServer((args.host, args.port), LineWebhookHandler)
    server.config = config  # type: ignore[attr-defined]
    LOGGER.info("Listening on http://%s:%s", args.host, args.port)

    try:
        server.serve_forever()
    except KeyboardInterrupt:
        LOGGER.info("Shutting down server.")
    finally:
        server.server_close()
    return 0


if __name__ == "__main__":
    sys.exit(main())
