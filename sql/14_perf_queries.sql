-- Phase 3 | Queries used for EXPLAIN ANALYZE. Run once after 12_indexes_before.sql and once after 13_indexes_after.sql.
-- Compare "Execution Time" and the cost=... numbers on the first plan line.

-- @query Q1 Requests by month and borough, last 90 days of data
EXPLAIN (ANALYZE, BUFFERS)
SELECT d.year, d.month_num, l.borough, count(*) AS requests, round(avg(f.resolution_hours), 1) AS avg_hours
FROM project_dw.fact_service_request f
JOIN project_dw.dim_date d     ON d.date_key = f.created_date_key
JOIN project_dw.dim_location l ON l.location_key = f.location_key
WHERE f.created_date_key >= (SELECT to_char(max(created_ts) - interval '90 days', 'YYYYMMDD')::int
                             FROM project_staging.stg_service_request)
GROUP BY d.year, d.month_num, l.borough;

-- @query Q2 Open backlog of the most common complaint type, by borough
EXPLAIN (ANALYZE, BUFFERS)
SELECT l.borough, count(*) AS open_requests
FROM project_dw.fact_service_request f
JOIN project_dw.dim_complaint_type c ON c.complaint_type_key = f.complaint_type_key
JOIN project_dw.dim_location l       ON l.location_key = f.location_key
WHERE f.is_closed = false
  AND c.complaint_type = (SELECT complaint_type FROM project_reporting.vw_top_complaint_types LIMIT 1)
GROUP BY l.borough;

-- @query Q3 All requests in the busiest ZIP code, by complaint type
EXPLAIN (ANALYZE, BUFFERS)
SELECT c.complaint_type, count(*) AS requests, round(avg(f.resolution_hours), 1) AS avg_hours
FROM project_dw.fact_service_request f
JOIN project_dw.dim_location l       ON l.location_key = f.location_key
JOIN project_dw.dim_complaint_type c ON c.complaint_type_key = f.complaint_type_key
WHERE l.zip = (SELECT zip FROM project_reporting.vw_zip_request_density ORDER BY requests DESC LIMIT 1)
GROUP BY c.complaint_type ORDER BY requests DESC;
