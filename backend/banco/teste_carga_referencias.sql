-- Verifica o snapshot após cada execução da carga.
\set ON_ERROR_STOP on
BEGIN;
CREATE TEMP TABLE resultado_carga (caso text PRIMARY KEY, passou boolean NOT NULL CHECK(passou));
INSERT INTO resultado_carga SELECT 'municipio - 5571 registros e versão', count(*) = 5571 FROM municipio r JOIN versao_referencia v ON r.versao_referencia_id = v.id WHERE v.tabela = 'municipio' AND v.versao = 'IBGE-localidades-2026-12-30-cf005d027717' AND v.fonte = 'https://servicodados.ibge.gov.br/api/v1/localidades/municipios';
INSERT INTO resultado_carga SELECT 'cbo - 2694 registros e versão', count(*) = 2694 FROM cbo r JOIN versao_referencia v ON r.versao_referencia_id = v.id WHERE v.tabela = 'cbo' AND v.versao = 'CBO2002-coleta-2026-12-30-ad6d51d5d139' AND v.fonte = 'https://www.gov.br/trabalho-e-emprego/pt-br/assuntos/cbo/servicos/downloads/cbo2002-ocupacao.csv';
INSERT INTO resultado_carga SELECT 'cid - 12451 registros e versão', count(*) = 12451 FROM cid r JOIN versao_referencia v ON r.versao_referencia_id = v.id WHERE v.tabela = 'cid' AND v.versao = 'CID10-V2008-84f238092755' AND v.fonte = 'http://www2.datasus.gov.br/cid10/V2008/downloads/CID10CSV.zip';
INSERT INTO resultado_carga SELECT 'Goiânia preserva acento', EXISTS(SELECT 1 FROM municipio WHERE codigo_ibge='5208707' AND nome='Goiânia' AND uf='GO');
INSERT INTO resultado_carga SELECT 'CID F840 presente', EXISTS(SELECT 1 FROM cid WHERE revisao=10 AND codigo='F840');
SELECT caso, passou FROM resultado_carga ORDER BY caso;
ROLLBACK;
