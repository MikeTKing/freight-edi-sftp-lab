"""Cross-platform demo runner: python run_demo.py"""
import shutil, sqlite3, subprocess, sys, time
from pathlib import Path

root = Path(__file__).parent.resolve()
for p in ("lab.db", "logs", "reports", "sftp_root"):
    t = root / p
    shutil.rmtree(t, ignore_errors=True) if t.is_dir() else t.unlink(missing_ok=True)
shutil.copytree(root / "sample_data/inbound", root / "sftp_root/inbound")

srv = subprocess.Popen([sys.executable, str(root / "tests/mini_sftp_server.py"), str(root / "sftp_root")], cwd=root)
try:
    time.sleep(2)
    print("== 1. Ingest over SFTP ==")
    subprocess.run([sys.executable, "-m", "edi_lab.ingest", "--db", "lab.db", "--source", "sftp",
                    "--host", "127.0.0.1", "--port", "2222"], cwd=root)
finally:
    srv.terminate()

print("\n== 2. SQL investigations ==")
db = sqlite3.connect(root / "lab.db")
for q in (root / "sql/investigations.sql").read_text().split(";"):
    q = "\n".join(l for l in q.splitlines() if not l.startswith("--")).strip()
    if not q:
        continue
    print("\n>", q.splitlines()[0][:90])
    for row in db.execute(q):
        print("  ", row)

print("\n== 3. Reporting exports ==")
subprocess.run([sys.executable, "-m", "edi_lab.report", "lab.db", "reports"], cwd=root)
