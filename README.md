# Freight EDI + SFTP Integration Lab

A small, runnable lab that mimics the support work around a transportation/logistics integration:
a carrier drops **X12 214 shipment-status EDI files** on an **SFTP** server, an ingest job validates them,
loads them into a **SQL** database, and reporting views are exported to CSV (the feed you would point
Tableau or Crystal Reports at). Broken files are included on purpose so you can practice troubleshooting.

## Demo run

![Demo run of run_demo.py: SFTP ingest, SQL investigations, CSV exports](screenshot/%demo-run.png)

One run of `python run_demo.py`, in three stages:

1. **Ingest over SFTP:** the script logs in as the carrier and pulls 10 EDI files. Each is validated before loading: **4 loaded, 6 rejected**, and every rejection has a plain-English reason (truncated file, empty file, bad date, unknown carrier code, mismatched envelope control numbers, and a duplicate resend that was blocked so the original data stayed intact). The `Socket exception (10053)` line is harmless test-server noise on disconnect.
2. **SQL investigations:** the queries a support engineer runs when a user says "my shipment isn't updating": files by status, every rejection with its cause, silent carriers, shipments not yet delivered (SHP1004 and SHP1002 are still in transit), duplicate events, and orphan records. Empty results on the last checks mean the data is clean.
3. **Reporting exports:** CSV files (shipment status, file audit, carrier volume) that a BI tool such as Tableau or Crystal Reports could read.

## What it demonstrates
| Skill | Where |
|---|---|
| SFTP integration + connection/auth failure handling | `edi_lab/ingest.py`, `tests/mini_sftp_server.py`, `docker-compose.yml` |
| EDI (X12 214) parsing and validation (ISA/IEA, SE counts, required segments) | `edi_lab/x12.py` |
| SQL schema, constraints, unique index for idempotency, views | `sql/schema.sql` |
| SQL investigation queries (rejects, silent partners, duplicates, orphans) | `sql/investigations.sql` |
| Reporting data source (CSV exports for BI tools) | `edi_lab/report.py` |
| Documented troubleshooting procedures | `docs/troubleshooting-runbook.md` |

## Run it
```bash
pip install -r requirements.txt
python3 sample_data/make_samples.py   # regenerate sample EDI (already included)
python run_demo.py                    # Windows/macOS/Linux: SFTP -> validate -> SQL -> investigations -> CSV reports
./run_demo.sh                         # same thing for Linux/macOS/WSL
```
Expected result: **4 files loaded, 6 rejected**, each rejection with a plain-English reason.
No Docker needed. For a real OpenSSH server: `docker compose up -d`, then run the ingest with `--source sftp`.

## Honest scope
- Uses SQLite so it runs anywhere; the SQL is portable to SQL Server/PostgreSQL.
- Only X12 **214** is implemented. **AS2** (signed/encrypted HTTP transfer with MDN receipts) is not implemented here; see "Next steps".
- Tableau/Crystal Reports are not used; the lab produces the CSV/SQL data source they would consume.
- All data is fictional.

## Next steps
- Add an FTP/FTPS transport and a retry/backoff on transport failure.
- Add an AS2 receiver (e.g., an open-source AS2 server in Docker) and document MDN troubleshooting.
- Point Tableau Public or Power BI at `reports/*.csv` and screenshot a carrier-volume dashboard.
- Port the schema to SQL Server Express and re-run the investigation queries.
