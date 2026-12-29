/* ============================================================================
   ExpiryWatch — 01_schema.sql
   3NF tables, primary/foreign keys, CHECK constraints, and FEFO indexes.
   ============================================================================ */

IF DB_ID(N'ExpiryWatch') IS NULL
BEGIN
    CREATE DATABASE ExpiryWatch;
END;
GO

USE ExpiryWatch;
GO

SET NOCOUNT ON;
GO

IF OBJECT_ID(N'dbo.WasteLogs', N'U')        IS NOT NULL DROP TABLE dbo.WasteLogs;
IF OBJECT_ID(N'dbo.InventoryBatches', N'U') IS NOT NULL DROP TABLE dbo.InventoryBatches;
IF OBJECT_ID(N'dbo.Products', N'U')         IS NOT NULL DROP TABLE dbo.Products;
IF OBJECT_ID(N'dbo.Categories', N'U')       IS NOT NULL DROP TABLE dbo.Categories;
IF OBJECT_ID(N'dbo.Suppliers', N'U')        IS NOT NULL DROP TABLE dbo.Suppliers;
GO

CREATE TABLE dbo.Categories (
    CategoryID       INT IDENTITY(1,1) PRIMARY KEY,
    CategoryName     NVARCHAR(100) NOT NULL UNIQUE,
    DefaultAlertDays INT NOT NULL CONSTRAINT CK_Categories_AlertDays CHECK (DefaultAlertDays >= 0)
);

CREATE TABLE dbo.Suppliers (
    SupplierID       INT IDENTITY(1,1) PRIMARY KEY,
    SupplierName     NVARCHAR(150) NOT NULL UNIQUE,
    ContactEmail     NVARCHAR(150) NULL,
    IsActive         BIT NOT NULL CONSTRAINT DF_Suppliers_IsActive DEFAULT (1)
);

CREATE TABLE dbo.Products (
    ProductID        INT IDENTITY(1,1) PRIMARY KEY,
    SKU              VARCHAR(40) NOT NULL UNIQUE,
    ProductName      NVARCHAR(150) NOT NULL,
    CategoryID       INT NOT NULL REFERENCES dbo.Categories(CategoryID),
    UnitPrice        DECIMAL(10,2) NOT NULL CONSTRAINT CK_Products_UnitPrice CHECK (UnitPrice >= 0),
    ShelfLifeDays    INT NOT NULL CONSTRAINT CK_Products_ShelfLife CHECK (ShelfLifeDays > 0)
);

CREATE TABLE dbo.InventoryBatches (
    BatchID          INT IDENTITY(1,1) PRIMARY KEY,
    ProductID        INT NOT NULL REFERENCES dbo.Products(ProductID),
    SupplierID       INT NOT NULL REFERENCES dbo.Suppliers(SupplierID),
    BatchCode        VARCHAR(50) NOT NULL,
    ReceivedDate     DATE NOT NULL,
    ExpirationDate   DATE NOT NULL,
    QuantityOnHand   INT NOT NULL CONSTRAINT CK_Batches_Qty CHECK (QuantityOnHand >= 0),
    UnitCost         DECIMAL(10,2) NOT NULL CONSTRAINT CK_Batches_Cost CHECK (UnitCost >= 0),
    Status           VARCHAR(20) NOT NULL CONSTRAINT DF_Batches_Status DEFAULT ('ACTIVE'),
    CONSTRAINT CK_Batches_Dates CHECK (ExpirationDate >= ReceivedDate),
    CONSTRAINT CK_Batches_Status CHECK (Status IN ('ACTIVE', 'DEPLETED', 'EXPIRED', 'QUARANTINED')),
    CONSTRAINT UQ_Batches_Product_Code UNIQUE (ProductID, BatchCode)
);

CREATE TABLE dbo.WasteLogs (
    WasteLogID       INT IDENTITY(1,1) PRIMARY KEY,
    BatchID          INT NOT NULL REFERENCES dbo.InventoryBatches(BatchID),
    QuantityWasted   INT NOT NULL CONSTRAINT CK_Waste_Qty CHECK (QuantityWasted > 0),
    ReasonCode       VARCHAR(30) NOT NULL,
    LossAmount       DECIMAL(12,2) NOT NULL CONSTRAINT CK_Waste_Loss CHECK (LossAmount >= 0),
    LoggedAt         DATETIME2(0) NOT NULL CONSTRAINT DF_Waste_LoggedAt DEFAULT (SYSUTCDATETIME()),
    Notes            NVARCHAR(255) NULL,
    CONSTRAINT CK_Waste_Reason CHECK (ReasonCode IN ('EXPIRED', 'DAMAGED', 'SPOILAGE', 'RECALL', 'OTHER'))
);

CREATE INDEX IX_InventoryBatches_FEFO
    ON dbo.InventoryBatches (ExpirationDate ASC, ReceivedDate ASC)
    INCLUDE (ProductID, QuantityOnHand, UnitCost, Status);

CREATE INDEX IX_WasteLogs_BatchID
    ON dbo.WasteLogs (BatchID, LoggedAt DESC);
GO
