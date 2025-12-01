-- UUID 生成
SELECT gen_random_uuid() AS pgcrypto_uuid;
SELECT uuid_generate_v4() AS uuid_ossp_uuid;

-- trigram
SELECT show_trgm('postgres');

-- btree_gin/gist 测试：仅验证扩展加载成功
SELECT extname FROM pg_extension WHERE extname IN ('btree_gin','btree_gist');

-- walinspect（需有权限）
SELECT * FROM pg_walinspect.wal_records_info(pg_current_wal_lsn(), pg_current_wal_lsn()) LIMIT 1;

-- FDW（仅验证扩展存在）
SELECT extname FROM pg_extension WHERE extname IN ('postgres_fdw','file_fdw');

-- pg_stat_statements（需预加载）
SELECT count(*) FROM pg_stat_statements;
