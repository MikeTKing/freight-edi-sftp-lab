#!/usr/bin/env bash
# One-command demo: start a throwaway SFTP server, pull EDI over SFTP, load to SQL, run investigations, export reports.
set -euo pipefail
cd "$(dirname "$0")"
rm -rf lab.db logs reports
mkdir -p sftp_root && rm -rf sftp_root/inbound && cp -r sample_data/inbound sftp_root/inbound
python3 tests/mini_sftp_server.py "$PWD/sftp_root" & SRV=$!
trap 'kill $SRV 2>/dev/null' EXIT; sleep 2
echo "== 1. Ingest over SFTP =="
python3 -m edi_lab.ingest --db lab.db --source sftp --host 127.0.0.1 --port 2222 || true
echo; echo "== 2. SQL investigations =="
python3 - <<'PY'
import sqlite3
db = sqlite3.connect("lab.db")
for q in open("sql/investigations.sql").read().split(";"):
    q = "\n".join(l for l in q.splitlines() if not l.startswith("--")).strip()
    if not q: continue
    print("\n>", q.splitlines()[0][:90])
    for row in db.execute(q): print("  ", row)
PY
echo; echo "== 3. Reporting exports =="
python3 -m edi_lab.report lab.db reports
