# PostgREST 部署与配置

## 准备
- 复制环境文件：
  ```bash
  cp postgrest/.env.example postgrest/.env
  chmod 600 postgrest/.env
  ```
- 确保 PostgreSQL 已运行并在宿主机暴露 `5432`（上一套栈的 Compose 已暴露）。
- Linux 环境下 `host.docker.internal` 不可用时，PostgREST 的 Compose 已设置 `extra_hosts: host.docker.internal:host-gateway`，Docker 20.10+ 将映射到宿主机网关；如仍不可用，可手动将 `DB_HOST` 改为宿主机 IP。

## 数据库角色与权限
- 创建匿名角色（示例）：
  ```sql
  CREATE ROLE web_anon NOLOGIN;
  GRANT USAGE ON SCHEMA public TO web_anon;
  GRANT SELECT ON ALL TABLES IN SCHEMA public TO web_anon;
  ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT SELECT ON TABLES TO web_anon;
  ```
- 如果需要认证与行级权限控制，可配置 `PGRST_JWT_SECRET` 并在应用中发放 JWT；在数据库中结合 RLS（Row-Level Security）实现细粒度访问控制。

## 启动
```bash
cd postgrest
docker-compose up -d
```
- 访问 `http://<主机>:3000`。默认匿名角色为 `web_anon`。

## 关键环境变量（摘录）
- `PGRST_DB_URI`：数据库连接串，格式 `postgres://USER:PASSWORD@HOST:PORT/DBNAME`
- `PGRST_DB_SCHEMA`：导出的模式（默认 `public`）
- `PGRST_DB_ANON_ROLE`：匿名访问角色（默认 `web_anon`）
- `PGRST_JWT_SECRET`：如设置则启用 JWT 认证
- `PGRST_DB_POOL`：连接池大小（默认 50）
- `PGRST_SERVER_PORT`：服务端口（默认 3000）

## 测试
- 列出模式资源：`curl http://<主机>:3000`
- 查询示例：`curl http://<主机>:3000/your_table?limit=10`

## 故障排查
- 环境变量解析：`docker-compose config`
- 服务日志：`docker-compose logs -f postgrest`
- 连接失败多数为网络未达（DB_HOST 不正确）或权限不足（`web_anon` 无查询权限）。
