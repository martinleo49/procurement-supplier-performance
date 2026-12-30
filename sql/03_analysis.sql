-- Procurement & Supplier Performance: analysis

-- Base view: one row per purchase order, including open orders
-- Analysis cutoff: 2026-12-27
-- Overdue orders without receipt count as OTIF failures
CREATE OR REPLACE VIEW vw_received_orders AS
SELECT o.po_id, s.supplier_id, s.supplier_name, s.country,
       p.product_name, p.category, o.order_date,
       o.ordered_qty, r.received_qty, r.defective_qty,
       o.agreed_unit_price, r.paid_unit_price,
       r.received_date - o.order_date AS lead_time_days,
       CASE
           WHEN r.po_id IS NOT NULL THEN
               CASE WHEN r.received_date <= o.promised_date
                     AND r.received_qty >= o.ordered_qty THEN 1 ELSE 0 END
           WHEN o.promised_date < DATE '2026-12-27' THEN 0
       END AS is_otif,
       r.received_qty * r.paid_unit_price AS spend,
       o.promised_date,
       r.po_id IS NOT NULL AS has_receipt
FROM purchase_orders AS o
LEFT JOIN goods_receipts AS r USING (po_id)
JOIN suppliers AS s USING (supplier_id)
JOIN products  AS p USING (product_id);

-- Q1 and Q2: delivery
SELECT supplier_name,
       COUNT(is_otif)                  AS eligible_orders,
       COUNT(lead_time_days)           AS received_orders,
       ROUND(100.0 * AVG(is_otif), 1)  AS otif_pct,
       ROUND(AVG(lead_time_days), 1)   AS avg_lead_time,
       ROUND(STDDEV(lead_time_days),1) AS lead_time_variability
FROM vw_received_orders
GROUP BY supplier_name
ORDER BY otif_pct DESC NULLS LAST, lead_time_variability;

-- Q3: quality
SELECT supplier_name,
       ROUND(100.0 * SUM(defective_qty) / SUM(received_qty), 2) AS defect_rate_pct
FROM vw_received_orders
GROUP BY supplier_name
ORDER BY defect_rate_pct DESC;

-- Q4: spend share and single-source categories
SELECT category, supplier_name, country,
       ROUND(SUM(spend), 2) AS total_spend,
       ROUND(100 * SUM(spend) / SUM(SUM(spend)) OVER (), 1) AS spend_share_pct,
       COUNT(*) OVER (PARTITION BY category) AS suppliers_in_category
FROM vw_received_orders
GROUP BY category, supplier_name, country
ORDER BY category, total_spend DESC;

-- Q5a: paid price vs agreed price
SELECT supplier_name,
       ROUND(100 * (SUM(received_qty * paid_unit_price)
                    / SUM(received_qty * agreed_unit_price) - 1), 2) AS price_variance_pct
FROM vw_received_orders
GROUP BY supplier_name
ORDER BY price_variance_pct DESC;

-- Q5b: price change by product (2025 to 2026)
WITH yearly AS (
    SELECT product_name,
           AVG(paid_unit_price) FILTER (WHERE EXTRACT(YEAR FROM order_date) = 2025) AS price_2025,
           AVG(paid_unit_price) FILTER (WHERE EXTRACT(YEAR FROM order_date) = 2026) AS price_2026
    FROM vw_received_orders
    GROUP BY product_name
)
SELECT product_name,
       ROUND(price_2025, 2) AS price_2025,
       ROUND(price_2026, 2) AS price_2026,
       ROUND(100 * (price_2026 / price_2025 - 1), 1) AS price_change_pct
FROM yearly
ORDER BY price_change_pct DESC;

-- Q6: supplier scorecard
CREATE OR REPLACE VIEW vw_supplier_scorecard AS
WITH kpi AS (
    SELECT supplier_name,
           100.0 * AVG(is_otif) AS otif,
           100.0 * SUM(defective_qty) / SUM(received_qty) AS defect_rate,
           100 * (SUM(received_qty * paid_unit_price)
                  / SUM(received_qty * agreed_unit_price) - 1) AS price_var,
           STDDEV(lead_time_days) AS lt_var
    FROM vw_received_orders
    GROUP BY supplier_name
), scored AS (
    SELECT supplier_name,
           ROUND(0.40 * otif
               + 0.30 * GREATEST(0, 100 - defect_rate * 10)
               + 0.20 * LEAST(100, GREATEST(0, 100 - GREATEST(price_var, 0) * 10))
               + 0.10 * GREATEST(0, 100 - lt_var * 10), 1) AS score
    FROM kpi
)
SELECT supplier_name, score,
       CASE WHEN score >= 80 THEN 'Keep'
            WHEN score >= 60 THEN 'Monitor'
            ELSE 'Replace' END AS decision
FROM scored;

SELECT * FROM vw_supplier_scorecard ORDER BY score DESC;
