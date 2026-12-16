-- Runs ONLY when the data directory is empty. Edit it on an existing volume and nothing
-- happens: `docker compose down -v && docker compose up -d` is the (destructive) reset.
\getenv app_password APP_DB_PASSWORD
CREATE ROLE catshop LOGIN PASSWORD :'app_password';
CREATE DATABASE catshop OWNER catshop;
REVOKE ALL ON DATABASE catshop FROM PUBLIC;

\connect catshop catshop
CREATE TABLE IF NOT EXISTS visits (
  id serial PRIMARY KEY,
  at timestamptz DEFAULT now()
);
