-- 创建业务用户与数据库（如已存在请根据需要调整）
DO $$
BEGIN
  IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname = 'db_admin') THEN
    CREATE ROLE db_admin LOGIN PASSWORD '请替换为强密码';
  END IF;
END$$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT FROM pg_database WHERE datname = 'changde') THEN
    CREATE DATABASE changde OWNER db_admin;
  END IF;
END$$;

GRANT CONNECT ON DATABASE changde TO db_admin;
ALTER DATABASE changde SET search_path TO public;
