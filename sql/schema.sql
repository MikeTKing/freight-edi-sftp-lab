-- Portable SQL (runs on SQLite as-is; types map cleanly to SQL Server / PostgreSQL)
CREATE TABLE IF NOT EXISTS carriers (
    scac        TEXT PRIMARY KEY,
    name        TEXT NOT NULL,
    edi_partner INTEGER NOT NULL DEFAULT 1
);

CREATE TABLE IF NOT EXISTS edi_files (
    file_id        INTEGER PRIMARY KEY AUTOINCREMENT,
    filename       TEXT NOT NULL,
    isa_control    TEXT,
    sender_id      TEXT,
    status         TEXT NOT NULL CHECK (status IN ('LOADED','REJECTED')),
    error_message  TEXT,
    received_at    TEXT NOT NULL DEFAULT (datetime('now'))
);
CREATE UNIQUE INDEX IF NOT EXISTS ux_edi_loaded_control
    ON edi_files (sender_id, isa_control) WHERE status = 'LOADED';

CREATE TABLE IF NOT EXISTS shipments (
    shipment_id TEXT PRIMARY KEY,
    pro_number  TEXT,
    scac        TEXT NOT NULL REFERENCES carriers (scac),
    last_status TEXT,
    last_event_at TEXT
);

CREATE TABLE IF NOT EXISTS shipment_events (
    event_id    INTEGER PRIMARY KEY AUTOINCREMENT,
    shipment_id TEXT NOT NULL REFERENCES shipments (shipment_id),
    file_id     INTEGER NOT NULL REFERENCES edi_files (file_id),
    status_code TEXT NOT NULL,
    event_at    TEXT NOT NULL,
    city        TEXT,
    state       TEXT
);

CREATE VIEW IF NOT EXISTS v_shipment_status AS
SELECT s.shipment_id, s.pro_number, c.name AS carrier, s.last_status, s.last_event_at
FROM shipments s JOIN carriers c ON c.scac = s.scac;
