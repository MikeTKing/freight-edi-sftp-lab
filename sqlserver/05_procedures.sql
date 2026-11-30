USE FreightEdiLab;
GO
/* Support fix #1: partner was rejected for "Unknown carrier". Add the carrier, then flag its rejected files for reprocessing. */
CREATE OR ALTER PROCEDURE dbo.usp_AddCarrierAndFlagReprocess
    @scac CHAR(4), @name NVARCHAR(100)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        IF @scac IS NULL OR LEN(LTRIM(RTRIM(@scac))) <> 4 THROW 50001, 'SCAC must be exactly 4 characters.', 1;
        BEGIN TRAN;
            IF NOT EXISTS (SELECT 1 FROM dbo.carriers WHERE scac = @scac)
                INSERT dbo.carriers (scac, name) VALUES (@scac, @name);

            UPDATE dbo.edi_files
               SET status = 'REPROCESS'
             WHERE status = 'REJECTED'
               AND error_message LIKE 'Unknown carrier SCAC ''' + @scac + '''%';
            SELECT @@ROWCOUNT AS files_flagged_for_reprocess;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END;
GO
/* Support fix #2: repair drift between shipments.last_status and the newest event (idempotent; safe to re-run) */
CREATE OR ALTER PROCEDURE dbo.usp_RefreshShipmentLastStatus
AS
BEGIN
    SET NOCOUNT ON;
    WITH newest AS (
        SELECT shipment_id, status_code, event_at,
               ROW_NUMBER() OVER (PARTITION BY shipment_id ORDER BY event_at DESC, event_id DESC) AS rn
        FROM dbo.shipment_events)
    UPDATE s
       SET last_status = n.status_code, last_event_at = n.event_at
      FROM dbo.shipments s JOIN newest n ON n.shipment_id = s.shipment_id AND n.rn = 1
     WHERE ISNULL(s.last_status,'') <> n.status_code OR s.last_event_at <> n.event_at;
    SELECT @@ROWCOUNT AS shipments_repaired;
END;
GO
/* Try it:
   EXEC dbo.usp_AddCarrierAndFlagReprocess @scac = 'ZZZZ', @name = N'Zeta Zone Freight';
   UPDATE dbo.shipments SET last_status = 'AF' WHERE shipment_id = 'SHP1002';   -- create drift on purpose
   EXEC dbo.usp_RefreshShipmentLastStatus;                                      -- repairs it
*/
