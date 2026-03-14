
-- ============================================
-- SQL Assignment — Advanced Queries
-- Name: Om Shinde
-- ============================================


-- =====================================================
-- PART A — Concept Application
-- =====================================================

-- 1. Running Total (Cumulative revenue per category ordered by date)

SELECT
    order_date,
    category,
    SUM(revenue) AS daily_revenue,
    SUM(SUM(revenue)) OVER (
        PARTITION BY category
        ORDER BY order_date
    ) AS running_total
FROM orders
GROUP BY order_date, category
ORDER BY category, order_date;


-- -----------------------------------------------------
-- 2. Top-3 customers by revenue per city using ROW_NUMBER()

SELECT *
FROM (
    SELECT
        city,
        customer_id,
        SUM(revenue) AS total_revenue,
        ROW_NUMBER() OVER (
            PARTITION BY city
            ORDER BY SUM(revenue) DESC
        ) AS rn
    FROM orders
    GROUP BY city, customer_id
) ranked
WHERE rn <= 3;


-- -----------------------------------------------------
-- 3. Month-over-Month revenue growth using LAG()

WITH monthly_rev AS (
    SELECT
        DATE_TRUNC('month', order_date) AS month,
        SUM(revenue) AS revenue
    FROM orders
    GROUP BY month
)
SELECT
    month,
    revenue,
    LAG(revenue) OVER (ORDER BY month) AS prev_month_revenue,

    ROUND(
        (revenue - LAG(revenue) OVER (ORDER BY month)) * 100.0
        / LAG(revenue) OVER (ORDER BY month),
        2
    ) AS growth_percent,

    CASE
        WHEN (
            (revenue - LAG(revenue) OVER (ORDER BY month))
            / LAG(revenue) OVER (ORDER BY month)
        ) < -0.05
        THEN 'ALERT'
        ELSE 'OK'
    END AS flag

FROM monthly_rev;


-- -----------------------------------------------------
-- 4. Multi-CTE example:
-- Departments where all employees earn above company average

WITH company_avg AS (
    SELECT AVG(salary) AS avg_salary
    FROM employees
),
dept_min_salary AS (
    SELECT
        department,
        MIN(salary) AS min_salary
    FROM employees
    GROUP BY department
)
SELECT department
FROM dept_min_salary d
CROSS JOIN company_avg c
WHERE d.min_salary > c.avg_salary;


-- -----------------------------------------------------
-- 5. 2nd highest salary per department WITHOUT window functions
-- using correlated subquery

SELECT e.department, e.salary
FROM employees e
WHERE 2 = (
    SELECT COUNT(DISTINCT e2.salary)
    FROM employees e2
    WHERE e2.department = e.department
    AND e2.salary >= e.salary
);


-- =====================================================
-- PART B — Stretch Problem
-- Recursive CTE
-- =====================================================


-- 1. Generate numbers from 1 to 100 using recursive CTE

WITH RECURSIVE numbers AS (
    SELECT 1 AS n

    UNION ALL

    SELECT n + 1
    FROM numbers
    WHERE n < 100
)
SELECT *
FROM numbers;


-- -----------------------------------------------------
-- 2. Fill missing dates in sparse time series

WITH RECURSIVE dates AS (

    SELECT MIN(order_date) AS d
    FROM orders

    UNION ALL

    SELECT d + INTERVAL '1 day'
    FROM dates
    WHERE d < (SELECT MAX(order_date) FROM orders)

),

daily_revenue AS (
    SELECT
        order_date,
        SUM(revenue) AS revenue
    FROM orders
    GROUP BY order_date
)

SELECT
    dates.d AS date,
    COALESCE(daily_revenue.revenue, 0) AS revenue
FROM dates
LEFT JOIN daily_revenue
ON dates.d = daily_revenue.order_date
ORDER BY date;

