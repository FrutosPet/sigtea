-- Up Migration
CREATE EXTENSION unaccent WITH SCHEMA public;

-- RN01: CPF sem máscara, com dois dígitos verificadores.
CREATE FUNCTION cpf_valido(valor text) RETURNS boolean
LANGUAGE plpgsql IMMUTABLE STRICT AS $$
DECLARE
    soma integer;
    digito integer;
    i integer;
    tamanho integer;
BEGIN
    IF valor !~ '^[0-9]{11}$' OR valor = repeat(left(valor, 1), 11) THEN
        RETURN false;
    END IF;
    FOR tamanho IN 9..10 LOOP
        soma := 0;
        FOR i IN 1..tamanho LOOP
            soma := soma + substring(valor FROM i FOR 1)::integer * (tamanho + 2 - i);
        END LOOP;
        digito := (soma * 10) % 11;
        IF digito = 10 THEN digito := 0; END IF;
        IF digito <> substring(valor FROM tamanho + 1 FOR 1)::integer THEN
            RETURN false;
        END IF;
    END LOOP;
    RETURN true;
END;
$$;

-- D53: ASCII - 48 e módulo 11; preserva os CNPJs numéricos anteriores.
CREATE FUNCTION cnpj_valido(valor text) RETURNS boolean
LANGUAGE plpgsql IMMUTABLE STRICT AS $$
DECLARE
    soma integer;
    resto integer;
    digito integer;
    i integer;
    tamanho integer;
BEGIN
    IF valor !~ '^[A-Z0-9]{12}[0-9]{2}$'
        OR valor = repeat(left(valor, 1), 14) THEN
        RETURN false;
    END IF;
    FOR tamanho IN 12..13 LOOP
        soma := 0;
        FOR i IN 1..tamanho LOOP
            soma := soma + (ascii(substring(valor FROM i FOR 1)) - 48)
                       * (2 + (tamanho - i) % 8);
        END LOOP;
        resto := soma % 11;
        digito := CASE WHEN resto < 2 THEN 0 ELSE 11 - resto END;
        IF digito <> substring(valor FROM tamanho + 1 FOR 1)::integer THEN
            RETURN false;
        END IF;
    END LOOP;
    RETURN true;
END;
$$;

-- RN04: CNS definitivo (1/2) e provisório (7/8/9).
CREATE FUNCTION cns_valido(valor text) RETURNS boolean
LANGUAGE plpgsql IMMUTABLE STRICT AS $$
DECLARE
    soma integer := 0;
    digito integer;
    esperado text;
    i integer;
BEGIN
    IF valor !~ '^[12789][0-9]{14}$'
        OR valor = repeat(left(valor, 1), 15) THEN
        RETURN false;
    END IF;
    IF left(valor, 1) IN ('1', '2') THEN
        FOR i IN 1..11 LOOP
            soma := soma + substring(valor FROM i FOR 1)::integer * (16 - i);
        END LOOP;
        digito := (11 - soma % 11) % 11;
        IF digito = 10 THEN
            digito := 11 - (soma + 2) % 11;
            esperado := '001' || digito::text;
        ELSE
            esperado := '000' || digito::text;
        END IF;
        RETURN right(valor, 4) = esperado;
    END IF;
    FOR i IN 1..15 LOOP
        soma := soma + substring(valor FROM i FOR 1)::integer * (16 - i);
    END LOOP;
    RETURN soma % 11 = 0;
END;
$$;

-- Busca sem acento e sem diferença de caixa.
CREATE FUNCTION normalizar_texto(valor text) RETURNS text
LANGUAGE sql STABLE STRICT AS $$
    SELECT lower(public.unaccent(valor));
$$;

CREATE FUNCTION definir_atualizado_em() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
    NEW.atualizado_em := clock_timestamp();
    RETURN NEW;
END;
$$;

-- Down Migration
DROP FUNCTION definir_atualizado_em();
DROP FUNCTION normalizar_texto(text);
DROP FUNCTION cns_valido(text);
DROP FUNCTION cnpj_valido(text);
DROP FUNCTION cpf_valido(text);
DROP EXTENSION unaccent;
