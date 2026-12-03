-- Phase 3 | Query optimization, BEFORE state: remove every non-key index on the fact table
DROP INDEX IF EXISTS project_dw.fact_service_request_created_date_key_idx;
DROP INDEX IF EXISTS project_dw.fact_service_request_agency_key_idx;
DROP INDEX IF EXISTS project_dw.fact_service_request_complaint_type_key_idx;
DROP INDEX IF EXISTS project_dw.fact_service_request_location_key_idx;
DROP INDEX IF EXISTS project_dw.idx_fact_created_date;
DROP INDEX IF EXISTS project_dw.idx_fact_location;
DROP INDEX IF EXISTS project_dw.idx_fact_agency;
DROP INDEX IF EXISTS project_dw.idx_fact_open_complaint;
DROP INDEX IF EXISTS project_dw.idx_dim_location_borough;
ANALYZE project_dw.fact_service_request;
