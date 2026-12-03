-- Phase 3 | OLAP queries: ROLLUP, CUBE, GROUPING SETS (GROUPING() flags identify subtotal rows)

-- O1. ROLLUP  Borough -> Agency -> Complaint type  (detail, agency subtotal, borough total, grand total)
--     limited to the 5 biggest complaint types and known boroughs to keep the output readable
SELECT CASE GROUPING(l.borough, a.agency_code, c.complaint_type)
            WHEN 0 THEN 'Complaint type' WHEN 1 THEN 'Agency total'
            WHEN 3 THEN 'Borough total'  WHEN 7 THEN 'GRAND TOTAL' END AS level,
       l.borough, a.agency_code, c.complaint_type,
       count(*) AS requests, round(avg(f.resolution_hours), 1) AS avg_resolution_hours
FROM project_dw.fact_service_request f
JOIN project_dw.dim_location l       ON l.location_key = f.location_key
JOIN project_dw.dim_agency a         ON a.agency_key = f.agency_key
JOIN project_dw.dim_complaint_type c ON c.complaint_type_key = f.complaint_type_key
WHERE l.borough <> 'Unknown'
  AND c.complaint_type IN (SELECT complaint_type FROM project_reporting.vw_top_complaint_types LIMIT 5)
GROUP BY ROLLUP (l.borough, a.agency_code, c.complaint_type)
ORDER BY l.borough NULLS LAST, a.agency_code NULLS LAST, c.complaint_type NULLS LAST;

-- O2. ROLLUP  Year -> Quarter -> Month  (time hierarchy)
SELECT CASE GROUPING(d.year, d.quarter, d.month_num)
            WHEN 0 THEN 'Month' WHEN 1 THEN 'Quarter total' WHEN 3 THEN 'Year total' WHEN 7 THEN 'GRAND TOTAL' END AS level,
       d.year, d.quarter, d.month_num, count(*) AS requests,
       round(avg(f.resolution_hours), 1) AS avg_resolution_hours
FROM project_dw.fact_service_request f
JOIN project_dw.dim_date d ON d.date_key = f.created_date_key
GROUP BY ROLLUP (d.year, d.quarter, d.month_num)
ORDER BY d.year NULLS LAST, d.quarter NULLS LAST, d.month_num NULLS LAST;

-- O3. CUBE  Borough x Status  (every combination of subtotals)
SELECT CASE GROUPING(l.borough, s.status)
            WHEN 0 THEN 'Borough x Status' WHEN 1 THEN 'Borough total (all statuses)'
            WHEN 2 THEN 'Status total (all boroughs)' WHEN 3 THEN 'GRAND TOTAL' END AS level,
       l.borough, s.status, count(*) AS requests
FROM project_dw.fact_service_request f
JOIN project_dw.dim_location l ON l.location_key = f.location_key
JOIN project_dw.dim_status s   ON s.status_key = f.status_key
GROUP BY CUBE (l.borough, s.status)
ORDER BY l.borough NULLS LAST, s.status NULLS LAST;

-- O4. CUBE  Borough x Weekend/Weekday
SELECT CASE GROUPING(l.borough, d.is_weekend)
            WHEN 0 THEN 'Borough x Day type' WHEN 1 THEN 'Borough total'
            WHEN 2 THEN 'Day-type total' WHEN 3 THEN 'GRAND TOTAL' END AS level,
       l.borough,
       CASE WHEN GROUPING(d.is_weekend) = 1 THEN NULL WHEN d.is_weekend THEN 'Weekend' ELSE 'Weekday' END AS day_type,
       count(*) AS requests, round(avg(f.resolution_hours), 1) AS avg_resolution_hours
FROM project_dw.fact_service_request f
JOIN project_dw.dim_location l ON l.location_key = f.location_key
JOIN project_dw.dim_date d     ON d.date_key = f.created_date_key
GROUP BY CUBE (l.borough, d.is_weekend)
ORDER BY l.borough NULLS LAST, day_type NULLS LAST;

-- O5. GROUPING SETS  (borough), (agency), (year) and the grand total in one pass
SELECT l.borough, a.agency_code, d.year, count(*) AS requests
FROM project_dw.fact_service_request f
JOIN project_dw.dim_location l ON l.location_key = f.location_key
JOIN project_dw.dim_agency a   ON a.agency_key = f.agency_key
JOIN project_dw.dim_date d     ON d.date_key = f.created_date_key
GROUP BY GROUPING SETS ((l.borough), (a.agency_code), (d.year), ())
ORDER BY GROUPING(l.borough, a.agency_code, d.year), l.borough, a.agency_code, d.year;
