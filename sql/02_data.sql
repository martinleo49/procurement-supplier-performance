-- Procurement & Supplier Performance: fictional data (2025-2026)
BEGIN;

TRUNCATE goods_receipts, purchase_orders, products, suppliers RESTART IDENTITY;

INSERT INTO suppliers (supplier_id, supplier_name, country) VALUES
(1,'Shenzhen Nova Tech','China'),
(2,'Seoul Circuit Co','South Korea'),
(3,'Hanoi Pack Solutions','Vietnam'),
(4,'Mumbai Boxworks','India'),
(5,'Bavaria Precision GmbH','Germany'),
(6,'Milano Meccanica','Italy'),
(7,'Lima Textiles','Peru'),
(8,'Texas ChemSupply','United States');

INSERT INTO products (product_id, product_name, category) VALUES
(1,'Sensor Module','Electronics'),
(2,'Control Board','Electronics'),
(3,'Power Adapter','Electronics'),
(4,'Cardboard Box','Packaging'),
(5,'Protective Film','Packaging'),
(6,'Steel Bearing','Mechanical Parts'),
(7,'Drive Shaft','Mechanical Parts'),
(8,'Gear Set','Mechanical Parts'),
(9,'Cotton Fabric','Textiles'),
(10,'Polyester Strap','Textiles'),
(11,'Industrial Adhesive','Chemicals'),
(12,'Cleaning Solvent','Chemicals');

-- Behavior of each supplier (temporary table)
CREATE TEMP TABLE profile (
    supplier_id INT, product_a INT, product_b INT, lead_days INT,
    late_every INT, late_days INT, short_every INT,
    defect_pct NUMERIC, over_pct NUMERIC
) ON COMMIT DROP;

INSERT INTO profile VALUES
(1, 1, 2,30, 0, 0, 0,0.5,0),
(2, 2, 3,35, 8, 4, 0,1.0,0.5),
(3, 5, 9,20, 5, 6,10,1.5,1),
(4, 4, 5,25, 3,10, 6,3.0,3),
(5, 6, 7,40,12, 3, 0,0.8,0),
(6, 7, 8,45, 2,12, 4,5.0,6),
(7, 9,10,28, 6, 5, 8,2.0,2),
(8,11,12,32,10, 4, 0,1.2,1);

-- 200 purchase orders (25 per supplier)
INSERT INTO purchase_orders
    (po_id, supplier_id, product_id, order_date, promised_date,
     ordered_qty, agreed_unit_price)
SELECT g.n,
       p.supplier_id,
       CASE WHEN g.k % 2 = 0 THEN p.product_a ELSE p.product_b END,
       d.order_date,
       d.order_date + p.lead_days,
       100 + ((g.n * 37) % 9) * 50,
       ROUND((5 + (CASE WHEN g.k % 2 = 0 THEN p.product_a ELSE p.product_b END) * 2)
             * (CASE WHEN EXTRACT(YEAR FROM d.order_date) = 2026
                     THEN 1.05 ELSE 1 END), 2)
FROM (SELECT n, (n - 1) / 8 AS k, (n - 1) % 8 + 1 AS s
      FROM generate_series(1, 200) AS n) AS g
JOIN profile AS p ON p.supplier_id = g.s
CROSS JOIN LATERAL
     (SELECT DATE '2025-01-06' + g.k * 28 + g.s AS order_date) AS d;

-- Receipts (orders not yet delivered stay open)
INSERT INTO goods_receipts
    (po_id, received_date, received_qty, defective_qty, paid_unit_price)
SELECT r.po_id,
       r.received_date,
       r.received_qty,
       ROUND(r.received_qty * r.defect_pct / 100)::INT,
       r.paid_unit_price
FROM (
    SELECT o.po_id,
           o.promised_date +
               CASE WHEN ((o.po_id - 1) / 8) % NULLIF(p.late_every, 0) = 0
                    THEN p.late_days + ((o.po_id - 1) / 8) % 3
                    ELSE -(((o.po_id - 1) / 8) % 2)
               END AS received_date,
           CASE WHEN ((o.po_id - 1) / 8) % NULLIF(p.short_every, 0) = 1
                THEN FLOOR(o.ordered_qty * 0.9)::INT
                ELSE o.ordered_qty
           END AS received_qty,
           p.defect_pct,
           ROUND(o.agreed_unit_price * (1 + p.over_pct / 100), 2) AS paid_unit_price
    FROM purchase_orders AS o
    JOIN profile AS p USING (supplier_id)
) AS r
WHERE r.received_date <= DATE '2026-12-27';

COMMIT;

-- Check
SELECT 'suppliers' AS table_name, COUNT(*) AS total_rows FROM suppliers
UNION ALL SELECT 'products', COUNT(*) FROM products
UNION ALL SELECT 'purchase_orders', COUNT(*) FROM purchase_orders
UNION ALL SELECT 'goods_receipts', COUNT(*) FROM goods_receipts;

-- Sync identity sequences after inserting explicit IDs
SELECT
  setval(pg_get_serial_sequence('suppliers', 'supplier_id'),
         (SELECT MAX(supplier_id) FROM suppliers))     AS suppliers,
  setval(pg_get_serial_sequence('products', 'product_id'),
         (SELECT MAX(product_id) FROM products))       AS products,
  setval(pg_get_serial_sequence('purchase_orders', 'po_id'),
         (SELECT MAX(po_id) FROM purchase_orders))     AS purchase_orders;
