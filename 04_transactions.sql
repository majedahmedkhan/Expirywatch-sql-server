/* ============================================================================
   ExpiryWatch — 04_transactions.sql
   Atomic waste-logging stored procedure with row locking and TRY/CATCH.
   ============================================================================ */

USE ExpiryWatch;
GO

CREATE OR ALTER PROCEDURE dbo.usp_LogBatchWaste
    @BatchID        INT,
    @QuantityWasted INT,
    @ReasonCode     VARCHAR(30) = 'EXPIRED',
    @Notes          NVARCHAR(255) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @QuantityWasted <= 0
        THROW 50001, 'QuantityWasted must be greater than zero.', 1;

    BEGIN TRY
        BEGIN TRANSACTION;

        DECLARE @CurrentQty INT, @UnitCost DECIMAL(10,2);

        SELECT
            @CurrentQty = QuantityOnHand,
            @UnitCost   = UnitCost
        FROM dbo.InventoryBatches WITH (UPDLOCK, ROWLOCK)
        WHERE BatchID = @BatchID;

        IF @CurrentQty IS NULL
            THROW 50002, 'BatchID does not exist.', 1;

        IF @QuantityWasted > @CurrentQty
            THROW 50003, 'Cannot waste more units than QuantityOnHand.', 1;

        DECLARE @NewQty INT = @CurrentQty - @QuantityWasted;
        DECLARE @Loss   DECIMAL(12,2) = CAST(@QuantityWasted * @UnitCost AS DECIMAL(12,2));

        UPDATE dbo.InventoryBatches
        SET
            QuantityOnHand = @NewQty,
            Status = CASE
                WHEN @NewQty = 0 THEN 'DEPLETED'
                WHEN @ReasonCode = 'EXPIRED' THEN 'EXPIRED'
                ELSE Status
            END
        WHERE BatchID = @BatchID;

        INSERT INTO dbo.WasteLogs (BatchID, QuantityWasted, ReasonCode, LossAmount, Notes)
        VALUES (@BatchID, @QuantityWasted, @ReasonCode, @Loss, @Notes);

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO
