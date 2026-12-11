-- Difficulty: HARD
-- Incremental monthly supplier scorecard: late-delivery rate and revenue,
-- upserted with MERGE so re-running a month does not create duplicates.
-- Translation challenges: parameters, variables, date arithmetic (EOMONTH),
-- integer vs decimal division, NULLIF, MERGE (update + insert), idempotency.

CREATE PROCEDURE dbo.usp_merge_supplier_scorecard
    @run_month DATE            -- any date inside the month to process
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @month_start DATE = DATEFROMPARTS(YEAR(@run_month), MONTH(@run_month), 1);
    DECLARE @month_end   DATE = EOMONTH(@run_month);

    ;WITH deliveries AS (
        SELECT
            l.l_suppkey,
            l.l_extendedprice * (1 - l.l_discount)                          AS net_revenue,
            CASE WHEN l.l_receiptdate > l.l_commitdate THEN 1 ELSE 0 END    AS is_late
        FROM dbo.lineitem l
        WHERE l.l_shipdate BETWEEN @month_start AND @month_end
    ),
    monthly AS (
        SELECT
            d.l_suppkey                                                    AS suppkey,
            @month_start                                                   AS score_month,
            COUNT(*)                                                       AS line_count,
            SUM(d.is_late)                                                 AS late_count,
            CAST(SUM(d.is_late) AS DECIMAL(10,4))
                / NULLIF(COUNT(*), 0)                                      AS late_rate,
            ROUND(SUM(d.net_revenue), 2)                                   AS revenue
        FROM deliveries d
        GROUP BY d.l_suppkey
    )
    MERGE dbo.supplier_scorecard AS tgt
    USING (
        SELECT m.*, s.s_name AS supplier_name
        FROM monthly m
        JOIN dbo.supplier s ON s.s_suppkey = m.suppkey
    ) AS src
       ON tgt.suppkey = src.suppkey
      AND tgt.score_month = src.score_month
    WHEN MATCHED THEN UPDATE SET
        tgt.supplier_name = src.supplier_name,
        tgt.line_count    = src.line_count,
        tgt.late_count    = src.late_count,
        tgt.late_rate     = src.late_rate,
        tgt.revenue       = src.revenue,
        tgt.updated_at    = SYSUTCDATETIME()
    WHEN NOT MATCHED BY TARGET THEN INSERT
        (suppkey, supplier_name, score_month, line_count, late_count, late_rate, revenue, updated_at)
        VALUES
        (src.suppkey, src.supplier_name, src.score_month, src.line_count,
         src.late_count, src.late_rate, src.revenue, SYSUTCDATETIME());
END;
