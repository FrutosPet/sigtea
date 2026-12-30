-- S1-2: executar como postgres em banco LOCAL, nunca em produção.
\set ON_ERROR_STOP on
BEGIN;
CREATE TEMP TABLE resultado_sprint1 (
    caso text PRIMARY KEY,
    passou boolean NOT NULL CHECK (passou)
);

INSERT INTO resultado_sprint1 VALUES
    ('CPF válido', cpf_valido('52998224725') IS TRUE),
    ('CPF repetido recusado', cpf_valido('11111111111') IS FALSE),
    ('CPF dígito errado recusado', cpf_valido('52998224726') IS FALSE),
    ('CPF formato com máscara recusado', cpf_valido('529.982.247-25') IS FALSE),
    ('CNPJ numérico válido', cnpj_valido('11222333000181') IS TRUE),
    ('CNPJ alfanumérico válido D53', cnpj_valido('12ABC34501DE35') IS TRUE),
    ('CNPJ alfanumérico DV errado', cnpj_valido('12ABC34501DE36') IS FALSE),
    ('CNPJ repetido recusado', cnpj_valido('11111111111111') IS FALSE),
    ('CNPJ minúsculo recusado', cnpj_valido('12abc34501de35') IS FALSE),
    ('CNS válido', cns_valido('700000000000005') IS TRUE),
    ('CNS prefixo 3 recusado', cns_valido('300000000000005') IS FALSE),
    ('CNS dígito errado recusado', cns_valido('700000000000006') IS FALSE),
    ('Busca sem acento', normalizar_texto('GOIÂNIA') = 'goiania');

DO $teste$
DECLARE
    v_municipio uuid;
    v_cid uuid;
    v_cbo uuid;
BEGIN
    INSERT INTO versao_referencia (tabela, versao, fonte)
    VALUES ('municipio', 'teste-' || gen_random_uuid(), 'Dado fictício')
    RETURNING id INTO v_municipio;
    INSERT INTO versao_referencia (tabela, versao, fonte)
    VALUES ('cid', 'teste-' || gen_random_uuid(), 'Dado fictício')
    RETURNING id INTO v_cid;
    INSERT INTO versao_referencia (tabela, versao, fonte)
    VALUES ('cbo', 'teste-' || gen_random_uuid(), 'Dado fictício')
    RETURNING id INTO v_cbo;

    BEGIN
        INSERT INTO municipio (codigo_ibge, nome, uf, versao_referencia_id)
        VALUES ('520870', 'Teste', 'GO', v_municipio);
        RAISE EXCEPTION 'Município de seis dígitos aceito';
    EXCEPTION WHEN check_violation THEN
        INSERT INTO resultado_sprint1 VALUES ('Município 6 dígitos recusado', true);
    END;
    BEGIN
        INSERT INTO cid (revisao, codigo, descricao, versao_referencia_id)
        VALUES (10, 'F84.0', 'Teste', v_cid);
        RAISE EXCEPTION 'CID com ponto aceito';
    EXCEPTION WHEN check_violation THEN
        INSERT INTO resultado_sprint1 VALUES ('CID com ponto recusado', true);
    END;
    BEGIN
        INSERT INTO cbo (codigo, titulo, versao_referencia_id)
        VALUES ('12345', 'Teste', v_cbo);
        RAISE EXCEPTION 'CBO de cinco dígitos aceito';
    EXCEPTION WHEN check_violation THEN
        INSERT INTO resultado_sprint1 VALUES ('CBO 5 dígitos recusado', true);
    END;
    INSERT INTO municipio (codigo_ibge, nome, uf, versao_referencia_id)
    VALUES ('0000001', 'Município fictício', 'GO', v_municipio);
    INSERT INTO cid (revisao, codigo, descricao, versao_referencia_id)
    VALUES (10, 'U999', 'CID fictício para teste', v_cid),
           (11, 'U999', 'CID fictício para teste', v_cid);
    BEGIN
        INSERT INTO cid (revisao, codigo, descricao, versao_referencia_id)
        VALUES (10, 'U999', 'Duplicado', v_cid);
        RAISE EXCEPTION 'CID duplicado aceito';
    EXCEPTION WHEN unique_violation THEN
        INSERT INTO resultado_sprint1 VALUES ('CID único por revisão D49', true);
    END;
    INSERT INTO resultado_sprint1 VALUES (
        'CID admite revisões distintas',
        (SELECT count(*) = 2 FROM cid WHERE codigo = 'U999' AND versao_referencia_id = v_cid)
    );
END
$teste$;

