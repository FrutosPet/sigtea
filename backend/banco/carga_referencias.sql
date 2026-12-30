-- HU24: carga integral das versões registradas em referencias/fontes.json.
-- Execute dentro de backend, em psql, como sigtea_migracao.
\set ON_ERROR_STOP on
BEGIN;

-- municipio: 5571 registros; origem: https://servicodados.ibge.gov.br/api/v1/localidades/municipios
INSERT INTO versao_referencia (tabela, versao, fonte) VALUES ('municipio', 'IBGE-localidades-2026-12-30-cf005d027717', 'https://servicodados.ibge.gov.br/api/v1/localidades/municipios')
ON CONFLICT (tabela, versao) DO NOTHING;
CREATE TEMP TABLE carga_municipio (codigo_ibge text PRIMARY KEY, nome text NOT NULL, uf text NOT NULL) ON COMMIT DROP;
\copy carga_municipio FROM 'banco/referencias/municipios.csv' WITH (FORMAT csv, DELIMITER ';', HEADER true, ENCODING 'UTF8')
DO $$ BEGIN IF (SELECT count(*) FROM carga_municipio) <> 5571 THEN RAISE EXCEPTION 'Carga municipio incompleta'; END IF; END $$;
INSERT INTO municipio (codigo_ibge, nome, uf, versao_referencia_id)
SELECT c.codigo_ibge, c.nome, c.uf, v.id
FROM carga_municipio c JOIN versao_referencia v
  ON v.tabela = 'municipio' AND v.versao = 'IBGE-localidades-2026-12-30-cf005d027717'
ON CONFLICT (codigo_ibge) DO UPDATE SET nome = EXCLUDED.nome, uf = EXCLUDED.uf,
    versao_referencia_id = EXCLUDED.versao_referencia_id;

-- cbo: 2694 registros; origem: https://www.gov.br/trabalho-e-emprego/pt-br/assuntos/cbo/servicos/downloads/cbo2002-ocupacao.csv
INSERT INTO versao_referencia (tabela, versao, fonte) VALUES ('cbo', 'CBO2002-coleta-2026-12-30-ad6d51d5d139', 'https://www.gov.br/trabalho-e-emprego/pt-br/assuntos/cbo/servicos/downloads/cbo2002-ocupacao.csv')
ON CONFLICT (tabela, versao) DO NOTHING;
CREATE TEMP TABLE carga_cbo (codigo text PRIMARY KEY, titulo text NOT NULL) ON COMMIT DROP;
\copy carga_cbo FROM 'banco/referencias/cbo.csv' WITH (FORMAT csv, DELIMITER ';', HEADER true, ENCODING 'UTF8')
DO $$ BEGIN IF (SELECT count(*) FROM carga_cbo) <> 2694 THEN RAISE EXCEPTION 'Carga cbo incompleta'; END IF; END $$;
INSERT INTO cbo (codigo, titulo, versao_referencia_id)
SELECT c.codigo, c.titulo, v.id
FROM carga_cbo c JOIN versao_referencia v
  ON v.tabela = 'cbo' AND v.versao = 'CBO2002-coleta-2026-12-30-ad6d51d5d139'
ON CONFLICT (codigo) DO UPDATE SET titulo = EXCLUDED.titulo, ativo = true,
    versao_referencia_id = EXCLUDED.versao_referencia_id;

-- cid: 12451 registros; origem: http://www2.datasus.gov.br/cid10/V2008/downloads/CID10CSV.zip
INSERT INTO versao_referencia (tabela, versao, fonte) VALUES ('cid', 'CID10-V2008-84f238092755', 'http://www2.datasus.gov.br/cid10/V2008/downloads/CID10CSV.zip')
ON CONFLICT (tabela, versao) DO NOTHING;
CREATE TEMP TABLE carga_cid (codigo text PRIMARY KEY, descricao text NOT NULL) ON COMMIT DROP;
\copy carga_cid FROM 'banco/referencias/cid10.csv' WITH (FORMAT csv, DELIMITER ';', HEADER true, ENCODING 'UTF8')
DO $$ BEGIN IF (SELECT count(*) FROM carga_cid) <> 12451 THEN RAISE EXCEPTION 'Carga cid incompleta'; END IF; END $$;
INSERT INTO cid (revisao, codigo, descricao, versao_referencia_id)
SELECT 10, c.codigo, c.descricao, v.id
FROM carga_cid c JOIN versao_referencia v
  ON v.tabela = 'cid' AND v.versao = 'CID10-V2008-84f238092755'
ON CONFLICT (revisao, codigo) DO UPDATE SET descricao = EXCLUDED.descricao, ativo = true,
    versao_referencia_id = EXCLUDED.versao_referencia_id;

COMMIT;
