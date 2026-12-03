-- Phase 3 | Reporting views (used by the Power BI dashboard)
-- vw_monthly_requests      = vw_monthly_sales        (monthly trend + growth)
-- vw_location_analysis     = vw_customer_analysis    
-- vw_complaint_performance = vw_product_performance  (complaint type performance)

CREATE OR REPLACE VIEW project_reporting.vw_monthly_requests AS
WITH monthly AS (
    SELECT d.year, d.month_num, d.month_name, make_date(d.year, d.month_num, 1) AS month_start,
           count(*) AS requests,
           count(*) FILTER (WHERE f.is_closed) AS closed_requests,
           round(avg(f.resolution_hours), 1) AS avg_resolution_hours
    FROM project_dw.fact_service_request f
    JOIN project_dw.dim_date d ON d.date_key = f.created_date_key
    GROUP BY d.year, d.month_num, d.month_name
)
SELECT month_start, year, month_num, month_name, requests, closed_requests, avg_resolution_hours,
       LAG(requests) OVER (ORDER BY month_start) AS prev_month_requests,
       round(100.0 * (requests - LAG(requests) OVER (ORDER BY month_start))
             / NULLIF(LAG(requests) OVER (ORDER BY month_start), 0), 2) AS mom_growth_pct,
       round(AVG(requests) OVER (ORDER BY month_start ROWS BETWEEN 2 PRECEDING AND CURRENT ROW), 0) AS moving_avg_3m
FROM monthly;

CREATE OR REPLACE VIEW project_reporting.vw_location_analysis AS
WITH z AS (
    SELECT l.zip, l.borough, count(*) AS requests,
           count(*) FILTER (WHERE f.is_closed) AS closed_requests,
           round(avg(f.resolution_hours), 1) AS avg_resolution_hours,
           max(l.total_res_units) AS residential_units
    FROM project_dw.fact_service_request f
    JOIN project_dw.dim_location l ON l.location_key = f.location_key
    WHERE l.zip <> 'Unknown'
    GROUP BY l.zip, l.borough
)
SELECT zip, borough, requests, closed_requests,
       round(100.0 * closed_requests / requests, 1) AS closure_rate_pct,
       avg_resolution_hours, residential_units,
       round(1000.0 * requests / NULLIF(residential_units, 0), 2) AS requests_per_1000_units,
       NTILE(4) OVER (ORDER BY requests DESC) AS demand_quartile,
       CASE NTILE(4) OVER (ORDER BY requests DESC)
            WHEN 1 THEN 'High demand' WHEN 2 THEN 'Medium-high'
            WHEN 3 THEN 'Medium-low'  ELSE 'Low demand' END AS demand_segment
FROM z;

CREATE OR REPLACE VIEW project_reporting.vw_complaint_performance AS
SELECT c.complaint_type, count(*) AS requests,
       round(100.0 * count(*) / SUM(count(*)) OVER (), 2) AS pct_of_total,
       count(*) FILTER (WHERE NOT f.is_closed) AS open_requests,
       round(100.0 * count(*) FILTER (WHERE f.is_closed) / count(*), 1) AS closure_rate_pct,
       round(avg(f.resolution_hours), 1) AS avg_resolution_hours,
       RANK() OVER (ORDER BY count(*) DESC) AS volume_rank
FROM project_dw.fact_service_request f
JOIN project_dw.dim_complaint_type c ON c.complaint_type_key = f.complaint_type_key
GROUP BY c.complaint_type;

CREATE OR REPLACE VIEW project_reporting.vw_executive_kpi AS
SELECT count(*) AS total_requests,
       count(*) FILTER (WHERE is_closed) AS closed_requests,
       round(100.0 * count(*) FILTER (WHERE is_closed) / count(*), 2) AS closure_rate_pct,
       round(avg(resolution_hours), 1) AS avg_resolution_hours,
       (SELECT count(DISTINCT zip) FROM project_dw.dim_location WHERE zip <> 'Unknown') AS distinct_zip_codes
FROM project_dw.fact_service_request;

-- flat, denormalised view for Power BI maps / quick imports
CREATE OR REPLACE VIEW project_reporting.vw_powerbi_requests AS
SELECT f.request_key, f.unique_key, d.full_date, d.year, d.quarter, d.month_num, d.month_name,
       d.day_name, d.is_weekend, a.agency_code, a.agency_name, c.complaint_type, c.descriptor,
       l.borough, l.city, l.zip, s.status, f.resolution_hours, f.is_closed, f.latitude, f.longitude
FROM project_dw.fact_service_request f
JOIN project_dw.dim_date d           ON d.date_key = f.created_date_key
JOIN project_dw.dim_agency a         ON a.agency_key = f.agency_key
JOIN project_dw.dim_complaint_type c ON c.complaint_type_key = f.complaint_type_key
JOIN project_dw.dim_location l       ON l.location_key = f.location_key
JOIN project_dw.dim_status s         ON s.status_key = f.status_key;

SELECT 'vw_monthly_requests' AS view_name, count(*) AS rows FROM project_reporting.vw_monthly_requests
UNION ALL SELECT 'vw_location_analysis', count(*) FROM project_reporting.vw_location_analysis
UNION ALL SELECT 'vw_complaint_performance', count(*) FROM project_reporting.vw_complaint_performance
UNION ALL SELECT 'vw_executive_kpi', count(*) FROM project_reporting.vw_executive_kpi
UNION ALL SELECT 'vw_powerbi_requests', count(*) FROM project_reporting.vw_powerbi_requests;
