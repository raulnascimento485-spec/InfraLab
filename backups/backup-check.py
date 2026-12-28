#!/usr/bin/env python3

from http.server import BaseHTTPRequestHandler, HTTPServer
from pathlib import Path
from datetime import datetime, timedelta, timezone

STATUS_FILE = Path("/srv/infra-lab/backups/last-backup.status")


class BackupHandler(BaseHTTPRequestHandler):

    def do_GET(self):
        if self.path != "/health":
            self.send_error(404)
            return

        try:
            data = {}

            for line in STATUS_FILE.read_text().splitlines():
                key, value = line.split("=", 1)
                data[key] = value

            backup_time = datetime.fromisoformat(data["time"])
            age = datetime.now(timezone.utc) - backup_time

            valid = (
                data.get("status") == "success"
                and data.get("exit_code") == "0"
                and timedelta(0) <= age <= timedelta(hours=26)
            )

        except Exception:
            valid = False

        if valid:
            self.send_response(200)
            self.end_headers()
            self.wfile.write(b"BACKUP_OK")
        else:
            self.send_response(500)
            self.end_headers()
            self.wfile.write(b"BACKUP_FAILED")


HTTPServer(("172.18.0.1", 8081), BackupHandler).serve_forever()
