-- Two layers:
--   raw   = exactly what NBA.com returned, never modified
--   clean = one row per game, derived features, model-ready views
--
-- The clean layer is always rebuilt from raw, so the queries in these files
-- stay the single source of truth for what the data means.

CREATE SCHEMA IF NOT EXISTS raw;
CREATE SCHEMA IF NOT EXISTS clean;
