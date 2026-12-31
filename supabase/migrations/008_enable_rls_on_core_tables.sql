-- Fixes the Supabase security advisor finding rls_disabled_in_public.
--
-- The tables from migration 001 were created without row level security, so
-- anyone with the project URL and the public API key could read and change them.
-- Only the API server talks to these tables, and it uses the service_role key,
-- which bypasses RLS. No policies are added on purpose: public clients get no
-- access at all.

-- Hosted Supabase already has these roles. They are created here only for the
-- plain Postgres container in docker-compose.yml.
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'authenticated') THEN
    CREATE ROLE authenticated NOLOGIN;
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'service_role') THEN
    CREATE ROLE service_role NOLOGIN BYPASSRLS;
  END IF;
END
$$;

GRANT USAGE ON SCHEMA public TO service_role;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO service_role;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO service_role;
ALTER DEFAULT PRIVILEGES IN SCHEMA public
  GRANT SELECT, INSERT, UPDATE, DELETE ON TABLES TO service_role;
ALTER DEFAULT PRIVILEGES IN SCHEMA public
  GRANT USAGE, SELECT ON SEQUENCES TO service_role;

ALTER TABLE Tag_Groups ENABLE ROW LEVEL SECURITY;
ALTER TABLE Tags ENABLE ROW LEVEL SECURITY;
ALTER TABLE Review_Queue ENABLE ROW LEVEL SECURITY;
ALTER TABLE Timeline_Archive ENABLE ROW LEVEL SECURITY;
ALTER TABLE Keyword_Config ENABLE ROW LEVEL SECURITY;
ALTER TABLE Content_Tags ENABLE ROW LEVEL SECURITY;
ALTER TABLE Saved_Searches ENABLE ROW LEVEL SECURITY;
ALTER TABLE Search_History ENABLE ROW LEVEL SECURITY;
ALTER TABLE Error_Logs ENABLE ROW LEVEL SECURITY;

-- Second layer: also take back the broad grants from migration 004.
REVOKE ALL ON
  Tag_Groups, Tags, Review_Queue, Timeline_Archive, Keyword_Config,
  Content_Tags, Saved_Searches, Search_History, Error_Logs
FROM anon, authenticated;

-- New tables should not be open to public clients by default.
ALTER DEFAULT PRIVILEGES IN SCHEMA public REVOKE ALL ON TABLES FROM anon, authenticated;
ALTER DEFAULT PRIVILEGES IN SCHEMA public REVOKE ALL ON SEQUENCES FROM anon, authenticated;
