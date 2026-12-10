-- =====================================================================
-- Áreas de restrição de outorga: carga inicial
-- Origem: json/area-de-restricao.geojson (34 feições)
-- Rodar DEPOIS de "area-restricao - create tables.sql".
--
-- O polígono do GeoJSON não é importado: o círculo é gerado pela coluna
-- "area" a partir de longitude, latitude e raio_m.
-- Textos limpos na geração: espaços e tabulações nas pontas removidos,
-- erros de digitação corrigidos, "não se aplica" -> NULL.
-- Pode ser rodado mais de uma vez: processos já cadastrados são ignorados.
-- =====================================================================

BEGIN;

INSERT INTO area_restricao (
    numero_processo,
    tipo_restricao_id,
    atividade_restrita_id,
    contaminante,
    origem_notificacao,
    data_notificacao,
    ponto,
    raio_m
)
SELECT
    v.numero_processo,
    v.tipo_restricao_id,
    v.atividade_restrita_id,
    v.contaminante,
    v.origem_notificacao,
    v.data_notificacao,
    ST_SetSRID(ST_MakePoint(v.longitude, v.latitude), 4674),
    v.raio_m
FROM (VALUES
    ('00391-00001355/2022-47', 3, 1, 'BTEX, PAH e TPH total', 'IBRAM (SULAM/DILAM-V)', '2022-02-15'::date, -47.954376, -15.851426, 300),
    ('00391-00009466/2018-15', 3, 1, 'BTEX, PAH e naftaleno', 'IBRAM (SULAM/DILAM-V)', '2018-11-06'::date, -47.907095, -15.849394, 300),
    ('00391-00001950/2018-04', 3, 1, 'Benzeno (BTEX)', 'IBRAM (SUPEM/CODEM/GEMON)', '2017-07-21'::date, -48.070864, -15.804477, 300),
    ('00391-00009130/2025-81', 3, 2, 'Benzeno e BTEX', 'IBRAM (SULAM/DIREM)', '2025-08-18'::date, -48.140414, -15.799434, 300),
    ('00391-00009460/2025-77', 3, 2, 'BTEX e naftaleno', 'IBRAM (SULAM/DIREM)', '2025-08-26'::date, -48.070864, -15.804477, 300),
    ('00391-00009339/2025-45', 3, 2, 'Benzeno e tolueno (BTEX)', 'IBRAM (SULAM/DIREM)', '2025-08-26'::date, -47.859761, -15.690014, 300),
    ('00391-00009344/2025-58', 3, 2, 'Benzeno e TPH', 'IBRAM (SULAM/DIREM)', '2025-08-24'::date, -48.074928, -15.861668, 300),
    ('00391-00009628/2025-44', 3, 2, 'Benzeno', 'IBRAM (SULAM/DIREM)', '2025-08-31'::date, -47.855989, -15.849286, 300),
    ('00391-00009614/2025-21', 3, 2, 'Benzeno e etilbenzeno (BTEX)', 'IBRAM (SULAM/DIREM)', '2025-09-01'::date, -47.802463, -15.893283, 300),
    ('00391-00010843/2025-98', 3, 2, 'Etilbenzeno e xilenos', 'IBRAM (SULAM/DIREM)', '2025-09-29'::date, -47.892469, -15.804326, 300),
    ('00391-00010845/2025-87', 3, 2, 'BTEX e naftaleno', 'IBRAM (SULAM/DIREM)', '2025-09-30'::date, -48.05355, -15.832874, 300),
    ('00391-00010725/2025-80', 3, 2, 'Benzeno e TPH', 'IBRAM (SULAM/DIREM)', '2025-09-29'::date, -47.849579, -15.789515, 300),
    ('00391-00010847/2025-76', 3, 2, 'BTEX e HPAs (naftaleno)', 'IBRAM (SULAM/DIREM)', '2025-09-23'::date, -48.105465, -15.843228, 300),
    ('00391-00011107/2025-57', 3, 2, 'Benzeno, Etilbenzeno, Xilenos e PAH', 'IBRAM (SULAM/DIREM)', '2025-10-01'::date, -47.659147, -15.621399, 300),
    ('00391-00011694/2025-84', 3, 1, 'Benzeno, Etilbenzeno, Xilenos e TPH', 'IBRAM (SULAM/DIREM)', '2025-10-18'::date, -48.073233, -15.849706, 300),
    ('00391-00014030/2025-77', 3, 2, 'Benzeno, Etilbenzeno e Xilenos', 'IBRAM (SULAM/DIREM)', '2025-12-12'::date, -48.058169, -15.998863, 300),
    ('00391-00014474/2025-11', 3, 2, 'Benzeno, Etilbenzeno e Xilenos', 'IBRAM (SULAM/DIREM)', '2025-12-31'::date, -47.954294, -15.849657, 300),
    ('00391-00000356/2026-06', 3, 2, 'Hidrocarbonetos (benzeno)', 'IBRAM (SULAM/DIREM)', '2026-01-14'::date, -47.984828, -15.787428, 300),
    ('00391-00000801/2026-20', 3, 2, 'Não informado', 'SSP/SEPDEC', '2026-06-24'::date, -47.974217, -15.831768, 300),
    ('00391-00002370/2026-36', 3, 2, 'Benzeno', 'IBRAM (SULAM/DIREM)', '2026-03-02'::date, -47.662489, -15.621079, 300),
    ('00391-00002371/2026-81', 3, 2, 'Benzeno (hidrocarbonetos de combustíveis)', 'IBRAM (SULAM/DIREM)', '2026-03-03'::date, -48.056624, -16.01731, 300),
    ('00391-00003372/2026-42', 3, 2, 'Etilbenzeno, Xilenos e TPH', 'IBRAM (SULAM/DIREM)', '2026-03-24'::date, -47.8399, -15.6814, 300),
    ('00391-00004236/2026-70', 3, 2, 'Benzeno (BTEX)', 'IBRAM (SULAM/DIREM)', '2026-04-13'::date, -48.080436, -15.807384, 300),
    ('00391-00004675/2026-82', 3, 2, 'Benzeno', 'IBRAM (SULAM/DIREM)', '2026-04-25'::date, -48.071927, -16.023473, 300),
    ('00391-00004676/2026-27', 3, 2, 'BTEX e TPH', 'IBRAM (SULAM/DIREM)', '2026-04-26'::date, -48.024358, -15.837897, 300),
    ('00391-00006619/2026-82', 3, 2, 'Benzeno, BTEX, PAH e TPH', 'IBRAM (SULAM/DIREM)', '2026-06-09'::date, -47.890126, -15.755267, 300),
    ('00391-00007864/2026-15', 3, 2, 'Benzeno', 'IBRAM (SULAM/DIREM)', '2026-07-06'::date, -47.97118, -15.801846, 300),
    ('00391-00008129/2026-11', 3, 2, 'Benzeno', 'IBRAM (SULAM/DIREM)', '2026-07-10'::date, -47.783644, -15.652413, 300),
    ('00391-00007880/2026-08', 3, 2, 'BTEX, PAH e Naftaleno', 'IBRAM (SULAM/DIREM)', '2025-09-23'::date, -47.980372, -15.816147, 300),
    ('00391-00012140/2026-85', 3, 2, 'Benzeno', 'IBRAM (SULAM/DIREM)', '2026-04-25'::date, -47.868591, -15.832107, 300),
    ('00391-00006974/2026-51', 3, 2, 'Hidrocarbonetos (gasolina)', 'IBRAM (SULAM/DIREM)', '2026-06-16'::date, -47.891703, -15.844121, 300),
    ('00391-00012179/2025-11', 1, 3, NULL, 'IBRAM (SUFAM/DIFIS-II)', '2026-10-10'::date, -47.851875, -15.955433, 300),
    ('00391-00012207/2026-81', 3, 2, 'TPH alifatico', 'IBRAM (SULAM/DIREM)', '2026-10-06'::date, -48.036912, -15.856526, 300),
    ('00391-00012197/2026-84', 3, 2, 'BTEX e TPH (Benzeno)', 'IBRAM (SULAM/DIREM)', '2026-10-06'::date, -47.968889, -15.806294, 300)
) AS v (
    numero_processo,
    tipo_restricao_id,
    atividade_restrita_id,
    contaminante,
    origem_notificacao,
    data_notificacao,
    longitude,
    latitude,
    raio_m
)
WHERE NOT EXISTS (
    SELECT 1 FROM area_restricao ar WHERE ar.numero_processo = v.numero_processo
);

COMMIT;

-- Conferência
-- SELECT count(*) FROM area_restricao;  -- esperado: 34
