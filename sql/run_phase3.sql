-- Run everything for Phase 3 from psql (run from the dw_phase2 folder):
--   psql -U postgres -h 127.0.0.1 -d nyc311 -f sql/run_phase3.sql
\set ON_ERROR_STOP on
\echo === 11 reporting views
\i sql/11_reporting_views_phase3.sql
\echo === 09 analytical queries
\i sql/09_analytical_queries.sql
\echo === 10 OLAP queries
\i sql/10_olap_queries.sql
\echo === 12 drop indexes (BEFORE)
\i sql/12_indexes_before.sql
\echo === 14 EXPLAIN ANALYZE BEFORE
\i sql/14_perf_queries.sql
\echo === 13 create indexes (AFTER)
\i sql/13_indexes_after.sql
\echo === 14 EXPLAIN ANALYZE AFTER
\i sql/14_perf_queries.sql
\echo === 15 verification
\i sql/15_verify_phase3.sql
