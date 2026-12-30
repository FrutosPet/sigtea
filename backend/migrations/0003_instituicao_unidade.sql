-- Up Migration
-- HU17: UF vem da FK do município. Criado_por/atualizado_por
-- permanecem UUID opcionais até a futura migração de usuario.
CREATE TABLE instituicao (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    nome text NOT NULL CHECK (length(btrim(nome)) BETWEEN 1 AND 150),
    cnpj text NOT NULL UNIQUE CHECK (cnpj_valido(cnpj)),
    tipo_instituicao text CHECK (tipo_instituicao IN
        ('associacao','empresa_individual','empresa_limitada','microempreendedor_individual','municipal')),
    telefone text CHECK (telefone ~ '^[0-9]{10,11}$'),
    email text CHECK (email ~ '^[^[:space:]@]+@[^[:space:]@]+[.][^[:space:]@]+$'),
    logradouro text NOT NULL CHECK (btrim(logradouro) <> ''),
    numero text NOT NULL CHECK (btrim(numero) <> ''),
    complemento text,
    bairro text NOT NULL CHECK (btrim(bairro) <> ''),
    municipio_ibge text NOT NULL REFERENCES municipio(codigo_ibge),
    criado_em timestamptz NOT NULL DEFAULT CURRENT_TIMESTAMP,
    criado_por uuid,
    atualizado_em timestamptz NOT NULL DEFAULT CURRENT_TIMESTAMP,
    atualizado_por uuid
);
CREATE TRIGGER instituicao_atualizado_em
    BEFORE UPDATE ON instituicao FOR EACH ROW
    EXECUTE FUNCTION definir_atualizado_em();

-- HU18/RN30: instituição e unidade formam a chave de vínculo futuro.
CREATE TABLE unidade_atendimento (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    instituicao_id uuid NOT NULL REFERENCES instituicao(id),
    nome text NOT NULL CHECK (length(btrim(nome)) BETWEEN 1 AND 150),
    cnes text NOT NULL UNIQUE CHECK (cnes ~ '^[0-9]{7}$'),
    telefone text CHECK (telefone ~ '^[0-9]{10,11}$'),
    logradouro text,
    numero text,
    complemento text,
    bairro text,
    cep text CHECK (cep ~ '^[0-9]{8}$'),
    municipio_ibge text REFERENCES municipio(codigo_ibge),
    ativo boolean NOT NULL DEFAULT true,
    criado_em timestamptz NOT NULL DEFAULT CURRENT_TIMESTAMP,
    criado_por uuid,
    atualizado_em timestamptz NOT NULL DEFAULT CURRENT_TIMESTAMP,
    atualizado_por uuid,
    UNIQUE (instituicao_id, id)
);
CREATE UNIQUE INDEX unidade_nome_unico
    ON unidade_atendimento (instituicao_id, lower(btrim(nome)));
CREATE TRIGGER unidade_atualizado_em
    BEFORE UPDATE ON unidade_atendimento FOR EACH ROW
    EXECUTE FUNCTION definir_atualizado_em();

-- RN34: a API não exclui; inativa unidades. Instituição única no MVP
-- é provisionada pela migração/admin; API apenas consulta e altera.
REVOKE ALL ON instituicao, unidade_atendimento FROM PUBLIC, sigtea_api;
GRANT SELECT, UPDATE ON instituicao TO sigtea_api;
GRANT SELECT, INSERT, UPDATE ON unidade_atendimento TO sigtea_api;

-- Down Migration
DROP TABLE unidade_atendimento;
DROP TABLE instituicao;
