-- Enable pg_stat_statements for query monitoring
CREATE EXTENSION IF NOT EXISTS pg_stat_statements;

CREATE USER pmm WITH ENCRTYPTED PASSWORD 'pmm';
GRANT pg_monitor TO pmm;