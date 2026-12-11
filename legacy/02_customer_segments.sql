-- Difficulty: MEDIUM
-- Classifies customers by 1997 spend and ranks them within their nation.
-- Translation challenges: #temp table, CASE, window function, TOP + ORDER BY,
-- DATEADD / YEAR(), LEFT JOIN with ISNULL for customers with no orders.

CREATE PROCEDURE dbo.usp_build_customer_segments
AS
BEGIN
    SET NOCOUNT ON;

    IF OBJECT_ID('tempdb..#spend') IS NOT NULL DROP TABLE #spend;

    SELECT
        o.o_custkey              AS custkey,
        SUM(o.o_totalprice)      AS spend_1997,
        COUNT(*)                 AS orders_1997,
        MAX(o.o_orderdate)       AS last_order_date
    INTO #spend
    FROM dbo.orders o
    WHERE YEAR(o.o_orderdate) = 1997
    GROUP BY o.o_custkey;

    TRUNCATE TABLE dbo.customer_segments;

    INSERT INTO dbo.customer_segments
        (custkey, customer_name, nation, spend_1997, orders_1997,
         days_since_last_order, segment, rank_in_nation)
    SELECT
        c.c_custkey,
        c.c_name,
        n.n_name,
        ISNULL(s.spend_1997, 0),
        ISNULL(s.orders_1997, 0),
        DATEDIFF(DAY, s.last_order_date, '1998-01-01'),
        CASE
            WHEN ISNULL(s.spend_1997, 0) >= 1000000 THEN 'PLATINUM'
            WHEN ISNULL(s.spend_1997, 0) >=  500000 THEN 'GOLD'
            WHEN ISNULL(s.spend_1997, 0) >        0 THEN 'SILVER'
            ELSE 'INACTIVE'
        END,
        DENSE_RANK() OVER (PARTITION BY n.n_name
                           ORDER BY ISNULL(s.spend_1997, 0) DESC)
    FROM dbo.customer c
    JOIN dbo.nation   n ON n.n_nationkey = c.c_nationkey
    LEFT JOIN #spend  s ON s.custkey     = c.c_custkey;

    DROP TABLE #spend;
END;
