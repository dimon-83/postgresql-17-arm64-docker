SELECT extname FROM pg_extension WHERE extname IN (
    'timescaledb','postgis','pg_cron','pg_stat_statements','pgaudit','auto_explain','pg_net',
    'mysql_fdw','uuid-ossp','pg_trgm','btree_gin','btree_gist','pg_walinspect','postgres_fdw','file_fdw'
);
CREATE TABLE IF NOT EXISTS metrics(ts TIMESTAMPTZ, v DOUBLE PRECISION);
SELECT create_hypertable('metrics','ts', if_not_exists => true);
INSERT INTO metrics VALUES(now(), 1.0);
SELECT * FROM metrics ORDER BY ts DESC LIMIT 1;
SELECT ST_AsText(ST_Buffer(ST_GeomFromText('POINT(0 0)',4326),1));
SELECT cron.schedule('*/1 * * * *','SELECT 1');
SELECT net.http_get('https://httpbin.org/get') AS request_id;
SELECT * FROM net._http_response ORDER BY created DESC LIMIT 1;
SELECT uuid_generate_v4();
SELECT show_trgm('hello');
