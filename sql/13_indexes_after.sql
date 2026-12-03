-- Phase 3 | Query optimization, AFTER state: CREATE INDEX statements
CREATE INDEX IF NOT EXISTS idx_fact_created_date   ON project_dw.fact_service_request (created_date_key);
CREATE INDEX IF NOT EXISTS idx_fact_location       ON project_dw.fact_service_request (location_key);
CREATE INDEX IF NOT EXISTS idx_fact_agency         ON project_dw.fact_service_request (agency_key);
-- partial index: only open requests, keyed by complaint type (backlog queries)
CREATE INDEX IF NOT EXISTS idx_fact_open_complaint ON project_dw.fact_service_request (complaint_type_key) WHERE is_closed = false;
CREATE INDEX IF NOT EXISTS idx_dim_location_borough ON project_dw.dim_location (borough);
ANALYZE project_dw.fact_service_request;
ANALYZE project_dw.dim_location;
