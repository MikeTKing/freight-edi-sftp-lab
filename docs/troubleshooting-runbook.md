# EDI / SFTP Troubleshooting Runbook

Format: **Symptom -> Where to look -> Cause -> Fix -> Prevent.**
Each scenario is reproduced by a file in `sample_data/inbound/`.

| # | Symptom (what the business says) | Evidence (SQL / log) | Root cause | Fix |
|---|---|---|---|---|
| 1 | "Carrier X's status never updated" | `edi_files` row REJECTED: *Segment count mismatch: SE says 9, file has 5* (`214_BAD_truncated.edi`) | File truncated in transit (partial transfer / partner job killed) | Ask partner to resend; confirm file size and transfer log on their side |
| 2 | "We got a file but nothing loaded" | REJECTED: *File is empty (0 bytes)* (`214_BAD_empty.edi`) | Failed transmission wrote a 0-byte file | Resend; consider a minimum-size check on the SFTP pickup job |
| 3 | "New carrier's shipments are missing" | REJECTED: *Unknown carrier SCAC 'ZZZZ'* | Partner not set up in the carriers master table | Add the SCAC after confirming with the business, then reprocess the file |
| 4 | "Status shows an impossible date" | REJECTED: *Invalid date/time ... 20261301* | Partner system bug (month 13) | Send the error text to the partner; do not hand-edit the file |
| 5 | "Duplicate shipment updates" | REJECTED: *Duplicate interchange: ISA control ... already loaded* | Partner resent a file already processed | No action; the unique index on (sender, ISA control) protected the data |
| 6 | "Envelope errors from one partner" | REJECTED: *Control number mismatch ISA13 vs IEA02* | Partner's EDI translator misconfigured | Partner must fix mapping; keep the rejected file as evidence |
| 7 | "Pickup job failed overnight" | Ingest log: *SFTP auth failed* (exit 2) or *connection failed* (exit 3) | Expired password/key, locked account, firewall, VPN down | Test with `sftp -P 2222 partner@host`; check account, IP allowlist, port 22/2222 reachability |

## Triage order (works for most integration tickets)
1. **Transport**: did the file arrive? (ingest log "Fetched N file(s)", SFTP login errors)
2. **Envelope**: ISA/IEA control numbers, SE segment count (is the file complete?)
3. **Content**: required segments, dates, reference data (carrier exists?)
4. **Database**: did rows land? Run `sql/investigations.sql`.
5. **Report**: does the CSV in `reports/` match the database?
6. **Document**: add the cause + fix to the ticket; escalate to the partner/vendor with the exact error text.

## Vendor/partner escalation template
> Subject: Rejected 214 from <partner> (ISA control <n>) on <date>
> File `<name>` was rejected at validation: "<exact error>". Interchange sender `<id>`, control `<n>`. Please correct and resend. Original file attached; no data from it was loaded.
