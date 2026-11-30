/* Freight EDI lab - SQL Server (Express/Developer) schema.  Run in SSMS or:  sqlcmd -S .\SQLEXPRESS -E -i 01_schema.sql */
IF DB_ID('FreightEdiLab') IS NULL CREATE DATABASE FreightEdiLab;
GO
USE FreightEdiLab;
GO
CREATE TABLE dbo.carriers (
    scac        CHAR(4)       NOT NULL CONSTRAINT pk_carriers PRIMARY KEY,
    name        NVARCHAR(100) NOT NULL,
    edi_partner BIT           NOT NULL CONSTRAINT df_carriers_partner DEFAULT 1
);

CREATE TABLE dbo.edi_files (
    file_id       INT IDENTITY(1,1) NOT NULL CONSTRAINT pk_edi_files PRIMARY KEY,
    filename      NVARCHAR(260)  NOT NULL,
    isa_control   VARCHAR(9)     NULL,
    sender_id     VARCHAR(15)    NULL,
    status        VARCHAR(10)    NOT NULL CONSTRAINT ck_edi_status CHECK (status IN ('LOADED','REJECTED','REPROCESS')),
    error_message NVARCHAR(500)  NULL,
    received_at   DATETIME2(0)   NOT NULL CONSTRAINT df_edi_received DEFAULT SYSUTCDATETIME()
);
-- Idempotency: the same interchange from the same sender can only be LOADED once
CREATE UNIQUE INDEX ux_edi_loaded_control ON dbo.edi_files (sender_id, isa_control) WHERE status = 'LOADED';

CREATE TABLE dbo.shipments (
    shipment_id   VARCHAR(20) NOT NULL CONSTRAINT pk_shipments PRIMARY KEY,
    pro_number    VARCHAR(20) NULL,
    scac          CHAR(4)     NOT NULL CONSTRAINT fk_ship_carrier REFERENCES dbo.carriers (scac),
    last_status   VARCHAR(3)  NULL,
    last_event_at DATETIME2(0) NULL
);

CREATE TABLE dbo.shipment_events (
    event_id    INT IDENTITY(1,1) NOT NULL CONSTRAINT pk_events PRIMARY KEY,
    shipment_id VARCHAR(20) NOT NULL CONSTRAINT fk_evt_ship REFERENCES dbo.shipments (shipment_id),
    file_id     INT         NOT NULL CONSTRAINT fk_evt_file REFERENCES dbo.edi_files (file_id),
    status_code VARCHAR(3)  NOT NULL,
    event_at    DATETIME2(0) NOT NULL,
    city        NVARCHAR(60) NULL,
    state       CHAR(2)     NULL
);
GO
CREATE VIEW dbo.v_shipment_status AS
SELECT s.shipment_id, s.pro_number, c.name AS carrier, s.last_status, s.last_event_at
FROM dbo.shipments s JOIN dbo.carriers c ON c.scac = s.scac;
GO
