-- 基础扩展启用（无需额外系统依赖，或通常随 contrib 提供）
CREATE EXTENSION IF NOT EXISTS pgcrypto;
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS pg_trgm;
CREATE EXTENSION IF NOT EXISTS btree_gin;
CREATE EXTENSION IF NOT EXISTS btree_gist;
CREATE EXTENSION IF NOT EXISTS pg_walinspect;
CREATE EXTENSION IF NOT EXISTS postgres_fdw;
CREATE EXTENSION IF NOT EXISTS file_fdw;
-- 需预加载：pg_stat_statements（请在 shared_preload_libraries 中包含后再执行）
CREATE EXTENSION IF NOT EXISTS pg_stat_statements;
