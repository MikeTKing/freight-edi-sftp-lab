# SQL Server Edition

The same freight-EDI data model on **Microsoft SQL Server (Express)**, plus the T-SQL an application-support engineer actually uses:
investigation queries, stored procedures, index tuning, and blocking diagnosis.

## Setup (Windows)
1. Install **SQL Server Express** (free) and **SQL Server Management Studio (SSMS)** from Microsoft. Choose "Basic" install; note the instance name (usually `localhost\SQLEXPRESS`).
2. Open SSMS, connect with Windows Authentication, then open and run the scripts **in order** (F5), or use sqlcmd:
   ```powershell
   cd sqlserver
   sqlcmd -S .\SQLEXPRESS -E -i 01_schema.sql
   sqlcmd -S .\SQLEXPRESS -E -i 03_data.sql
   sqlcmd -S .\SQLEXPRESS -E -i 05_procedures.sql
   ```
   (`02` is intentionally skipped: the carriers seed is inside `03_data.sql`.)
   If `sqlcmd` reports an SSL/certificate error, add `-C` to trust the local certificate.

| Script | What it shows |
|---|---|
| `01_schema.sql` | Tables, PK/FK, CHECK constraint, **filtered unique index** (idempotent loads), view |
| `03_data.sql` | Data exported from the Python lab (`python tools/export_tsql.py lab.db sqlserver/03_data.sql` regenerates it) |
| `04_investigations.sql` | JOINs, GROUP BY/HAVING, CTEs, `ROW_NUMBER()` window functions, `DATEDIFF`, conditional aggregation |
| `05_procedures.sql` | Stored procedures with `TRY/CATCH`, transactions, `THROW`, idempotent repair |
| `06_performance_and_blocking.sql` | `SET STATISTICS IO`, adding a covering index, reproducing and diagnosing **blocking** with DMVs, slow-query and backup checks |

## Exercises (good screenshots for the repo)
1. Run `04_investigations.sql` and read each result against the Python demo output.
2. Create drift on purpose, then repair it:
   ```sql
   UPDATE dbo.shipments SET last_status = 'AF' WHERE shipment_id = 'SHP1002';
   EXEC dbo.usp_RefreshShipmentLastStatus;
   ```
3. Add a missing carrier and flag its rejected file: `EXEC dbo.usp_AddCarrierAndFlagReprocess @scac='ZZZZ', @name=N'Zeta Zone Freight';`
4. In `06_...`, compare logical reads before/after the index, then reproduce blocking with two query windows.

## Proof it runs (SQL Server Express + SSMS)

All scripts were run on a local SQL Server Express instance using SSMS.

### 1. Build the database
| Script | Result |
|---|---|
| `01_schema.sql` creates the database, tables, constraints and the filtered unique index | ![Schema script completed successfully](../screenshot/schema_1.png) |
| `03_data.sql` loads the sample EDI data | ![Data script completed successfully](../screenshot/schema_3.png) |
| `05_procedures.sql` creates the two stored procedures | ![Procedures script completed successfully](../screenshot/schema_5.png) |

### 2. Check the data
The row counts match the Python demo: 4 files loaded and 6 rejected.

![File counts by status: 4 LOADED, 6 REJECTED](../screenshot/query_check.png)

### 3. Investigation queries (`04_investigations.sql`)
Seven result sets: files by status, rejections grouped by failure type, silent carriers, undelivered shipments, duplicate events (none), data drift (none), and transit time per delivered shipment.

![Results of the seven investigation queries](../screenshot/schema_4.png)

### 4. Repair data drift with a stored procedure
I changed SHP1002's status on purpose, then `usp_RefreshShipmentLastStatus` found and fixed it (`shipments_repaired = 1`). (The red underline is only SSMS IntelliSense not yet knowing about the new procedure.)

![Drift repair: shipments_repaired = 1](../screenshot/driftrepair.png)

### 5. Reproduce and resolve blocking (three sessions)
1. **Session 1** opens a transaction and updates SHP1002 without committing.

   ![Window 1: open transaction](../screenshot/window1.png)
2. **Session 2** runs a SELECT on the same row and hangs.
3. **Session 3** (the support engineer) finds the blocker with `sys.dm_exec_requests`: session 73 is blocked by session 70, waiting on a shared lock (`LCK_M_S`) for about 10 seconds.

   ![Window 3: blocking diagnosis](../screenshot/window3.png)
4. After session 1 runs `ROLLBACK`, session 2 completes and returns the original, unchanged row.

   ![Window 2: query completes after rollback](../screenshot/window2.png)

## Notes
- Every script ran without errors on SQL Server Express. The first connection needed **Trust Server Certificate** ticked because a local instance uses a self-signed certificate.