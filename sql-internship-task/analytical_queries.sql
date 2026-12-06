-- ============================================================================
-- PostgreSQL Analytical SQL Internship Task
-- Schema Setup + Sample Data + 10 Analytical Queries
-- ============================================================================

CREATE TABLE customers (
    customer_id SERIAL PRIMARY KEY,
    customer_name VARCHAR(100) NOT NULL,
    city VARCHAR(50) NOT NULL,
    signup_date DATE NOT NULL
);

CREATE TABLE products (
    product_id SERIAL PRIMARY KEY,
    product_name VARCHAR(100) NOT NULL,
    category VARCHAR(50) NOT NULL,
    unit_price NUMERIC(10, 2) NOT NULL
);

CREATE TABLE orders (
    order_id SERIAL PRIMARY KEY,
    customer_id INT REFERENCES customers(customer_id),
    product_id INT REFERENCES products(product_id),
    quantity INT NOT NULL CHECK (quantity > 0),
    order_date DATE NOT NULL,
    order_status VARCHAR(20) NOT NULL
);

INSERT INTO customers (customer_name, city, signup_date) VALUES
    ('Aarav Sharma', 'Chennai', '2024-11-10'),
    ('Diya Nair', 'Bengaluru', '2024-12-01'),
    ('Karthik Iyer', 'Chennai', '2025-01-05'),
    ('Meera Menon', 'Coimbatore', '2025-01-18'),
    ('Rohan Verma', 'Hyderabad', '2025-02-02'),
    ('Ananya Rao', 'Bengaluru', '2025-02-20');

INSERT INTO products (product_name, category, unit_price) VALUES
    ('Wireless Mouse', 'Electronics', 799.00),
    ('Mechanical Keyboard', 'Electronics', 2499.00),
    ('Desk Lamp', 'Home Office', 1299.00),
    ('Ergonomic Chair', 'Home Office', 8999.00),
    ('Notebook Pack', 'Stationery', 299.00),
    ('Fountain Pen', 'Stationery', 599.00);

INSERT INTO orders (customer_id, product_id, quantity, order_date, order_status) VALUES
    (1, 1, 2, '2025-01-12', 'Completed'),
    (1, 3, 1, '2025-01-25', 'Completed'),
    (2, 2, 1, '2025-01-28', 'Completed'),
    (2, 5, 4, '2025-02-10', 'Completed'),
    (3, 4, 1, '2025-02-15', 'Completed'),
    (3, 1, 1, '2025-02-28', 'Cancelled'),
    (4, 5, 3, '2025-03-05', 'Completed'),
    (4, 2, 1, '2025-03-19', 'Completed'),
    (5, 3, 2, '2025-04-04', 'Completed'),
    (1, 2, 1, '2025-04-14', 'Completed');

-- Query 1: Total completed spend per customer using a CTE and LEFT JOIN
WITH CustomerSpend AS (
    SELECT
        c.customer_id,
        c.customer_name,
        c.city,
        COALESCE(SUM(CASE WHEN o.order_status = 'Completed' THEN o.quantity * p.unit_price ELSE 0 END), 0) AS total_completed_spend
    FROM customers c
    LEFT JOIN orders o
        ON c.customer_id = o.customer_id
    LEFT JOIN products p
        ON o.product_id = p.product_id
    GROUP BY c.customer_id, c.customer_name, c.city
)
SELECT
    customer_id,
    customer_name,
    city,
    total_completed_spend
FROM CustomerSpend
ORDER BY total_completed_spend DESC, customer_name;

-- Query 2: Rank products by revenue within each category using ROW_NUMBER, RANK, and DENSE_RANK
WITH ProductSales AS (
    SELECT
        p.product_id,
        p.product_name,
        p.category,
        COALESCE(SUM(CASE WHEN o.order_status = 'Completed' THEN o.quantity * p.unit_price ELSE 0 END), 0) AS revenue
    FROM products p
    LEFT JOIN orders o
        ON p.product_id = o.product_id
    GROUP BY p.product_id, p.product_name, p.category
)
SELECT
    category,
    product_name,
    revenue,
    ROW_NUMBER() OVER (PARTITION BY category ORDER BY revenue DESC) AS row_num,
    RANK() OVER (PARTITION BY category ORDER BY revenue DESC) AS sales_rank,
    DENSE_RANK() OVER (PARTITION BY category ORDER BY revenue DESC) AS dense_sales_rank
FROM ProductSales
ORDER BY category, revenue DESC;

-- Query 3: Monthly revenue trend with previous/next month comparison and running total
WITH MonthlyRevenue AS (
    SELECT
        DATE_TRUNC('month', o.order_date)::DATE AS month_start,
        SUM(o.quantity * p.unit_price) AS monthly_revenue
    FROM orders o
    JOIN products p
        ON o.product_id = p.product_id
    WHERE o.order_status = 'Completed'
    GROUP BY DATE_TRUNC('month', o.order_date)
)
SELECT
    month_start,
    monthly_revenue,
    LAG(monthly_revenue) OVER (ORDER BY month_start) AS prev_month_revenue,
    LEAD(monthly_revenue) OVER (ORDER BY month_start) AS next_month_revenue,
    SUM(monthly_revenue) OVER (ORDER BY month_start) AS running_total_revenue
FROM MonthlyRevenue
ORDER BY month_start;

-- Query 4: Full outer join audit comparing active order customers and ordered products using subqueries
SELECT
    COALESCE(c.customer_name, 'No Customer') AS customer_name,
    c.city,
    COALESCE(p.product_name, 'No Product') AS product_name,
    p.category
