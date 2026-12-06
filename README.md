# PostgreSQL Analytical SQL Internship Task

## Overview
This repository contains a PostgreSQL relational schema (`customers`, `products`, `orders`), sample dataset, and 10 analytical SQL queries designed to generate business insights around customer spending, product rankings, revenue trends, retention gaps, and data audits.

## Database Schema
- **`customers`**: `customer_id` (PK), `customer_name`, `city`, `signup_date`
- **`products`**: `product_id` (PK), `product_name`, `category`, `unit_price`
- **`orders`**: `order_id` (PK), `customer_id` (FK), `product_id` (FK), `quantity`, `order_date`, `order_status`

## Analytical Queries Included (`analytical_queries.sql`)
1. **Total Completed Spend per Customer** — CTE + `LEFT JOIN` + conditional aggregation
2. **Product Revenue Ranking by Category** — `ROW_NUMBER()`, `RANK()`, and `DENSE_RANK()`
3. **Monthly Revenue Trend & Running Total** — `LAG()`, `LEAD()`, and cumulative `SUM()`
4. **Active Customers & Ordered Products Audit** — `FULL OUTER JOIN` + subqueries
5. **Monthly Calendar & Order Coverage** — `WITH RECURSIVE` + `LEFT JOIN`
6. **Above-Average Value Orders** — Scalar subquery + `INNER JOIN`
7. **Top Spender in Each City** — Multi-step CTE + `DENSE_RANK()`
8. **Days Between Consecutive Customer Orders** — `LAG()` + `ROW_NUMBER()`
9. **Product Revenue Share Within Category** — Window `SUM()` percentage calculation
10. **Customers Without Completed Orders & Unsold Products** — CTEs + anti-join (`LEFT JOIN ... IS NULL`) + `UNION ALL`

## Deliverable
- `analytical_queries.sql`: Complete script containing DDL (`CREATE TABLE`), DML (`INSERT INTO`), and all 10 analytical queries.
