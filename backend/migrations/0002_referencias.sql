-- Up Migration
CREATE TABLE versao_referencia (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    tabela text NOT NULL CHECK (tabela IN ('cbo', 'municipio', 'cid', 'sigtap')),
    versao text NOT NULL CHECK (btrim(versao) <> ''),
    fonte text NOT NULL CHECK (btrim(fonte) <> ''),
    carregado_em timestamptz NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE (tabela, versao)
);

-- D56: códigos oficiais como chave primária.
CREATE TABLE cbo (
    codigo text PRIMARY KEY CHECK (codigo ~ '^[0-9]{6}$'),
    titulo text NOT NULL CHECK (btrim(titulo) <> ''),
    ativo boolean NOT NULL DEFAULT true,
    versao_referencia_id uuid NOT NULL REFERENCES versao_referencia(id)
);
CREATE TABLE municipio (
    codigo_ibge text PRIMARY KEY CHECK (codigo_ibge ~ '^[0-9]{7}$'),
    nome text NOT NULL CHECK (btrim(nome) <> ''),
    uf text NOT NULL CHECK (uf IN ('AC','AL','AP','AM','BA','CE','DF','ES','GO','MA','MT','MS','MG','PA','PB','PR','PE','PI','RJ','RN','RS','RO','RR','SC','SP','SE','TO')),
    versao_referencia_id uuid NOT NULL REFERENCES versao_referencia(id)
);
CREATE INDEX municipio_uf_idx ON municipio (uf);

-- D49: mantém a revisão, permitindo a coexistência de CID-10 e CID-11.
CREATE TABLE cid (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    revisao smallint NOT NULL CHECK (revisao IN (10, 11)),
    codigo text NOT NULL CHECK (
        (revisao = 10 AND codigo ~ '^[A-Z][0-9]{2,3}$') OR
        (revisao = 11 AND codigo ~ '^[A-Z0-9]+$')
    ),
    descricao text NOT NULL CHECK (btrim(descricao) <> ''),
    ativo boolean NOT NULL DEFAULT true,
    versao_referencia_id uuid NOT NULL REFERENCES versao_referencia(id),
    UNIQUE (revisao, codigo)
);
-- HU24/D61: referências só de leitura para a aplicação.
REVOKE ALL ON versao_referencia, cbo, municipio, cid FROM PUBLIC, sigtea_api;
GRANT SELECT ON versao_referencia, cbo, municipio, cid TO sigtea_api;

-- Down Migration
DROP TABLE cid;
DROP TABLE municipio;
DROP TABLE cbo;
DROP TABLE versao_referencia;
