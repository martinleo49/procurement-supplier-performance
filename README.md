# Procurement & Supplier Performance Analytics
# Procurement & Supplier Performance Analytics

Portfolio project that analyzes the supplier performance of a fictional importer. **All data is fictitious.**

**Status:** in progress (planning completed)

## Business Questions

1. Which suppliers deliver on time and in full?
2. What is the average lead time per supplier, and how much does it vary?
3. Which suppliers have the most quality issues?
4. Where is the spend concentrated, by supplier, category and country, and which categories depend on a single supplier?
5. How do paid prices compare to agreed prices, and how have they changed over time?
6. Which suppliers should we keep, monitor or replace?

## KPIs

| KPI | Formula |
|---|---|
| OTIF % | orders on time and in full / received orders × 100 |
| Average Lead Time (days) | average of (received date − order date) |
| Lead Time Variability (days) | standard deviation of lead time |
| Defect Rate % | defective units / received units × 100 |
| Spend Share % | group spend / total spend × 100 |
| Single-Source Categories | categories with only one supplier |
| Price Variance % | (paid price − agreed price) / agreed price × 100 |
| Price Change % | (year average price − previous year average) / previous year average × 100 |

Spend = received quantity × paid unit price.

## Supplier Score (0–100)

| Component | Weight | Points (limited to 0–100) |
|---|---|---|
| Delivery | 40% | OTIF % |
| Quality | 30% | 100 − (Defect Rate × 10) |
| Price | 20% | 100 − (positive Price Variance × 10) |
| Stability | 10% | 100 − (Lead Time Variability × 10) |

**Keep:** 80 or higher · **Monitor:** 60 to below 80 · **Replace:** below 60

Weights and thresholds are project assumptions, not a market standard.

## Data Model

```mermaid
erDiagram
    suppliers ||--o{ purchase_orders : receives
    products ||--o{ purchase_orders : includes
    purchase_orders ||--o| goods_receipts : has

    suppliers {
        int supplier_id PK
        string supplier_name
        string country
    }
    products {
        int product_id PK
        string product_name
        string category
    }
    purchase_orders {
        int po_id PK
        int supplier_id FK
        int product_id FK
        date order_date
        date promised_date
        int ordered_qty
        decimal agreed_unit_price
    }
    goods_receipts {
        int receipt_id PK
        int po_id FK
        date received_date
        int received_qty
        int defective_qty
        decimal paid_unit_price
    }
```

**Assumptions:** one product per order, at most one receipt per order, all values in USD.

## Tools

PostgreSQL · SQL · Power BI · GitHub
