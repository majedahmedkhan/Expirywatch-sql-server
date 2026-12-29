# ExpiryWatch — Perishable Retail Inventory & Expiration Database

A normalized (3NF) **Microsoft SQL Server** relational database designed to track perishable grocery stock at the **batch level**, rank stock by **First-Expired, First-Out (FEFO)**, flag expiring inventory with value at risk, and record write-offs atomically using ACID transactions.

## Authors

* **Majed Ahmed Khan**
* **Md. Yeakin Ahmed**

## Problem Statement

Many small and medium grocery retailers rely on memory, paper registers, or flat spreadsheets to track deliveries. Because a single product arrives in multiple batches with different expiry dates, flat logs introduce duplicate rows, inconsistent date formats, unvalidated quantities, and unstructured notes.

ExpiryWatch replaces that flat log with a structured relational schema that answers four practical questions:

1. Which batches are expiring soon, and how much money is at risk?
2. Which batch of each product should be sold first (FEFO)?
3. How much stock was lost by category, supplier, and reason?
4. Did a write-off update stock and log the loss together?

## Database Schema (3NF)

The schema separates product master data from physical delivery batches across five tables:

| Table | Purpose | Primary Key | Foreign Keys |
| ----- | ----- | ----- | ----- |
| `Categories` | Product groups (e.g., Dairy & Chilled, Bakery, Produce) | `category_id` | — |
| `Suppliers` | Delivery suppliers and contact emails | `supplier_id` | — |
| `Products` | Product master data (`sku`, `name`, `unit_price`) | `product_id` | `category_id` → `Categories` |
| `InventoryBatches` | Delivery batches (`received_date`, `expiry_date`, `qty_remaining`, `unit_cost`, `status`) | `batch_id` | `product_id` → `Products`, `supplier_id` → `Suppliers` |
| `WasteLogs` | Write-off events (`qty_wasted`, `reason`, `logged_at`) | `waste_id` | `batch_id` → `InventoryBatches` |

## Key Features Demonstrated

* **Data Integrity:** `NOT NULL`, `UNIQUE`, `CHECK` constraints (`qty_remaining >= 0`, `qty_wasted > 0`, `expiry_date >= received_date`), and restrictive `FOREIGN KEY` delete rules to block invalid data and orphan records.
* **FEFO Picking Order:** Uses `ROW_NUMBER() OVER (PARTITION BY p.product_id ORDER BY b.expiry_date ASC)` to rank active batches per product.
* **Expiry Alerts & Value at Risk:** Calculates remaining batch value as `DECIMAL(10,2)` ordered by earliest expiry date.
* **Loss Attribution Reporting:** Aggregates total wasted units and loss value in Bangladeshi taka (Tk) by category, supplier, and reason using `JOIN` and `GROUP BY`.
* **Atomic Write-Off Transactions:** Wraps `UPDATE InventoryBatches` and `INSERT INTO WasteLogs` inside `BEGIN TRY ... BEGIN TRANSACTION ... COMMIT / ROLLBACK` so stock counts and waste logs never fall out of sync.

## Repository Structure

```text
expirywatch-sql-server/
├── README.md
├── .gitignore
├── docs/
│   └── ExpiryWatch_Relational_Database_for_Perishable_Retail_Inventory.docx
├── sql/
│   ├── 01_schema.sql          # Database, tables, keys, CHECK constraints
│   ├── 02_seed.sql            # Sample Bangladeshi retail dataset
│   ├── 03_queries.sql         # FEFO ranking, expiring-soon, loss summary
│   └── 04_transactions.sql    # Negative constraint tests & atomic write-off
└── assets/
    ├── erd-figjam.png
    ├── ssms-diagram.png
    └── query-results.png
```

## How to Run Locally

1. Install **Microsoft SQL Server** (Express or Developer edition) and **SQL Server Management Studio (SSMS)**.
2. Open and execute the scripts in order:
   1. `sql/01_schema.sql`
   2. `sql/02_seed.sql`
   3. `sql/03_queries.sql`
   4. `sql/04_transactions.sql` *(negative test statements intentionally raise `Msg 547` constraint errors to verify data integrity)*

## Sample Results

* **Expiring-Soon Value at Risk:** Identified 3 batches totaling **Tk 6,760.00** at risk (Baby Spinach 200g, Sourdough Loaf, Fresh Milk 1L).
* **FEFO Ranking:** Ranked the Fresh Milk 1L batch from Bashundhara Food (expiring `2026-12-16`) ahead of Pran Dairy (expiring `2026-12-22`).
* **Loss Summary:** Flagged **6 units / Tk 1,080.00** expired in Bakery (Bashundhara Food).
* **Transaction Test:** Committed write-off reduced Batch 6 from `14` to `10` units while inserting the matching `WasteLogs` row; a subsequent invalid `-5` write-off triggered a `CHECK` constraint error and rolled back cleanly.

## Future Improvements

* Replace `VARCHAR` with `NVARCHAR` for Bangla text support.
* Add a lightweight web or desktop receiving form and barcode scanning so staff do not need to run SQL directly.
* Integrate POS sales deductions and automated SMS/messaging expiry alerts.
* Support multi-outlet deployment with role-based access control.

## License

Distributed under the **MIT License**.