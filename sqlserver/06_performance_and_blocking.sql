USE FreightEdiLab;
GO
/* ---------- A. Slow query -> index ---------- */
SET STATISTICS IO ON;
-- Before: scans shipment_events. Compare logical reads before/after the index below (also try Ctrl+M "Include Actual Execution Plan" in SSMS).
SELECT status_code, event_at FROM dbo.shipment_events WHERE shipment_id = 'SHP1001' ORDER BY event_at;
GO
CREATE INDEX ix_events_shipment_time ON dbo.shipment_events (shipment_id, event_at) INCLUDE (status_code);
GO
SELECT status_code, event_at FROM dbo.shipment_events WHERE shipment_id = 'SHP1001' ORDER BY event_at;
SET STATISTICS IO OFF;
GO
/* ---------- B. Reproduce and resolve blocking (needs TWO query windows in SSMS) ----------
   Window 1 (the "app" holding a lock):
       BEGIN TRAN;
       UPDATE dbo.shipments SET last_status = 'D1' WHERE shipment_id = 'SHP1002';
       -- leave it open, do not COMMIT yet
   Window 2 (the "user" who is stuck):
       SELECT * FROM dbo.shipments WHERE shipment_id = 'SHP1002';     -- hangs
   Window 3 (you, the support engineer) - find the blocker: */
SELECT r.session_id AS blocked_session, r.blocking_session_id AS blocker, r.wait_type, r.wait_time AS wait_ms,
       DB_NAME(r.database_id) AS db, t.text AS blocked_sql
FROM sys.dm_exec_requests r CROSS APPLY sys.dm_exec_sql_text(r.sql_handle) t
WHERE r.blocking_session_id <> 0;

-- What is the blocker running / who is it?
SELECT s.session_id, s.login_name, s.host_name, s.program_name, s.status, s.open_transaction_count, s.last_request_start_time
FROM sys.dm_exec_sessions s
WHERE s.session_id IN (SELECT blocking_session_id FROM sys.dm_exec_requests WHERE blocking_session_id <> 0);
/* Fix: ask the owner to COMMIT/ROLLBACK first; KILL <blocker> only as a last resort and document it in the ticket. */

/* ---------- C. Health checks to run when "the app is slow" ---------- */
-- Top queries by total time
SELECT TOP 5 qs.total_elapsed_time / 1000 AS total_ms, qs.execution_count,
       qs.total_elapsed_time / qs.execution_count / 1000 AS avg_ms, SUBSTRING(t.text, 1, 200) AS sql_text
FROM sys.dm_exec_query_stats qs CROSS APPLY sys.dm_exec_sql_text(qs.sql_handle) t
ORDER BY qs.total_elapsed_time DESC;

-- Most recent database backup (the first thing to check after any data incident)
SELECT d.name, MAX(b.backup_finish_date) AS last_backup
FROM sys.databases d LEFT JOIN msdb.dbo.backupset b ON b.database_name = d.name
GROUP BY d.name ORDER BY last_backup;
GO
