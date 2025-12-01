**总体目标**
- 在 PostgreSQL 17 上安装并验证：pg_cron、uuid/pgcrypto、TimescaleDB、PostGIS、pg_net、pg_stat_statements、auto_explain、pg_walinspect、pg_trgm、btree_gin、btree_gist、postgres_fdw、file_fdw、mysql_fdw、pgaudit。
- 安装前检查系统要求，安装时遵循官方文档，安装后用最小 SQL 用例验证功能，并将配置参数与过程记录到 README。

**环境选择与策略**
- 单扩展镜像（低风险）：
  - 时序：`timescale/timescaledb:latest-pg17`
  - GIS：`postgis/postgis:17-3.4`
- 组合扩展（pg_cron/pg_net/pgaudit/pg_stat_statements 等）：在 Compose `command` 增加 `shared_preload_libraries` 并按需安装包或源码。
- 同时需要 TimescaleDB 与 PostGIS：自建镜像（基于 Debian PG17 更易安装依赖），编译安装二者与 pg_cron/pg_net 等。

**兼容性与系统要求（PG17）**
- pg_cron：兼容 PG17；需 `shared_preload_libraries='pg_cron'` 并重启。\[citusdata/pg_cron]
- uuid/pgcrypto：`pgcrypto` 提供 `gen_random_uuid()`；`uuid-ossp` 提供 `uuid_generate_v4()`（二选一）。
- TimescaleDB：PG17 支持；需 `shared_preload_libraries='timescaledb'` 与 `CREATE EXTENSION timescaledb;`。
- PostGIS：PG17 支持；需 GEOS/PROJ/GDAL；官方镜像已包含。
- pg_net：PG >= 12；需 `libcurl>=7.83` 与 `shared_preload_libraries='pg_net'`。\[Supabase pg_net]
- pg_stat_statements：需 preload；`CREATE EXTENSION pg_stat_statements;`。
- auto_explain：需 preload；参数如 `auto_explain.log_min_duration`、`auto_explain.log_analyze`。
- pg_walinspect：核心扩展；直接 `CREATE EXTENSION pg_walinspect;`。
- pg_trgm/btree_gin/btree_gist：核心 contrib；直接安装。
- postgres_fdw/file_fdw：核心；直接安装。
- mysql_fdw：第三方（PGXN）；需 MySQL 客户端库与头文件。
- pgaudit：需 preload；`CREATE EXTENSION pgaudit;` 并配置审计类目。

**安装与配置步骤（按批次）**
1) 观测与基础功能（无外部依赖）：
- `pgcrypto`/`uuid-ossp`、`pg_stat_statements`、`pg_trgm`、`btree_gin`、`btree_gist`、`pg_walinspect`、`postgres_fdw`、`file_fdw`：
- 执行 `CREATE EXTENSION ...;`；验证：
  - `SELECT gen_random_uuid();` 或 `SELECT uuid_generate_v4();`
  - `SELECT * FROM pg_stat_statements LIMIT 1;`
  - `SELECT show_trgm('abc');`
  - `CREATE SERVER file_srv FOREIGN DATA WRAPPER file_fdw;`
  - `CREATE EXTENSION pg_walinspect; SELECT * FROM pg_walinspect.get_wal_records_info(...);`

2) 需 preload 的：
- 更新 `shared_preload_libraries='pg_cron,pg_stat_statements,pgaudit,pg_net,timescaledb'`（按需取子集）并重启。
- `pg_cron`：`CREATE EXTENSION pg_cron;`，测试：`SELECT cron.schedule('*/1 * * * *','SELECT 1');`
- `pgaudit`：配置 `pgaudit.log='ddl,role,read,write'`（按需）；测试：执行 DDL 并查看日志。
- `auto_explain`：配置 `auto_explain.log_min_duration='100ms'` 等；测试：执行慢查询并检查 server log。
- `pg_net`：`CREATE EXTENSION pg_net;`；测试：`SELECT net.http_get('https://httpbin.org/get'); SELECT * FROM net._http_response ORDER BY created DESC LIMIT 1;`。
- TimescaleDB：`CREATE EXTENSION timescaledb;`；测试：创建 hypertable 并插入查询。

3) PostGIS（如选择 GIS）：
- 切换到 PostGIS 镜像或自建镜像安装依赖；`CREATE EXTENSION postgis;`；测试：`SELECT ST_AsText(ST_Buffer(ST_GeomFromText('POINT(0 0)',4326),1));`

4) mysql_fdw：
- 安装 MySQL 客户端开发包与 `mysql_fdw`；`CREATE EXTENSION mysql_fdw;`；`CREATE SERVER mysql_srv FOREIGN DATA WRAPPER mysql_fdw OPTIONS (...);`；`CREATE USER MAPPING...`；测试：`IMPORT FOREIGN SCHEMA` 或 `CREATE FOREIGN TABLE` 后查询。

**测试用例清单**
- 提供每个扩展的 1~2 条 SQL 验证语句，执行并记录输出（pg_cron job 结果、pg_net 响应表、TimescaleDB hypertable 行、PostGIS 几何文本、FDW 查询结果）。

**记录与维护**
- 在仓库添加 README：
  - 列出启用扩展的版本与 `shared_preload_libraries` 值
  - 每个扩展的安装命令与参数（如 `cron.timezone`、`pg_net.ttl/batch_size`、`pgaudit.log`、`auto_explain.*`）
  - 最小测试 SQL 与预期结果
  - 回滚方法：`DROP EXTENSION ...;` 与移除 preload 后重启

**风险与回退**
- 若某扩展安装失败或不兼容，回退到不包含该扩展的镜像或移除 preload 并重启。
- TimescaleDB 与 PostGIS的组合需自建镜像；如短期无法构建，先分环境分别验证，最终再合并。

确认后我将：
- 根据你的选择更新 Compose 与镜像；
- 编写安装脚本与 README 并执行验证 SQL；
- 对 FDW/pg_net/pg_cron 逐项检查依赖与日志输出；
- 提供测试结果与维护建议。