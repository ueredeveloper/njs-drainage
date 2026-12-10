-- =====================================================================
-- Áreas de restrição de outorga: funções usadas pelo backend
-- Requer as tabelas de "postgres/tables/area-restricao - create tables.sql".
--
-- Formato de uma área devolvida pelas funções:
-- {
--   "id": 1,
--   "numeroProcesso": "00391-00001355/2022-47",
--   "tipoRestricao":     { "id": 3, "descricao": "Contaminante" },
--   "atividadeRestrita": { "id": 1, "descricao": "Comercial" },
--   "contaminante": "BTEX, PAH e TPH total",      -- null = não se aplica
--   "origemNotificacao": "IBRAM (SULAM/DILAM-V)",
--   "dataNotificacao": "2022-02-15",
--   "latitude": -15.851426,
--   "longitude": -47.954376,
--   "raio": 300,                                   -- metros
--   "ativo": true,
--   "observacao": null,
--   "criadoEm": "...", "atualizadoEm": "..."
-- }
-- =====================================================================


-- ---------------------------------------------------------------------
-- Converte uma linha de area_restricao no JSON acima.
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION restriction_area_to_json(ar area_restricao)
RETURNS JSONB AS $$
    SELECT jsonb_build_object(
        'id',                ar.id,
        'numeroProcesso',    ar.numero_processo,
        'tipoRestricao',     jsonb_build_object('id', tr.id, 'descricao', tr.descricao),
        'atividadeRestrita', jsonb_build_object('id', at.id, 'descricao', at.descricao),
        'contaminante',      ar.contaminante,
        'origemNotificacao', ar.origem_notificacao,
        'dataNotificacao',   ar.data_notificacao,
        'latitude',          ST_Y(ar.ponto),
        'longitude',         ST_X(ar.ponto),
        'raio',              ar.raio_m,
        'ativo',             ar.ativo,
        'observacao',        ar.observacao,
        'criadoEm',          ar.criado_em,
        'atualizadoEm',      ar.atualizado_em
    )
    FROM tipo_restricao tr, atividade_restrita at
    WHERE tr.id = ar.tipo_restricao_id
      AND at.id = ar.atividade_restrita_id;
$$ LANGUAGE sql STABLE;


-- ---------------------------------------------------------------------
-- Lista as áreas, para desenhar os círculos no mapa.
-- Por padrão só as ativas; p_incluir_inativos = true traz todas.
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION list_restriction_areas(
    p_incluir_inativos BOOLEAN DEFAULT FALSE
)
RETURNS JSONB AS $$
    SELECT COALESCE(jsonb_agg(restriction_area_to_json(ar) ORDER BY ar.id), '[]'::jsonb)
    FROM area_restricao ar
    WHERE p_incluir_inativos OR ar.ativo;
$$ LANGUAGE sql STABLE;


-- ---------------------------------------------------------------------
-- Áreas ativas que contêm o ponto, da mais próxima para a mais distante.
-- Cada item traz também "distancia" (metros até o centro do círculo).
-- Lista vazia = ponto fora de qualquer área de restrição.
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION find_restriction_areas_by_point(
    longitude DOUBLE PRECISION,
    latitude  DOUBLE PRECISION
)
RETURNS JSONB AS $$
    WITH p AS (
        SELECT ST_SetSRID(ST_MakePoint(longitude, latitude), 4674) AS geom
    ),
    encontradas AS (
        SELECT ar,
               round(ST_Distance(ar.ponto::geography, p.geom::geography)::numeric, 1) AS distancia
        FROM area_restricao ar, p
        WHERE ar.ativo
          AND ST_Intersects(ar.area, p.geom)
    )
    SELECT COALESCE(
        jsonb_agg(restriction_area_to_json(e.ar) || jsonb_build_object('distancia', e.distancia)
                  ORDER BY e.distancia),
        '[]'::jsonb
    )
    FROM encontradas e;
$$ LANGUAGE sql STABLE;


-- Testes
-- SELECT list_restriction_areas();
-- SELECT find_restriction_areas_by_point(-47.954376, -15.851426);  -- 2 áreas
-- SELECT find_restriction_areas_by_point(-47.8825, -15.7942);       -- []
