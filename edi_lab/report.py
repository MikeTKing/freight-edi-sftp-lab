"""Export reporting views to CSV - the data source you would point Tableau / Crystal Reports at."""
import csv, sqlite3, sys

QUERIES = {
    "shipment_status.csv": "SELECT * FROM v_shipment_status ORDER BY last_event_at",
    "edi_file_audit.csv": "SELECT filename, status, error_message, received_at FROM edi_files ORDER BY file_id",
    "carrier_volume.csv": """SELECT c.name AS carrier, COUNT(DISTINCT s.shipment_id) AS shipments, COUNT(e.event_id) AS events
                             FROM carriers c LEFT JOIN shipments s ON s.scac=c.scac
                             LEFT JOIN shipment_events e ON e.shipment_id=s.shipment_id GROUP BY c.name ORDER BY shipments DESC""",
}

def main(db_path="lab.db", outdir="reports"):
    import os; os.makedirs(outdir, exist_ok=True)
    db = sqlite3.connect(db_path)
    for fname, q in QUERIES.items():
        cur = db.execute(q)
        with open(f"{outdir}/{fname}", "w", newline="") as f:
            w = csv.writer(f); w.writerow([d[0] for d in cur.description]); w.writerows(cur.fetchall())
        print("wrote", f"{outdir}/{fname}")

if __name__ == "__main__":
    main(*sys.argv[1:3])
