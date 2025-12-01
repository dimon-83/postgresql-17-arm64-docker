**目标**
- 提供一个面向生产的 `docker-compose.yml`，满足镜像版本、持久化、安全（强密码、SSL）、资源限制、备份、性能优化、连接池、监控、健康检查与高可用考虑等要求，并用中文注释解释每项配置及推荐范围。

**目录结构与前置**
- 主机目录：`/data/postgresql/data`、`/data/postgresql/logs`、`/data/postgresql/ssl`、`/data/postgresql/init`、`/data/postgresql/backups`
- SSL证书：将 `server.crt` 与 `server.key` 放在 `/data/postgresql/ssl`，并设置 `chmod 600 server.key`，所有者为 `postgres(UID 999)`。
- 环境变量文件：`.env` 包含 `DB_USER`、`DB_PASSWORD`、`DB_NAME` 等。

**服务设计**
- `postgres`：官方镜像 `postgres:17-alpine`，绑定挂载数据与日志目录；通过 `-c` 传递关键调优与SSL；健康检查、重启策略、资源限制、日志轮转与安全选项。
- `pgbouncer`：连接池服务，启用 `scram-sha-256`，限制并发与池大小，通过 6432 暴露给应用。
- `backup`：定时自动备份（基于 `prodrigestivill/postgres-backup-local`），按天/周/月保留策略输出到 `/data/postgresql/backups`。
- `postgres-exporter`：Prometheus 监控导出器，暴露 9187 指标端口。
- 副本节点（可选）：保留注释块用于基于官方镜像的流复制引导，或建议在生产使用专用镜像/编排（如 Kubernetes StatefulSet 或 Bitnami 堆栈）。

**性能与安全要点**
- 内存与连接：`shared_buffers` 建议为物理内存的 25%（生产通常 1–8GB）；`max_connections` 结合连接池设置（常见 200–1000，推荐应用侧走连接池）。
- WAL 与复制：`wal_level=replica` 支持监控与流复制，`max_wal_senders` 根据副本数量（典型 5–10）。
- 日志：启用 `logging_collector`，按日与大小轮转；同时配置 Docker 日志驱动的轮转避免宿主机日志膨胀。
- SSL：强制证书，建议 `sslmode=require`（客户端），证书最少 `RSA 2048` 或 `EC` 曲线；密钥仅数据库用户可读。
- 资源限制：CPU/内存限额与保留；`ulimits nofile` 提升到 65536；`no-new-privileges` 防提权。

**运行与验证**
- 创建目录并赋权给 UID 999：`chown -R 999:999 /data/postgresql/{data,logs,ssl,backups}`。
- 放置并检查 SSL 权限；准备 `.env`。
- 启动 Compose；验证 `pg_isready`、查看 5432/6432/9187 端口；检查日志目录与备份目录生成情况。

**完整 docker-compose.yml（含生产注释）**

