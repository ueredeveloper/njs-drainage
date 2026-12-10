-- =====================================================================
-- Áreas de restrição de outorga
-- Círculos (centro + raio em metros) onde não se pode outorgar, por
-- contaminante no solo, decisão judicial ou motivo ambiental.
--
-- Ordem de execução:
--   1. area-restricao - create tables.sql   (este arquivo)
--   2. area-restricao - insert data.sql
--
-- Pode ser rodado mais de uma vez (IF NOT EXISTS / ON CONFLICT).
-- Requer o PostGIS, que já está habilitado neste banco. No Azure só o
-- azure_pg_admin pode rodar CREATE EXTENSION, por isso não está aqui.
-- =====================================================================

BEGIN;

-- ---------------------------------------------------------------------
-- Domínio: tipo de restrição
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS tipo_restricao (
    id        SMALLINT PRIMARY KEY,
    descricao VARCHAR(100) NOT NULL UNIQUE
);

INSERT INTO tipo_restricao (id, descricao) VALUES
    (1, 'Judicial'),
    (2, 'Ambiental'),
    (3, 'Contaminante')
ON CONFLICT (id) DO NOTHING;

-- ---------------------------------------------------------------------
-- Domínio: atividade restrita
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS atividade_restrita (
    id        SMALLINT PRIMARY KEY,
    descricao VARCHAR(100) NOT NULL UNIQUE
);

INSERT INTO atividade_restrita (id, descricao) VALUES
    (1, 'Comercial'),
    (2, 'Abastecimento humano'),
    (3, 'Agrícola')
ON CONFLICT (id) DO NOTHING;

-- ---------------------------------------------------------------------
-- Áreas de restrição
-- O centro (ponto) e o raio são o dado de verdade; "area" é o círculo
-- gerado a partir deles e é recalculado sozinho quando um dos dois muda.
-- O ::geography faz o raio ser em metros.
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS area_restricao (
    id                    SERIAL PRIMARY KEY,
    numero_processo       VARCHAR(30)  NOT NULL,
    tipo_restricao_id     SMALLINT     NOT NULL REFERENCES tipo_restricao (id),
    atividade_restrita_id SMALLINT     NOT NULL REFERENCES atividade_restrita (id),
    contaminante          TEXT,                         -- NULL = não se aplica
    origem_notificacao    VARCHAR(100),                 -- órgão notificador
    data_notificacao      DATE,
    ponto                 geometry(Point, 4674) NOT NULL, -- centro, SIRGAS 2000
    raio_m                NUMERIC(8,2) NOT NULL DEFAULT 300 CHECK (raio_m > 0),
    area                  geometry(Polygon, 4674)
                          GENERATED ALWAYS AS (
                              ST_Buffer(ponto::geography, raio_m::double precision)::geometry
                          ) STORED,
    ativo                 BOOLEAN      NOT NULL DEFAULT TRUE,
    observacao            TEXT,
    criado_em             TIMESTAMP    NOT NULL DEFAULT now(),
    atualizado_em         TIMESTAMP    NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS area_restricao_area_gix
    ON area_restricao USING gist (area);

CREATE INDEX IF NOT EXISTS area_restricao_ponto_gix
    ON area_restricao USING gist (ponto);

CREATE INDEX IF NOT EXISTS area_restricao_numero_processo_idx
    ON area_restricao (numero_processo);

-- ---------------------------------------------------------------------
-- Mantém atualizado_em em dia a cada UPDATE
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION area_restricao_set_atualizado_em()
RETURNS TRIGGER AS $$
BEGIN
    NEW.atualizado_em := now();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS area_restricao_atualizado_em_trg ON area_restricao;

CREATE TRIGGER area_restricao_atualizado_em_trg
    BEFORE UPDATE ON area_restricao
    FOR EACH ROW
    EXECUTE FUNCTION area_restricao_set_atualizado_em();

COMMIT;

-- =====================================================================
-- PLANO B: se o CREATE TABLE falhar com
--   "generation expression is not immutable"
-- (depende da versão do PostGIS), troque a coluna "area" por
--   area geometry(Polygon, 4674),
-- e crie esta trigger, que preenche o círculo no INSERT e no UPDATE:
--
-- CREATE OR REPLACE FUNCTION area_restricao_set_area()
-- RETURNS TRIGGER AS $$
-- BEGIN
--     NEW.area := ST_Buffer(NEW.ponto::geography, NEW.raio_m::double precision)::geometry;
--     RETURN NEW;
-- END;
-- $$ LANGUAGE plpgsql;
--
-- CREATE TRIGGER area_restricao_area_trg
--     BEFORE INSERT OR UPDATE OF ponto, raio_m ON area_restricao
--     FOR EACH ROW
--     EXECUTE FUNCTION area_restricao_set_area();
-- =====================================================================

-- Conferência rápida (depois da carga):
-- SELECT id, numero_processo, raio_m, ST_GeometryType(area), ST_NPoints(area)
-- FROM area_restricao;
--
-- Teste de ponto dentro de um círculo:
-- SELECT numero_processo,
--        round(ST_Distance(ponto::geography, p::geography)::numeric, 1) AS distancia_m
-- FROM area_restricao, ST_SetSRID(ST_MakePoint(-47.954376, -15.851426), 4674) p
-- WHERE ativo AND ST_Intersects(area, p);
