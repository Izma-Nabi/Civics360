-- Phase 3 | Analytical SQL (aggregations, window functions). Run in psql/pgAdmin; results print to the console.
-- customer = location (ZIP), product = complaint type, resolution_hours = service-time measure.

-- Q1. Monthly requests with month-over-month growth and 3-month moving average
WITH monthly AS (
    SELECT make_date(d.year, d.month_num, 1) AS month_start,
           count(*) AS requests,
           round(avg(f.resolution_hours), 1) AS avg_resolution_hours
    FROM project_dw.fact_service_request f
    JOIN project_dw.dim_date d ON d.date_key = f.created_date_key
    GROUP BY 1
)
SELECT month_start, requests, avg_resolution_hours,
       LAG(requests) OVER w AS prev_month_requests,
       round(100.0 * (requests - LAG(requests) OVER w) / NULLIF(LAG(requests) OVER w, 0), 2) AS growth_pct,
       round(AVG(requests) OVER (ORDER BY month_start ROWS BETWEEN 2 PRECEDING AND CURRENT ROW), 0) AS moving_avg_3m
FROM monthly
WINDOW w AS (ORDER BY month_start)
ORDER BY month_start;

-- Q2. Executive KPIs (COUNT, SUM, AVG, median)
SELECT count(*)                                                        AS total_requests,
       count(*) FILTER (WHERE f.is_closed)                             AS closed_requests,
       round(100.0 * count(*) FILTER (WHERE f.is_closed) / count(*), 2) AS closure_rate_pct,
       round(avg(f.resolution_hours), 1)                               AS avg_resolution_hours,
       round((percentile_cont(0.5) WITHIN GROUP (ORDER BY f.resolution_hours))::numeric, 1) AS median_resolution_hours,
       count(DISTINCT l.zip) FILTER (WHERE l.zip <> 'Unknown')         AS distinct_zip_codes,
       count(DISTINCT f.agency_key)                                    AS agencies
FROM project_dw.fact_service_request f
JOIN project_dw.dim_location l ON l.location_key = f.location_key;

-- Q3. Top 15 complaint types with share and cumulative share (Pareto)
SELECT complaint_type, requests, pct_of_total,
       round(SUM(pct_of_total) OVER (ORDER BY requests DESC ROWS UNBOUNDED PRECEDING), 2) AS cumulative_pct
FROM (
    SELECT c.complaint_type, count(*) AS requests,
           round(100.0 * count(*) / SUM(count(*)) OVER (), 2) AS pct_of_total
    FROM project_dw.fact_service_request f
    JOIN project_dw.dim_complaint_type c ON c.complaint_type_key = f.complaint_type_key
    GROUP BY c.complaint_type
) t
ORDER BY requests DESC LIMIT 15;

-- Q4. Borough comparison with ranking
SELECT l.borough, count(*) AS requests,
       round(100.0 * count(*) / SUM(count(*)) OVER (), 2) AS pct_of_total,
       round(avg(f.resolution_hours), 1) AS avg_resolution_hours,
       round(100.0 * count(*) FILTER (WHERE f.is_closed) / count(*), 1) AS closure_rate_pct,
       RANK() OVER (ORDER BY count(*) DESC) AS volume_rank,
       RANK() OVER (ORDER BY avg(f.resolution_hours) DESC NULLS LAST) AS slowest_rank
FROM project_dw.fact_service_request f
JOIN project_dw.dim_location l ON l.location_key = f.location_key
GROUP BY l.borough ORDER BY requests DESC;

-- Q5. Agency performance (agencies with at least 100 requests), ranked by average resolution time
SELECT a.agency_code, a.agency_name, count(*) AS requests,
       round(avg(f.resolution_hours), 1) AS avg_resolution_hours,
       round(100.0 * count(*) FILTER (WHERE f.is_closed) / count(*), 1) AS closure_rate_pct,
       RANK() OVER (ORDER BY avg(f.resolution_hours) DESC NULLS LAST) AS slowest_rank
FROM project_dw.fact_service_request f
JOIN project_dw.dim_agency a ON a.agency_key = f.agency_key
GROUP BY a.agency_code, a.agency_name
HAVING count(*) >= 100
ORDER BY slowest_rank;

-- Q6. Weekday pattern
SELECT d.day_of_week, d.day_name, d.is_weekend, count(*) AS requests,
       round(avg(f.resolution_hours), 1) AS avg_resolution_hours
FROM project_dw.fact_service_request f
JOIN project_dw.dim_date d ON d.date_key = f.created_date_key
GROUP BY d.day_of_week, d.day_name, d.is_weekend ORDER BY d.day_of_week;

-- Q7. Top 3 complaint types in every borough (ROW_NUMBER over partition)
SELECT borough, rn AS rank_in_borough, complaint_type, requests
FROM (
    SELECT l.borough, c.complaint_type, count(*) AS requests,
           ROW_NUMBER() OVER (PARTITION BY l.borough ORDER BY count(*) DESC) AS rn
    FROM project_dw.fact_service_request f
    JOIN project_dw.dim_location l ON l.location_key = f.location_key
    JOIN project_dw.dim_complaint_type c ON c.complaint_type_key = f.complaint_type_key
    GROUP BY l.borough, c.complaint_type
) t
WHERE rn <= 3 ORDER BY borough, rn;

-- Q8. Location (ZIP) segmentation into demand quartiles (customer segmentation equivalent)
WITH zip_totals AS (
    SELECT l.zip, count(*) AS requests, round(avg(f.resolution_hours), 1) AS avg_hours
    FROM project_dw.fact_service_request f
    JOIN project_dw.dim_location l ON l.location_key = f.location_key
    WHERE l.zip <> 'Unknown'
    GROUP BY l.zip
), seg AS (
    SELECT *, NTILE(4) OVER (ORDER BY requests DESC) AS quartile FROM zip_totals
)
SELECT CASE quartile WHEN 1 THEN '1 - High demand' WHEN 2 THEN '2 - Medium-high'
                     WHEN 3 THEN '3 - Medium-low' ELSE '4 - Low demand' END AS segment,
       count(*) AS zip_codes, sum(requests) AS requests,
       round(100.0 * sum(requests) / SUM(sum(requests)) OVER (), 2) AS pct_of_requests,
       round(avg(avg_hours), 1) AS avg_resolution_hours
FROM seg GROUP BY quartile ORDER BY quartile;

-- Q9. Open backlog: top 10 complaint types still open
SELECT c.complaint_type, count(*) AS open_requests,
       round(100.0 * count(*) / SUM(count(*)) OVER (), 2) AS pct_of_backlog
FROM project_dw.fact_service_request f
JOIN project_dw.dim_complaint_type c ON c.complaint_type_key = f.complaint_type_key
WHERE NOT f.is_closed
GROUP BY c.complaint_type ORDER BY open_requests DESC LIMIT 10;

-- Q10. Resolution-time distribution
SELECT CASE WHEN resolution_hours <= 24   THEN '1) within 1 day'
            WHEN resolution_hours <= 72   THEN '2) 1-3 days'
            WHEN resolution_hours <= 168  THEN '3) 3-7 days'
            WHEN resolution_hours <= 720  THEN '4) 7-30 days'
            ELSE '5) over 30 days' END AS resolution_bucket,
       count(*) AS requests,
       round(100.0 * count(*) / SUM(count(*)) OVER (), 2) AS pct
FROM project_dw.fact_service_request
WHERE resolution_hours IS NOT NULL
GROUP BY 1 ORDER BY 1;
