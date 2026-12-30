-- Execute como administrador PostgreSQL, conectado ao banco postgres.
-- psql -U postgres -d postgres -v senha_migracao="..." -v senha_api="..." -f banco/00_usuarios_do_banco.sql
\set ON_ERROR_STOP on
\if :{?senha_migracao}
\else
  \prompt 'Senha de sigtea_migracao: ' senha_migracao
\endif
\if :{?senha_api}
\else
  \prompt 'Senha de sigtea_api: ' senha_api
\endif
SELECT (length(:'senha_migracao') > 0 AND length(:'senha_api') > 0
    AND :'senha_migracao' <> :'senha_api') AS senhas_validas \gset
\if :senhas_validas
\else
  DO $$ BEGIN RAISE EXCEPTION 'Informe duas senhas distintas e nao vazias.'; END $$;
\endif

SELECT format('CREATE ROLE sigtea_migracao LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOREPLICATION NOBYPASSRLS PASSWORD %L', :'senha_migracao')
WHERE NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'sigtea_migracao') \gexec
SELECT format('CREATE ROLE sigtea_api LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOREPLICATION NOBYPASSRLS PASSWORD %L', :'senha_api')
WHERE NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'sigtea_api') \gexec
SELECT 'CREATE DATABASE sigtea OWNER sigtea_migracao ENCODING ''UTF8'' TEMPLATE template0'
WHERE NOT EXISTS (SELECT 1 FROM pg_database WHERE datname = 'sigtea') \gexec

-- Em novo banco, o proprietário é o usuário de migrações.
-- Não altera automaticamente senhas nem proprietário de banco existente.
\connect sigtea
REVOKE CONNECT, TEMPORARY ON DATABASE sigtea FROM PUBLIC;
GRANT CONNECT ON DATABASE sigtea TO sigtea_migracao, sigtea_api;
REVOKE CREATE ON SCHEMA public FROM PUBLIC, sigtea_api;
GRANT USAGE, CREATE ON SCHEMA public TO sigtea_migracao;
GRANT USAGE ON SCHEMA public TO sigtea_api;
