DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'web_anon') THEN
    CREATE ROLE web_anon NOLOGIN;
  END IF;
END$$;

CREATE TABLE IF NOT EXISTS public.test (
  id SERIAL PRIMARY KEY,
  name TEXT NOT NULL
);

GRANT USAGE ON SCHEMA public TO web_anon;
GRANT SELECT ON TABLE public.test TO web_anon;
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT SELECT ON TABLES TO web_anon;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM public.test) THEN
    INSERT INTO public.test(name) VALUES
      ('alice'),
      ('bob'),
      ('charlie'),
      ('diana');
  END IF;
END$$;