INSERT INTO resultado_sprint1
SELECT 'API somente leitura: ' || tabela,
       has_table_privilege('sigtea_api', tabela, 'SELECT')
       AND NOT has_table_privilege('sigtea_api', tabela, 'INSERT')
       AND NOT has_table_privilege('sigtea_api', tabela, 'UPDATE')
       AND NOT has_table_privilege('sigtea_api', tabela, 'DELETE')
       AND NOT has_table_privilege('sigtea_api', tabela, 'TRUNCATE')
FROM (VALUES ('versao_referencia'),('municipio'),('cbo'),('cid')) AS tabelas(tabela);


-- S1-4 (HU17 e HU18): mesmos testes anteriores e regras das unidades.
DO $teste$
DECLARE
    v_instituicao uuid;
    v_unidade uuid;
    v_antes timestamptz;
    v_depois timestamptz;
BEGIN
    BEGIN
        INSERT INTO instituicao (nome, cnpj, logradouro, numero, bairro, municipio_ibge)
        VALUES ('Instituição fictícia', '11111111111111', 'Rua fictícia', '1', 'Bairro teste', '0000001');
        RAISE EXCEPTION 'Instituição com CNPJ inválido aceita';
    EXCEPTION WHEN check_violation THEN
        INSERT INTO resultado_sprint1 VALUES ('Instituição CNPJ inválido recusado', true);
    END;
    INSERT INTO instituicao (nome, cnpj, logradouro, numero, bairro, municipio_ibge, tipo_instituicao)
    VALUES ('Instituição fictícia', '12ABC34501DE35', 'Rua fictícia', '1', 'Bairro teste', '0000001', 'municipal')
    RETURNING id INTO v_instituicao;

    BEGIN
        INSERT INTO unidade_atendimento (instituicao_id, nome, cnes)
        VALUES (v_instituicao, 'Unidade teste', '123456');
        RAISE EXCEPTION 'CNES de 6 dígitos aceito';
    EXCEPTION WHEN check_violation THEN
        INSERT INTO resultado_sprint1 VALUES ('CNES 6 dígitos recusado', true);
    END;
    INSERT INTO unidade_atendimento (instituicao_id, nome, cnes)
    VALUES (v_instituicao, 'Sede', '9999991')
    RETURNING id, atualizado_em INTO v_unidade, v_antes;
    BEGIN
        INSERT INTO unidade_atendimento (instituicao_id, nome, cnes)
        VALUES (v_instituicao, 'sede', '9999992');
        RAISE EXCEPTION 'Nome duplicado aceito';
    EXCEPTION WHEN unique_violation THEN
        INSERT INTO resultado_sprint1 VALUES ('Sede/sede duplicadas recusadas', true);
    END;
    BEGIN
        INSERT INTO unidade_atendimento (instituicao_id, nome, cnes)
        VALUES (v_instituicao, 'Unidade distinta', '9999991');
        RAISE EXCEPTION 'CNES duplicado aceito';
    EXCEPTION WHEN unique_violation THEN
        INSERT INTO resultado_sprint1 VALUES ('CNES duplicado recusado', true);
    END;
    INSERT INTO resultado_sprint1
    SELECT 'Unidade nasce ativa e endereço opcional', ativo AND municipio_ibge IS NULL AND telefone IS NULL
    FROM unidade_atendimento WHERE id = v_unidade;
    PERFORM pg_sleep(0.01);
    UPDATE unidade_atendimento SET nome = 'Sede atualizada', ativo = false
    WHERE id = v_unidade RETURNING atualizado_em INTO v_depois;
    INSERT INTO resultado_sprint1 VALUES ('atualizado_em alterado automaticamente', v_depois > v_antes);
    INSERT INTO resultado_sprint1
    SELECT 'RN34 unidade inativada sem excluir', NOT ativo
    FROM unidade_atendimento WHERE id = v_unidade;
END
$teste$;

INSERT INTO resultado_sprint1 VALUES
    ('API pode consultar e alterar instituição',
     has_table_privilege('sigtea_api', 'instituicao', 'SELECT')
     AND has_table_privilege('sigtea_api', 'instituicao', 'UPDATE')
     AND NOT has_table_privilege('sigtea_api', 'instituicao', 'INSERT')
     AND NOT has_table_privilege('sigtea_api', 'instituicao', 'DELETE')),
    ('API pode inativar mas não excluir unidade',
     has_table_privilege('sigtea_api', 'unidade_atendimento', 'INSERT')
     AND has_table_privilege('sigtea_api', 'unidade_atendimento', 'UPDATE')
     AND NOT has_table_privilege('sigtea_api', 'unidade_atendimento', 'DELETE'));

SELECT caso, passou FROM resultado_sprint1 ORDER BY caso;
ROLLBACK;

