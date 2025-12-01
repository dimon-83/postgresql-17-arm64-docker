# PostgreSQL 17 扩展安装与验证

## 兼容性与系统要求
- 需预加载的扩展：`pg_cron`、`pg_stat_statements`、`pgaudit`、`pg_net`、`timescaledb`、`auto_explain`
- 系统依赖：
  - `pg_net` 需 `libcurl>=7.83`
  - `PostGIS` 需 GEOS/PROJ/GDAL（官方镜像 `postgis/postgis:17-3.4` 已包含）
  - `mysql_fdw` 需 MySQL 客户端库与头文件

## Compose 与环境变量
- 在 `postgresql-17/docker-compose.yml` 中已预留 `shared_preload_libraries=${PG_PRELOAD}`；在 `.env` 设置：
  - `PG_PRELOAD=pg_cron,pg_stat_statements,pgaudit,pg_net,timescaledb,auto_explain`（按需选择）
- 可选参数：`CRON_TIMEZONE`、`PG_NET_TTL`、`PG_NET_BATCH_SIZE`、`PG_SSL`

## 安装步骤（示例）
1. 基础扩展（纯 SQL）：
   - 进入容器：`docker-compose -f postgresql-17/docker-compose.yml exec postgres bash`
   - 启用扩展：`psql -U $POSTGRES_USER -d postgres -f /workspace/scripts/extensions/enable_base.sql`
2. 预加载扩展：
   - 在 `.env` 设置 `PG_PRELOAD` 的列表
   - 重启：`docker-compose -f postgresql-17/docker-compose.yml down && docker-compose -f postgresql-17/docker-compose.yml up -d`
   - 启用：`CREATE EXTENSION pg_cron; CREATE EXTENSION pg_stat_statements; CREATE EXTENSION pgaudit; CREATE EXTENSION pg_net; CREATE EXTENSION timescaledb;`
3. PostGIS：
   - 切换镜像为 `postgis/postgis:17-3.4` 或自建镜像安装依赖
   - `CREATE EXTENSION postgis;`
4. mysql_fdw：
   - 安装依赖并 `CREATE EXTENSION mysql_fdw;`

## 最小测试
- 基础扩展：`psql -U $POSTGRES_USER -d postgres -f /workspace/scripts/extensions/test_base.sql`
- pg_cron：`SELECT cron.schedule('*/1 * * * *','SELECT 1');`
- timescaledb：创建 hypertable 并插入/查询
- postgis：`SELECT ST_AsText(ST_Buffer(ST_GeomFromText('POINT(0 0)',4326),1));`
- pg_net：`SELECT net.http_get('https://httpbin.org/get'); SELECT * FROM net._http_response ORDER BY created DESC LIMIT 1;`
- pgaudit：设置 `pgaudit.log` 并执行 DDL，查看 server log
- auto_explain：设置 `auto_explain.*` 并执行慢查询，查看 server log

## 记录与维护
- 记录：已启用扩展列表、`PG_PRELOAD` 值、每个扩展的安装命令与参数、测试 SQL 与输出
- 回滚：`DROP EXTENSION <name>;`；必要时从 `PG_PRELOAD` 移除并重启

## 参考
- pg_cron 需 preload 并重启；见 citusdata/pg_cron 文档
- pg_net 需 libcurl 与 preload；见 supabase/pg_net 文档
- 扩展目录：PGXN
## 组合镜像方案
- 构建镜像：
  - Windows: `scripts\build\pg17-combined.ps1`
  - Linux/WSL: `bash scripts/build/pg17-combined.sh`
- 使用组合 Compose：
  - `docker-compose -f postgresql-17/docker-compose.combined.yml up -d`
- 启用扩展：
  - `psql -U $POSTGRES_USER -d postgres -f /workspace/scripts/extensions/enable_combined.sql`
- 测试扩展：
  - `psql -U $POSTGRES_USER -d postgres -f /workspace/scripts/extensions/test_combined.sql`
