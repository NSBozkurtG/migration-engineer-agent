-- Difficulty: EASY
-- Daily revenue per order priority, full reload.
-- Translation challenges: TRUNCATE + INSERT, ISNULL, CAST to DATE, rounding.

CREATE PROCEDURE dbo.usp_load_daily_revenue
AS
BEGIN
    SET NOCOUNT ON;

    TRUNCATE TABLE dbo.daily_revenue;

    INSERT INTO dbo.daily_revenue (order_date, order_priority, order_count, revenue)
    SELECT
        CAST(o.o_orderdate AS DATE)                                   AS order_date,
        ISNULL(o.o_orderpriority, 'UNKNOWN')                          AS order_priority,
        COUNT(DISTINCT o.o_orderkey)                                  AS order_count,
        ROUND(SUM(l.l_extendedprice * (1 - l.l_discount)), 2)         AS revenue
    FROM dbo.orders   o
    JOIN dbo.lineitem l ON l.l_orderkey = o.o_orderkey
    WHERE o.o_orderdate >= '1995-01-01'
      AND o.o_orderdate <  '1996-01-01'
    GROUP BY CAST(o.o_orderdate AS DATE), ISNULL(o.o_orderpriority, 'UNKNOWN');
END;
