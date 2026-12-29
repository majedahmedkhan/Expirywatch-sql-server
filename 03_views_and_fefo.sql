/* ============================================================================
   ExpiryWatch — 03_views_and_fefo.sql
   FEFO queue ranking and expiry alert views.
   ============================================================================ */

USE ExpiryWatch;
GO

CREATE OR ALTER VIEW dbo.vw_FEFO_Queue
AS
SELECT
    b.BatchID,
    p.SKU,
    p.ProductName,
    c.CategoryName,
    b.BatchCode,
    b.ExpirationDate,
    DATEDIFF(DAY, CAST(GETUTCDATE() AS DATE), b.ExpirationDate) AS DaysToExpiry,
    b.QuantityOnHand,
    b.UnitCost,
    CAST(b.QuantityOnHand * b.UnitCost AS DECIMAL(12,2)) AS ValueAtRisk,
    ROW_NUMBER() OVER (
        PARTITION BY b.ProductID
        ORDER BY b.ExpirationDate ASC, b.ReceivedDate ASC, b.BatchID ASC
    ) AS FefoRank
FROM dbo.InventoryBatches b
JOIN dbo.Products   p ON p.ProductID  = b.ProductID
JOIN dbo.Categories c ON c.CategoryID = p.CategoryID
WHERE b.Status = 'ACTIVE'
  AND b.QuantityOnHand > 0;
GO

CREATE OR ALTER VIEW dbo.vw_ExpiryAlerts
AS
SELECT
    q.*,
    CASE
        WHEN q.DaysToExpiry < 0 THEN 'EXPIRED'
        WHEN q.DaysToExpiry <= c.DefaultAlertDays THEN 'URGENT'
        ELSE 'OK'
    END AS AlertLevel
FROM dbo.vw_FEFO_Queue q
JOIN dbo.Products   p ON p.SKU        = q.SKU
JOIN dbo.Categories c ON c.CategoryID = p.CategoryID
WHERE q.DaysToExpiry <= c.DefaultAlertDays;
GO