```yaml
version: "3.8"

# 生产网络，隔离数据库相关服务
networks:
  db-net:
    driver: bridge

services:
  postgres:
    image: postgres:17-alpine  # 官方稳定镜像，alpine 适合精简生产环境
    container_name: postgres-primary
    # 强密码与用户来自 .env，避免明文写入 compose 文件
    environment:
      - POSTGRES_USER=${DB_USER}             # 必填：数据库超级用户（生产避免使用超级权限给应用）
      - POSTGRES_PASSWORD=${DB_PASSWORD}     # 必填：强密码，至少 16 位、包含大小写/数字/符号
      - POSTGRES_DB=${DB_NAME:-app}          # 可选：默认数据库名
      - POSTGRES_INITDB_ARGS=--data-checksums # 初始启用数据校验，提高页损坏检测（仅初始化生效）
    # 关键持久化：绑定数据与日志目录到宿主机固定路径
    volumes:
      - /data/postgresql/data:/var/lib/postgresql/data           # 数据目录，必须持久化
      - /data/postgresql/logs:/var/log/postgresql                # 文件日志目录，启用 logging_collector 使用
      - /data/postgresql/ssl/server.crt:/var/lib/postgresql/server.crt:ro  # SSL 证书
      - /data/postgresql/ssl/server.key:/var/lib/postgresql/server.key:ro  # SSL 密钥（600 权限）
      - /data/postgresql/init:/docker-entrypoint-initdb.d:ro     # 可选：初始化脚本（创建用户/扩展等）
    # 通过 -c 传递生产调优与安全参数
    command: >
      postgres
      -c ssl=on
      -c ssl_cert_file='/var/lib/postgresql/server.crt'
      -c ssl_key_file='/var/lib/postgresql/server.key'
      -c shared_buffers=1GB                # 推荐为物理内存的 ~25%，范围：512MB–8GB
      -c max_connections=300               # 与连接池配合，范围：200–1000（避免过大导致上下文切换增多）
      -c wal_level=replica                 # 生产：replica（支持逻辑/物理复制与监控）
      -c max_wal_senders=10                # 按副本/订阅者数量设置，范围：5–20
      -c logging_collector=on              # 开启文件日志收集
      -c log_directory='/var/log/postgresql'  # 文件日志输出目录（需已绑定）
      -c log_filename='postgresql-%Y-%m-%d_%H%M%S.log'
      -c log_rotation_age='1d'             # 每日轮转，范围：1h–1d
      -c log_rotation_size='100MB'         # 按大小轮转，范围：10MB–1GB
      -c log_min_duration_statement=1000   # 记录慢 SQL（ms），范围：250–2000，按 SLA 调整
      -c track_io_timing=on                # I/O 计时，利于性能分析
      -c jit=on                            # JIT 优化（计算密集型查询有帮助）
    ports:
      - "5432:5432"  # 暴露数据库端口（建议在生产通过防火墙限制来源）
    healthcheck:
      # 使用 pg_isready 检查就绪；依赖环境变量中的用户/DB
      test: ["CMD-SHELL", "pg_isready -U $$POSTGRES_USER -d $$POSTGRES_DB || exit 1"]
      interval: 10s
      timeout: 5s
      retries: 6
      start_period: 30s
    restart: always  # 生产环境重启策略：守护进程自动拉起
    user: "999:999"  # 以 postgres(UID 999) 运行，确保卷中文件属主一致
    ulimits:
      nofile:
        soft: 65536   # 文件句柄上限，较高并发下建议 65536–1048576
        hard: 65536
    logging:
      driver: json-file
      options:
        max-size: "100m"  # Docker 层日志轮转，防止宿主机日志膨胀
        max-file: "5"
    security_opt:
      - no-new-privileges:true  # 禁止提权，降低风险
    networks:
      - db-net
    # 资源限制：Compose/Swarm 支持程度取决于运行环境
    deploy:
      resources:
        limits:
          cpus: "2"     # 上限 2 vCPU（范围按主机资源 1–8）
          memory: "4G"  # 上限 4GB（范围按负载 2–32GB）
        reservations:
          cpus: "1"     # 预留 1 vCPU
          memory: "2G"  # 预留 2GB

  # 连接池：降低数据库并发连接与上下文切换开销
  pgbouncer:
    image: bitnami/pgbouncer:latest
    container_name: pgbouncer
    environment:
      - POSTGRESQL_HOST=postgres
      - POSTGRESQL_PORT=5432
      - POSTGRESQL_USERNAME=${DB_USER}
      - POSTGRESQL_PASSWORD=${DB_PASSWORD}
      - PGBOUNCER_DATABASE=${DB_NAME:-app}
      - PGBOUNCER_AUTH_TYPE=scram-sha-256   # 安全认证，建议与服务器 SCRAM 对齐
      - PGBOUNCER_POOL_MODE=transaction     # 事务级池化：通用且安全，其他：session/statement
      - PGBOUNCER_MAX_CLIENT_CONN=1000      # 外部接入上限（范围：500–5000）
      - PGBOUNCER_DEFAULT_POOL_SIZE=100     # 每 DB/用户池大小（范围：50–500）
    depends_on:
      - postgres
    ports:
      - "6432:6432"  # 应用连接该端口而非直连 5432
    restart: always
    logging:
      driver: json-file
      options:
        max-size: "50m"
        max-file: "5"
    networks:
      - db-net

  # 自动备份：按计划执行 pg_dump，本地保留多周期备份
  backup:
    image: prodrigestivill/postgres-backup-local:latest
    container_name: postgres-backup
    environment:
      - POSTGRES_HOST=postgres
      - POSTGRES_DB=${DB_NAME:-app}
      - POSTGRES_USER=${DB_USER}
      - POSTGRES_PASSWORD=${DB_PASSWORD}
      - SCHEDULE=0 3 * * *            # 每日 03:00 备份（Cron 表达式）
      - BACKUP_KEEP_DAYS=7            # 保留最近 7 天
      - BACKUP_KEEP_WEEKS=4           # 保留最近 4 周（周末）
      - BACKUP_KEEP_MONTHS=6          # 保留最近 6 个月（月末）
      - BACKUP_METHOD=pg_dump         # 逻辑备份；如需 PITR 建议使用 WAL-G + 归档
      - BACKUP_ON_START=TRUE          # 首次启动即备份一次
    volumes:
      - /data/postgresql/backups:/backups   # 备份输出目录（持久化）
    depends_on:
      - postgres
    restart: always
    logging:
      driver: json-file
      options:
        max-size: "50m"
        max-file: "5"
    networks:
      - db-net

  # 监控：Prometheus Postgres Exporter，暴露 9187 指标
  postgres-exporter:
    image: prometheuscommunity/postgres-exporter:latest
    container_name: postgres-exporter
    environment:
      - DATA_SOURCE_NAME=postgresql://${DB_USER}:${DB_PASSWORD}@postgres:5432/${DB_NAME:-app}?sslmode=require
    depends_on:
      - postgres
    ports:
      - "9187:9187"  # Prometheus 抓取该端口
    restart: always
    logging:
      driver: json-file
      options:
        max-size: "50m"
        max-file: "5"
    networks:
      - db-net

  # 可选：副本节点（流复制）。生产建议使用专业镜像或编排方案；以下为占位示例。
  # postgres-replica:
  #   image: postgres:17-alpine
  #   container_name: postgres-replica
  #   environment:
  #     - POSTGRES_USER=${DB_USER}
  #     - POSTGRES_PASSWORD=${DB_PASSWORD}
  #     - POSTGRES_DB=${DB_NAME:-app}
  #   volumes:
  #     - /data/postgresql/replica-data:/var/lib/postgresql/data
  #   command: >
  #     bash -lc "\
  #       if [ ! -s /var/lib/postgresql/data/PG_VERSION ]; then \
  #         PGPASSWORD=${DB_PASSWORD} pg_basebackup -h postgres -U ${DB_USER} -D /var/lib/postgresql/data -X stream -P -R; \
  #       fi; \
  #       exec postgres -c hot_standby=on -c wal_level=replica -c max_wal_senders=10 \
  #     "
  #   depends_on:
  #     - postgres
  #   ports:
  #     - "5433:5432"
  #   restart: always
  #   networks:
  #     - db-net
```

**示例 .env**

```dotenv
# 生产环境务必以安全方式管理该文件（权限 600，限制访问）
DB_USER=app_admin
DB_PASSWORD=请替换为至少16位强密码!
DB_NAME=app
```

**权限与所有权建议**
- 在 Linux 主机执行：`chown -R 999:999 /data/postgresql/{data,logs,ssl,backups}`；`chmod 700 /data/postgresql/data`；`chmod 700 /data/postgresql/logs`；`chmod 600 /data/postgresql/ssl/server.key`。

**后续可选增强**
- 开启归档（`archive_mode=on` 与 `archive_command`）并引入 WAL-G 实现持续归档与异地备份。
- 将 `PGBOUNCER_POOL_MODE` 根据负载特性调整为 `session` 或 `statement`；并结合应用端连接超时与重试策略。
- 在网络层使用防火墙或安全组仅允许应用与监控来源访问 `5432/6432/9187`。

确认后我将生成实际文件并根据你的运行环境（Compose/Swarm/K8s、主机 OS）微调资源限制与权限细节，并提供启动/验证脚本。