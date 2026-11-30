USE FreightEdiLab;
GO
DECLARE @asof DATETIME2(0) = '2026-08-03 00:00';   -- pretend "now" so the sample data looks recent

/* 1. Intake health: files by status */
SELECT status, COUNT(*) AS files FROM dbo.edi_files GROUP BY status;

/* 2. Why are files rejected? Grouped by failure category (what to tell the partner) */
SELECT CASE WHEN error_message LIKE 'Segment count%'  THEN 'Truncated file'
            WHEN error_message LIKE 'File is empty%'   THEN 'Empty file'
            WHEN error_message LIKE 'Unknown carrier%' THEN 'Unknown SCAC'
            WHEN error_message LIKE 'Duplicate%'       THEN 'Duplicate resend'
            WHEN error_message LIKE 'Invalid date%'    THEN 'Bad date'
            WHEN error_message LIKE 'Control number%'  THEN 'Envelope mismatch'
            ELSE 'Other' END AS failure_type,
       COUNT(*) AS files
FROM dbo.edi_files WHERE status = 'REJECTED'
GROUP BY CASE WHEN error_message LIKE 'Segment count%'  THEN 'Truncated file'
              WHEN error_message LIKE 'File is empty%'   THEN 'Empty file'
              WHEN error_message LIKE 'Unknown carrier%' THEN 'Unknown SCAC'
              WHEN error_message LIKE 'Duplicate%'       THEN 'Duplicate resend'
              WHEN error_message LIKE 'Invalid date%'    THEN 'Bad date'
              WHEN error_message LIKE 'Control number%'  THEN 'Envelope mismatch'
              ELSE 'Other' END
ORDER BY files DESC;

/* 3. Silent partners: carriers whose last event is older than 24h (or that never sent one) */
SELECT c.scac, c.name, MAX(e.event_at) AS last_event,
       DATEDIFF(HOUR, MAX(e.event_at), @asof) AS hours_silent
FROM dbo.carriers c
LEFT JOIN dbo.shipments s       ON s.scac = c.scac
LEFT JOIN dbo.shipment_events e ON e.shipment_id = s.shipment_id
WHERE c.edi_partner = 1
GROUP BY c.scac, c.name
HAVING MAX(e.event_at) IS NULL OR MAX(e.event_at) < DATEADD(HOUR, -24, @asof)
ORDER BY hours_silent DESC;

/* 4. Undelivered shipments and how long since their last update (candidates to chase) */
SELECT s.shipment_id, c.name AS carrier, s.last_status, s.last_event_at,
       DATEDIFF(HOUR, s.last_event_at, @asof) AS hours_since_update
FROM dbo.shipments s JOIN dbo.carriers c ON c.scac = s.scac
WHERE s.last_status <> 'D1'
ORDER BY hours_since_update DESC;

/* 5. Duplicate events: ROW_NUMBER() flags the extra copies */
WITH ranked AS (
    SELECT event_id, shipment_id, status_code, event_at,
           ROW_NUMBER() OVER (PARTITION BY shipment_id, status_code, event_at ORDER BY event_id) AS rn
    FROM dbo.shipment_events)
SELECT * FROM ranked WHERE rn > 1;

/* 6. Data drift: shipments.last_status should equal the newest event (should return 0 rows) */
WITH newest AS (
    SELECT shipment_id, status_code, event_at,
           ROW_NUMBER() OVER (PARTITION BY shipment_id ORDER BY event_at DESC, event_id DESC) AS rn
    FROM dbo.shipment_events)
SELECT s.shipment_id, s.last_status AS stored_status, n.status_code AS newest_event_status
FROM dbo.shipments s JOIN newest n ON n.shipment_id = s.shipment_id AND n.rn = 1
WHERE ISNULL(s.last_status,'') <> n.status_code OR s.last_event_at <> n.event_at;

/* 7. Transit time: first pickup (AF) to delivery (D1), per delivered shipment */
SELECT shipment_id,
       MIN(CASE WHEN status_code = 'AF' THEN event_at END) AS picked_up,
       MAX(CASE WHEN status_code = 'D1' THEN event_at END) AS delivered,
       DATEDIFF(MINUTE, MIN(CASE WHEN status_code = 'AF' THEN event_at END),
                        MAX(CASE WHEN status_code = 'D1' THEN event_at END)) / 60.0 AS transit_hours
FROM dbo.shipment_events
GROUP BY shipment_id
HAVING MAX(CASE WHEN status_code = 'D1' THEN 1 ELSE 0 END) = 1;
GO
