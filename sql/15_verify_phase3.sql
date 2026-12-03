-- Phase 3 | verification (all rows should say PASS)
SELECT view_name, row_count, CASE WHEN row_count > 0 THEN 'PASS' ELSE 'FAIL' END AS status
FROM (SELECT 'vw_monthly_requests' AS view_name, count(*) AS row_count FROM project_reporting.vw_monthly_requests
      UNION ALL SELECT 'vw_location_analysis', count(*) FROM project_reporting.vw_location_analysis
      UNION ALL SELECT 'vw_complaint_performance', count(*) FROM project_reporting.vw_complaint_performance
      UNION ALL SELECT 'vw_executive_kpi', count(*) FROM project_reporting.vw_executive_kpi
      UNION ALL SELECT 'vw_powerbi_requests', count(*) FROM project_reporting.vw_powerbi_requests) t;

SELECT 'ROLLUP grand total = fact rows' AS check_name,
       (SELECT sum(requests) FROM (SELECT count(*) AS requests FROM project_dw.fact_service_request f
                                    JOIN project_dw.dim_date d ON d.date_key = f.created_date_key
                                    GROUP BY ROLLUP (d.year) HAVING GROUPING(d.year) = 1) x) AS rollup_total,
       (SELECT count(*) FROM project_dw.fact_service_request) AS fact_rows,
       CASE WHEN (SELECT sum(requests) FROM (SELECT count(*) AS requests FROM project_dw.fact_service_request f
                                              JOIN project_dw.dim_date d ON d.date_key = f.created_date_key
                                              GROUP BY ROLLUP (d.year) HAVING GROUPING(d.year) = 1) x)
                 = (SELECT count(*) FROM project_dw.fact_service_request) THEN 'PASS' ELSE 'FAIL' END AS status;

SELECT 'Monthly view total = fact rows' AS check_name,
       (SELECT sum(requests) FROM project_reporting.vw_monthly_requests) AS view_total,
       (SELECT count(*) FROM project_dw.fact_service_request) AS fact_rows,
       CASE WHEN (SELECT sum(requests) FROM project_reporting.vw_monthly_requests)
                 = (SELECT count(*) FROM project_dw.fact_service_request) THEN 'PASS' ELSE 'FAIL' END AS status;

SELECT indexname, 'PASS' AS status FROM pg_indexes
WHERE schemaname = 'project_dw' AND indexname LIKE 'idx_%' ORDER BY indexname;
