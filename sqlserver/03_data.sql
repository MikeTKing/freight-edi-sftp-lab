USE FreightEdiLab;
GO
SET NOCOUNT ON;
GO
INSERT dbo.carriers (scac,name,edi_partner) VALUES (N'ODFL', N'Old Dominion Freight Line', 1);
INSERT dbo.carriers (scac,name,edi_partner) VALUES (N'SAIA', N'Saia LTL Freight', 1);
INSERT dbo.carriers (scac,name,edi_partner) VALUES (N'XPOL', N'XPO Logistics', 1);
INSERT dbo.carriers (scac,name,edi_partner) VALUES (N'FXFE', N'FedEx Freight', 1);
GO
SET IDENTITY_INSERT dbo.edi_files ON;
INSERT dbo.edi_files (file_id,filename,isa_control,sender_id,status,error_message,received_at) VALUES (1, N'214_BAD_control_mismatch.edi', NULL, NULL, N'REJECTED', N'Control number mismatch: ISA13=000000205 IEA02=000000999', N'2026-11-30 17:53:38');
INSERT dbo.edi_files (file_id,filename,isa_control,sender_id,status,error_message,received_at) VALUES (2, N'214_BAD_date.edi', NULL, NULL, N'REJECTED', N'Invalid date/time in AT7 segment: AT7*AF*NS***20261301*0800*ET', N'2026-11-30 17:53:38');
INSERT dbo.edi_files (file_id,filename,isa_control,sender_id,status,error_message,received_at) VALUES (3, N'214_BAD_empty.edi', NULL, NULL, N'REJECTED', N'File is empty (0 bytes) - partner likely sent a failed transmission', N'2026-11-30 17:53:38');
INSERT dbo.edi_files (file_id,filename,isa_control,sender_id,status,error_message,received_at) VALUES (4, N'214_BAD_truncated.edi', NULL, NULL, N'REJECTED', N'Segment count mismatch: SE says 9, file has 5', N'2026-11-30 17:53:38');
INSERT dbo.edi_files (file_id,filename,isa_control,sender_id,status,error_message,received_at) VALUES (5, N'214_BAD_unknown_scac.edi', NULL, NULL, N'REJECTED', N'Unknown carrier SCAC ''ZZZZ'' - add it to carriers or ask partner to correct', N'2026-11-30 17:53:38');
INSERT dbo.edi_files (file_id,filename,isa_control,sender_id,status,error_message,received_at) VALUES (6, N'214_SHP1001.edi', N'000000101', N'ACMECARRIER', N'LOADED', NULL, N'2026-11-30 17:53:38');
INSERT dbo.edi_files (file_id,filename,isa_control,sender_id,status,error_message,received_at) VALUES (7, N'214_SHP1001_resend_DUPLICATE.edi', NULL, NULL, N'REJECTED', N'Duplicate interchange: ISA control 000000101 from ACMECARRIER already loaded', N'2026-11-30 17:53:38');
INSERT dbo.edi_files (file_id,filename,isa_control,sender_id,status,error_message,received_at) VALUES (8, N'214_SHP1002.edi', N'000000102', N'ACMECARRIER', N'LOADED', NULL, N'2026-11-30 17:53:38');
INSERT dbo.edi_files (file_id,filename,isa_control,sender_id,status,error_message,received_at) VALUES (9, N'214_SHP1003.edi', N'000000103', N'ACMECARRIER', N'LOADED', NULL, N'2026-11-30 17:53:38');
INSERT dbo.edi_files (file_id,filename,isa_control,sender_id,status,error_message,received_at) VALUES (10, N'214_SHP1004.edi', N'000000104', N'ACMECARRIER', N'LOADED', NULL, N'2026-11-30 17:53:38');
SET IDENTITY_INSERT dbo.edi_files OFF;
GO
INSERT dbo.shipments (shipment_id,pro_number,scac,last_status,last_event_at) VALUES (N'SHP1001', N'PRO55001', N'ODFL', N'D1', N'2026-08-02 09:30');
INSERT dbo.shipments (shipment_id,pro_number,scac,last_status,last_event_at) VALUES (N'SHP1002', N'PRO55002', N'SAIA', N'X6', N'2026-08-02 10:00');
INSERT dbo.shipments (shipment_id,pro_number,scac,last_status,last_event_at) VALUES (N'SHP1003', N'PRO55003', N'XPOL', N'D1', N'2026-08-01 17:30');
INSERT dbo.shipments (shipment_id,pro_number,scac,last_status,last_event_at) VALUES (N'SHP1004', N'PRO55004', N'FXFE', N'X6', N'2026-08-01 06:00');
GO
SET IDENTITY_INSERT dbo.shipment_events ON;
INSERT dbo.shipment_events (event_id,shipment_id,file_id,status_code,event_at,city,state) VALUES (1, N'SHP1001', 6, N'AF', N'2026-08-01 08:00', N'Atlanta', N'GA');
INSERT dbo.shipment_events (event_id,shipment_id,file_id,status_code,event_at,city,state) VALUES (2, N'SHP1001', 6, N'X6', N'2026-08-01 14:00', N'Macon', N'GA');
INSERT dbo.shipment_events (event_id,shipment_id,file_id,status_code,event_at,city,state) VALUES (3, N'SHP1001', 6, N'D1', N'2026-08-02 09:30', N'Savannah', N'GA');
INSERT dbo.shipment_events (event_id,shipment_id,file_id,status_code,event_at,city,state) VALUES (4, N'SHP1002', 8, N'AF', N'2026-08-01 09:15', N'Conyers', N'GA');
INSERT dbo.shipment_events (event_id,shipment_id,file_id,status_code,event_at,city,state) VALUES (5, N'SHP1002', 8, N'X6', N'2026-08-02 10:00', N'Charlotte', N'NC');
INSERT dbo.shipment_events (event_id,shipment_id,file_id,status_code,event_at,city,state) VALUES (6, N'SHP1003', 9, N'AF', N'2026-08-01 11:00', N'Lithonia', N'GA');
INSERT dbo.shipment_events (event_id,shipment_id,file_id,status_code,event_at,city,state) VALUES (7, N'SHP1003', 9, N'D1', N'2026-08-01 17:30', N'Birmingham', N'AL');
INSERT dbo.shipment_events (event_id,shipment_id,file_id,status_code,event_at,city,state) VALUES (8, N'SHP1004', 10, N'AF', N'2026-07-31 07:00', N'Atlanta', N'GA');
INSERT dbo.shipment_events (event_id,shipment_id,file_id,status_code,event_at,city,state) VALUES (9, N'SHP1004', 10, N'X6', N'2026-08-01 06:00', N'Nashville', N'TN');
SET IDENTITY_INSERT dbo.shipment_events OFF;
GO
