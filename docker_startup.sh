#!/bin/bash
set -euxo pipefail

exec /dockerstartup/vnc_startup.sh > /dev/null 2>&1 &

uv run /app/server.py 