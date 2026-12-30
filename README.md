# Procurement & Supplier Performance Analytics

Portfolio project that analyzes the supplier performance of a fictional importer, using PostgreSQL, SQL and Power BI. **All data is fictitious.**

**Status:** completed

## Dashboard

![Power BI dashboard](dashboard.png)

## Results

| Total Spend (USD) | OTIF | Average Lead Time | Defect Rate |
|---|---|---|---|
| 1,082,290 | 71.36% | 33.11 days | 1.87% |

| Supplier | Score | Decision |
|---|---|---|
| Shenzhen Nova Tech | 97.8 | Keep |
| Bavaria Precision GmbH | 91.5 | Keep |
| Texas ChemSupply | 87.7 | Keep |
| Seoul Circuit Co | 87.2 | Keep |
| Hanoi Pack Solutions | 77.4 | Monitor |
| Lima Textiles | 74.9 | Monitor |
| Mumbai Boxworks | 58.8 | Replace |
| Milano Meccanica | 35.7 | Replace |

## Key Findings

- **Milano Meccanica** delivers only 25% of orders on time and in full, with a 5.05% defect rate and prices 6% above the agreed value.
- **Mumbai Boxworks** reaches 48% OTIF, with a 3.08% defect rate and prices 3% above the agreed value.
- Together, these two suppliers represent 23.6% of total spend.
- **Replacement risk:** Gear Set is supplied only by Milano and Cardboard Box only by Mumbai, so alternatives must be qualified first.
- **Dependency risk:** Chemicals has a single supplier (Texas ChemSupply), with 20.9% of spend.

## Business Questions

1. Which suppliers deliver on time and in full?
2. What is the average lead time per supplier, and how much does it vary?
3. Which suppliers have the most quality issues?
4. Where is the spend concentrated, and which categories depend on a single supplier?
5. How do paid prices compare to agreed prices, and how have they changed over time?
6. Which suppliers should we keep, monitor or replace?

## Supplier Score (0–100)

| Component | Weight | Points (limited to 0–100) |
|---|---|---|
| Delivery | 40% | OTIF % |
| Quality | 30% | 100 − (Defect Rate × 10) |
| Price | 20% | 100 − (positive Price Variance × 10) |
| Stability | 10% | 100 − (Lead Time Variability × 10) |

**Keep:** 80 or higher · **Monitor:** 60 to below 80 · **Replace:** below 60

## Data Model

```mermaid
erDiagram
    suppliers ||--o{ purchase_orders : receives
    products ||--o{ purchase_orders : includes
    purchase_orders ||--o| goods_receipts : has
```

## How to Reproduce

1. Create a PostgreSQL database named `procurement_db`.
2. Run `sql/01_schema.sql`, `sql/02_data.sql` and `sql/03_analysis.sql`, in this order.
3. In Power BI, connect to the views `vw_received_orders` and `vw_supplier_scorecard`.

## Limitations

- The data is fictitious, and supplier behavior (including the yearly price increase) was designed for this exercise.
- Score weights and thresholds are project assumptions, not a market standard.

## Delivery and Price Details

| Supplier | Avg Lead Time (days) | Lead Time Variability (days) | Paid vs Agreed Price |
|---|---|---|---|
| Hanoi Pack Solutions | 21.0 | 3.1 | +1.00% |
| Mumbai Boxworks | 28.3 | 5.2 | +3.00% |
| Lima Textiles | 28.5 | 2.3 | +2.00% |
| Shenzhen Nova Tech | 29.5 | 0.5 | 0.00% |
| Texas ChemSupply | 32.1 | 1.9 | +0.99% |
| Seoul Circuit Co | 35.3 | 2.1 | +0.54% |
| Bavaria Precision GmbH | 39.9 | 1.3 | 0.00% |
| Milano Meccanica | 51.0 | 7.2 | +6.00% |

- Milano Meccanica has both the longest and the least predictable lead time.
- Average paid prices by product rose between 4.5% and 5.1% from 2025 to 2026 (a trend built into the fictitious data).

## OTIF Rule

Orders without receipt count as failures once the promised date has passed (cutoff: 2026-12-27). Orders still within the deadline are not evaluated.

**Defective items:** OTIF measures delivery time and received quantity only. Defective units still count as delivered, because quality is measured separately by Defect Rate (30% of the Supplier Score).

## SQL Evidence

![SQL query results](sql_results.png)

### Delivery performance

![Delivery performance query](sql_delivery.png)

### Spend by category

![Spend by category query](sql_spend.png)

**Reproduction test:** the three scripts run without errors on an empty database (tested on PostgreSQL 16).
