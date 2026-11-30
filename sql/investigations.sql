-- Day-to-day application-support queries. Run:  sqlite3 lab.db < sql/investigations.sql

-- 1. What did we receive today, and what failed?
SELECT status, COUNT(*) AS files FROM edi_files GROUP BY status;

-- 2. Why were files rejected? (first stop for "my EDI didn't load")
SELECT filename, error_message, received_at FROM edi_files WHERE status = 'REJECTED' ORDER BY received_at;

-- 3. Is a partner silent? Carriers with no loaded file at all
SELECT c.scac, c.name FROM carriers c
WHERE c.edi_partner = 1
  AND NOT EXISTS (SELECT 1 FROM shipments s WHERE s.scac = c.scac);

-- 4. Shipments with no delivery status (AT7 code D1) - candidates to chase
SELECT s.shipment_id, s.pro_number, c.name, s.last_status, s.last_event_at
FROM shipments s JOIN carriers c ON c.scac = s.scac
WHERE s.last_status <> 'D1' ORDER BY s.last_event_at;

-- 5. Duplicate events (same shipment, status, time loaded twice)
SELECT shipment_id, status_code, event_at, COUNT(*) AS n
FROM shipment_events GROUP BY shipment_id, status_code, event_at HAVING COUNT(*) > 1;

-- 6. Orphan check: events pointing at a missing shipment (should be 0 rows)
SELECT e.event_id FROM shipment_events e LEFT JOIN shipments s ON s.shipment_id = e.shipment_id WHERE s.shipment_id IS NULL;
