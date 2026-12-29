/* ============================================================================
   ExpiryWatch — 02_seed_data.sql
   Sample perishable retail categories, suppliers, products, and batches.
   ============================================================================ */

USE ExpiryWatch;
GO

SET NOCOUNT ON;
GO

INSERT INTO dbo.Categories (CategoryName, DefaultAlertDays)
VALUES
    (N'Dairy & Chilled', 5),
    (N'Bakery',          2),
    (N'Fresh Produce',   3),
    (N'Meat & Poultry',  4);

INSERT INTO dbo.Suppliers (SupplierName, ContactEmail)
VALUES
    (N'Nordic Dairy Co.', 'orders@nordicdairy.example'),
    (N'Baltic Harvest',  'supply@balticharvest.example'),
    (N'Old Town Bakery', 'dispatch@oldtownbakery.example');

INSERT INTO dbo.Products (SKU, ProductName, CategoryID, UnitPrice, ShelfLifeDays)
SELECT 'MLK-1L',  N'Whole Milk 1L',      CategoryID, 1.45, 14 FROM dbo.Categories WHERE CategoryName = N'Dairy & Chilled'
UNION ALL
SELECT 'YOG-500', N'Greek Yogurt 500g',  CategoryID, 2.30, 21 FROM dbo.Categories WHERE CategoryName = N'Dairy & Chilled'
UNION ALL
SELECT 'BRD-SRD', N'Sourdough Loaf',     CategoryID, 3.20,  5 FROM dbo.Categories WHERE CategoryName = N'Bakery'
UNION ALL
SELECT 'CHK-FIL', N'Chicken Breast 1kg', CategoryID, 7.90,  7 FROM dbo.Categories WHERE CategoryName = N'Meat & Poultry';

DECLARE @Today DATE = CAST(GETUTCDATE() AS DATE);

INSERT INTO dbo.InventoryBatches (
    ProductID, SupplierID, BatchCode, ReceivedDate, ExpirationDate, QuantityOnHand, UnitCost, Status
)
SELECT
    p.ProductID,
    s.SupplierID,
    v.BatchCode,
    DATEADD(DAY, v.RecOffset, @Today),
    DATEADD(DAY, v.ExpOffset, @Today),
    v.Qty,
    v.Cost,
    v.Status
FROM (VALUES
    ('MLK-1L',  'Nordic Dairy Co.',  'B-101', -10, 2, 40, 0.90, 'ACTIVE'),
    ('MLK-1L',  'Nordic Dairy Co.',  'B-102',  -3, 9, 60, 0.92, 'ACTIVE'),
    ('YOG-500', 'Nordic Dairy Co.',  'B-201', -16, 5, 25, 1.40, 'ACTIVE'),
    ('BRD-SRD', 'Old Town Bakery', 'B-301',  -4, 1, 18, 1.60, 'ACTIVE'),
    ('CHK-FIL', 'Baltic Harvest',  'B-401',  -6, 0, 12, 4.80, 'ACTIVE')
) AS v(SKU, SupplierName, BatchCode, RecOffset, ExpOffset, Qty, Cost, Status)
JOIN dbo.Products  p ON p.SKU = v.SKU
JOIN dbo.Suppliers s ON s.SupplierName = v.SupplierName;
GO
