# 生产部署说明（PostgreSQL + PgBouncer + 备份 + 监控）

## 目录与文件
- `/data/postgresql/data`：数据库数据目录（持久化，权限 700，属主 UID/GID 999）
- `/data/postgresql/logs`：文件日志目录（持久化，权限 700，属主 UID/GID 999）
- `/data/postgresql/ssl`：SSL 证书与密钥目录（`server.crt`、`server.key`）
- `/data/postgresql/init`：初始化脚本（可选，放置 SQL/SH 脚本）
- `/data/postgresql/backups`：备份输出目录（pg_dump 定时任务）

## 准备步骤
1. 创建目录并设定所有权与权限（Linux）：
   ```bash
   sudo mkdir -p /data/postgresql/{data,logs,ssl,init,backups}
   sudo chown -R 999:999 /data/postgresql/{data,logs,ssl,backups}
   sudo chmod 700 /data/postgresql/data /data/postgresql/logs
   sudo chmod 700 /data/postgresql/ssl
   ```
2. 放置 SSL 证书与私钥：
   - `server.crt` 与 `server.key` 置于 `/data/postgresql/ssl`
   - 权限：`chmod 600 /data/postgresql/ssl/server.key`
   - 所有者：`chown 999:999 /data/postgresql/ssl/server.{crt,key}`
3. 复制并编辑环境变量文件：
   ```bash
   cp .env.example .env
   # 编辑 .env 中的 DB_USER / DB_PASSWORD / DB_NAME
   chmod 600 .env
   ```

## 启动服务
```bash
# 需安装 Docker 与 Docker Compose v2
docker compose up -d
```

## 验证与监控
- 就绪检查：
  ```bash
  docker compose exec postgres pg_isready -U "$DB_USER" -d "$DB_NAME"
  ```
- 端口：`5432`（Postgres）、`6432`（PgBouncer）、`9187`（Exporter）
- 日志：
  - 文件日志在 `/data/postgresql/logs`，按天与大小轮转
  - Docker 日志轮转：`max-size=100m`、`max-file=5`
- 监控：Prometheus 采集 `http://<主机>:9187/metrics`

## 备份策略
- 计划：每日 03:00 执行 `pg_dump`，保留 7天/4周/6月
- 位置：`/data/postgresql/backups`
- 首次启动即会进行一次备份（`BACKUP_ON_START=TRUE`）

## 调优与建议
- `shared_buffers`：建议为主机内存的 25%（示例 1GB）
- `max_connections`：结合连接池（示例 300；应用走 6432）
- `wal_level`：`replica` 支持流复制与监控
- `ulimits nofile`：65536 及以上，以支撑高并发
- 防火墙：限制来源访问 `5432/6432/9187`

## 高可用（可选）
- 可启用归档（`archive_mode=on` + `archive_command`）并结合 WAL-G 做异地备份/PITR
- 副本节点示例已在 `docker-compose.yml` 注释中给出；生产建议使用专业镜像或 Kubernetes/Swarm 编排

## 注意
- 在非 Swarm 环境下，`deploy.resources` 的行为依赖 Compose 实现；如需严格资源隔离可选择 Swarm/K8s 或通过宿主机 cgroup 管理。
- Windows 主机路径与权限模型不同，若生产为 Windows 宿主，请将卷路径与权限策略对应调整。