FROM (
    SELECT DISTINCT customer_id
    FROM orders
    WHERE order_status = 'Completed'
) active_cust
FULL OUTER JOIN (
    SELECT DISTINCT product_id
    FROM orders
    WHERE order_status = 'Completed'
) sold_prod
    ON active_cust.customer_id = sold_prod.product_id
FULL OUTER JOIN customers c
    ON active_cust.customer_id = c.customer_id
FULL OUTER JOIN products p
    ON sold_prod.product_id = p.product_id
ORDER BY customer_name, product_name;

-- Query 5: Generate a continuous monthly series using a Recursive CTE and count completed orders
WITH RECURSIVE MonthSeries AS (
    SELECT DATE '2025-01-01' AS month_start
    UNION ALL
    SELECT (month_start + INTERVAL '1 month')::DATE
    FROM MonthSeries
    WHERE month_start < DATE '2025-04-01'
)
SELECT
    ms.month_start,
    COUNT(o.order_id) AS completed_orders
FROM MonthSeries ms
LEFT JOIN orders o
    ON DATE_TRUNC('month', o.order_date)::DATE = ms.month_start
    AND o.order_status = 'Completed'
GROUP BY ms.month_start
ORDER BY ms.month_start;

-- Query 6: Find completed orders whose total value exceeds the overall average order value
SELECT
    o.order_id,
    c.customer_name,
    p.product_name,
    (o.quantity * p.unit_price) AS order_amount
FROM orders o
INNER JOIN customers c
    ON o.customer_id = c.customer_id
INNER JOIN products p
    ON o.product_id = p.product_id
WHERE o.order_status = 'Completed'
  AND (o.quantity * p.unit_price) > (
      SELECT AVG(o2.quantity * p2.unit_price)
      FROM orders o2
      INNER JOIN products p2
          ON o2.product_id = p2.product_id
      WHERE o2.order_status = 'Completed'
  )
ORDER BY order_amount DESC;

-- Query 7: Identify the top-spending customer in each city using a multi-step CTE and DENSE_RANK
WITH CustomerCitySpend AS (
    SELECT
        c.customer_id,
        c.customer_name,
        c.city,
        COALESCE(SUM(CASE WHEN o.order_status = 'Completed' THEN o.quantity * p.unit_price ELSE 0 END), 0) AS total_spent
    FROM customers c
    LEFT JOIN orders o
        ON c.customer_id = o.customer_id
    LEFT JOIN products p
        ON o.product_id = p.product_id
    GROUP BY c.customer_id, c.customer_name, c.city
),
RankedCityCustomers AS (
    SELECT
        customer_id,
        customer_name,
        city,
        total_spent,
        DENSE_RANK() OVER (PARTITION BY city ORDER BY total_spent DESC) AS city_rank
    FROM CustomerCitySpend
)
SELECT
    city,
    customer_name,
    customer_id,
    total_spent
FROM RankedCityCustomers
WHERE city_rank = 1
ORDER BY city, customer_name;

-- Query 8: Calculate days between consecutive completed orders per customer using LAG and ROW_NUMBER
WITH CustomerOrderSequence AS (
    SELECT
        o.customer_id,
        c.customer_name,
        o.order_id,
        o.order_date,
        ROW_NUMBER() OVER (PARTITION BY o.customer_id ORDER BY o.order_date, o.order_id) AS order_seq,
        LAG(o.order_date) OVER (PARTITION BY o.customer_id ORDER BY o.order_date, o.order_id) AS prev_order_date
    FROM orders o
    INNER JOIN customers c
        ON o.customer_id = c.customer_id
    WHERE o.order_status = 'Completed'
)
SELECT
    customer_id,
    customer_name,
    order_seq,
    order_id,
    order_date,
    prev_order_date,
    (order_date - prev_order_date) AS days_since_prev_order
FROM CustomerOrderSequence
ORDER BY customer_id, order_seq;

-- Query 9: Calculate each product's percentage contribution to its category's completed revenue
WITH ProductCategoryRev AS (
    SELECT
        p.product_id,
        p.product_name,
        p.category,
        COALESCE(SUM(CASE WHEN o.order_status = 'Completed' THEN o.quantity * p.unit_price ELSE 0 END), 0) AS product_revenue
    FROM products p
    LEFT JOIN orders o
        ON p.product_id = o.product_id
    GROUP BY p.product_id, p.product_name, p.category
)
SELECT
    category,
    product_name,
    product_revenue,
    SUM(product_revenue) OVER (PARTITION BY category) AS category_total_revenue,
    ROUND(
        (product_revenue / NULLIF(SUM(product_revenue) OVER (PARTITION BY category), 0)) * 100,
        2
    ) AS pct_of_category_revenue
FROM ProductCategoryRev
ORDER BY category, pct_of_category_revenue DESC, product_name;

-- Query 10: Identify customers with zero completed orders and products never sold in completed orders
WITH CompletedCustomerIds AS (
    SELECT DISTINCT customer_id
    FROM orders
    WHERE order_status = 'Completed'
),
CompletedProductIds AS (
    SELECT DISTINCT product_id
    FROM orders
    WHERE order_status = 'Completed'
)
SELECT
    'Customer' AS entity_type,
    c.customer_id AS entity_id,
    c.customer_name AS entity_name,
    c.city AS extra_info
FROM customers c
LEFT JOIN CompletedCustomerIds cci
    ON c.customer_id = cci.customer_id
WHERE cci.customer_id IS NULL

UNION ALL

SELECT
    'Product' AS entity_type,
    p.product_id AS entity_id,
    p.product_name AS entity_name,
    p.category AS extra_info
FROM products p
LEFT JOIN CompletedProductIds cpi
    ON p.product_id = cpi.product_id
WHERE cpi.product_id IS NULL
ORDER BY entity_type, entity_id;