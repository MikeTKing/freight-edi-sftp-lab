"""Pick up EDI files from an SFTP (or local) inbound folder, validate, load to SQL, archive/quarantine.

Usage:
  python -m edi_lab.ingest --db lab.db --source local --inbound sample_data/inbound
  python -m edi_lab.ingest --db lab.db --source sftp --host localhost --port 2222 \
         --user partner --password secret --remote-dir /inbound
"""
import argparse, logging, os, sqlite3, sys
from pathlib import Path
from .x12 import EdiError, parse_214

log = logging.getLogger("edi_lab")


def fetch_files(args, workdir: Path):
    """Return [(filename, text)] from the chosen transport. Failures here are TRANSPORT problems, not EDI problems."""
    if args.source == "local":
        return [(p.name, p.read_text(errors="replace")) for p in sorted(Path(args.inbound).glob("*.edi"))]
    import paramiko
    try:
        transport = paramiko.Transport((args.host, args.port))
        transport.connect(username=args.user, password=args.password)
    except paramiko.AuthenticationException:
        log.error("SFTP auth failed for user %s (check password/key, account lock, partner IP allowlist)", args.user)
        sys.exit(2)
    except OSError as e:
        log.error("SFTP connection to %s:%s failed: %s (check firewall/VPN/port)", args.host, args.port, e)
        sys.exit(3)
    sftp = paramiko.SFTPClient.from_transport(transport)
    out = []
    for name in sorted(sftp.listdir(args.remote_dir)):
        if name.endswith(".edi"):
            with sftp.open(f"{args.remote_dir}/{name}") as fh:
                out.append((name, fh.read().decode(errors="replace")))
    sftp.close(); transport.close()
    return out


def load_file(db, filename, text):
    """Validate + load one file in a single transaction. Returns (status, message)."""
    try:
        ship = parse_214(text)
        if db.execute("SELECT 1 FROM edi_files WHERE sender_id=? AND isa_control=? AND status='LOADED'",
                      (ship.sender_id, ship.isa_control)).fetchone():
            raise EdiError(f"Duplicate interchange: ISA control {ship.isa_control} from {ship.sender_id} already loaded")
        if not db.execute("SELECT 1 FROM carriers WHERE scac=?", (ship.scac,)).fetchone():
            raise EdiError(f"Unknown carrier SCAC '{ship.scac}' - add it to carriers or ask partner to correct")
    except EdiError as e:
        db.execute("INSERT INTO edi_files(filename,status,error_message) VALUES (?,?,?)", (filename, "REJECTED", str(e)))
        db.commit()
        return "REJECTED", str(e)

    cur = db.execute("INSERT INTO edi_files(filename,isa_control,sender_id,status) VALUES (?,?,?,'LOADED')",
                     (filename, ship.isa_control, ship.sender_id))
    fid = cur.lastrowid
    db.execute("INSERT OR IGNORE INTO shipments(shipment_id,pro_number,scac) VALUES (?,?,?)",
               (ship.shipment_id, ship.pro_number, ship.scac))
    for ev in ship.events:
        db.execute("INSERT INTO shipment_events(shipment_id,file_id,status_code,event_at,city,state) VALUES (?,?,?,?,?,?)",
                   (ship.shipment_id, fid, ev.status_code, ev.event_at, ev.city, ev.state))
    last = max(ship.events, key=lambda e: e.event_at)
    db.execute("UPDATE shipments SET last_status=?, last_event_at=? WHERE shipment_id=?",
               (last.status_code, last.event_at, ship.shipment_id))
    db.commit()
    return "LOADED", f"{len(ship.events)} event(s) for shipment {ship.shipment_id}"


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument("--db", default="lab.db")
    ap.add_argument("--source", choices=["local", "sftp"], default="local")
    ap.add_argument("--inbound", default="sample_data/inbound")
    ap.add_argument("--host", default="localhost"); ap.add_argument("--port", type=int, default=2222)
    ap.add_argument("--user", default="partner"); ap.add_argument("--password", default="secret")
    ap.add_argument("--remote-dir", default="/inbound")
    ap.add_argument("--log", default="logs/ingest.log")
    args = ap.parse_args(argv)

    os.makedirs(os.path.dirname(args.log), exist_ok=True)
    logging.basicConfig(level=logging.INFO, format="%(asctime)s %(levelname)s %(message)s",
                        handlers=[logging.FileHandler(args.log), logging.StreamHandler()])
    db = sqlite3.connect(args.db)
    db.executescript(Path(__file__).parent.parent.joinpath("sql/schema.sql").read_text())
    if not db.execute("SELECT 1 FROM carriers LIMIT 1").fetchone():
        db.executescript(Path(__file__).parent.parent.joinpath("sql/seed_carriers.sql").read_text())

    files = fetch_files(args, Path("."))
    log.info("Fetched %d file(s) from %s", len(files), args.source)
    counts = {"LOADED": 0, "REJECTED": 0}
    for name, text in files:
        status, msg = load_file(db, name, text)
        counts[status] += 1
        (log.info if status == "LOADED" else log.warning)("%s %s: %s", status, name, msg)
    log.info("Done. loaded=%d rejected=%d", counts["LOADED"], counts["REJECTED"])
    return counts


if __name__ == "__main__":
    main()
