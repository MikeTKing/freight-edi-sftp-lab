# Freight EDI + SFTP Integration Lab

A small, runnable lab that mimics the support work around a transportation/logistics integration:
a carrier drops **X12 214 shipment-status EDI files** on an **SFTP** server, an ingest job validates them,
loads them into a **SQL** database, and reporting views are exported to CSV (the feed you would point
Tableau or Crystal Reports at). Broken files are included on purpose so you can practice troubleshooting.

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
./run_demo.sh                         # SFTP -> validate -> SQL -> investigations -> CSV reports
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
