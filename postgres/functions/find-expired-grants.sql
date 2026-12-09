/** Busca outorgas vencidas de um tipo de outorga, com paginação.

Considera vencida a outorga com int_data_vencimento anterior à data do dia da pesquisa (CURRENT_DATE).
Outorgas com int_data_vencimento nula também são retornadas, assim como as com int_num_ato nulo.

Parâmetros:
  p_tipo            subterranea | superficial | barragem | lancamento_efluentes | lancamento_pluviais
  p_pagina          página a partir de 1 (padrão 1)
  p_tamanho         registros por página (padrão 50)

A coluna total traz o total de registros do tipo (sem paginação), para o front end montar a paginação.

Exemplos:
  SELECT * FROM find_expired_grants('subterranea');
  SELECT * FROM find_expired_grants('superficial', 2, 20);
  SELECT * FROM find_expired_grants('barragem', 1, 30);
*/

-- Remove as versões anteriores (sem tipo e paginação, e com data de referência)
DROP FUNCTION IF EXISTS find_expired_grants(DATE);
DROP FUNCTION IF EXISTS find_expired_grants(TEXT, INT, INT, DATE);

CREATE OR REPLACE FUNCTION find_expired_grants(
  p_tipo            TEXT,
  p_pagina          INT  DEFAULT 1,
  p_tamanho         INT  DEFAULT 50
)
RETURNS TABLE (
  int_id              BIGINT,
  int_processo        TEXT,
  int_num_ato         TEXT,
  int_data_vencimento TIMESTAMP,
  us_cpf_cnpj         TEXT,
  us_nome             TEXT,
  int_latitude        NUMERIC,
  int_longitude       NUMERIC,
  total               BIGINT
) AS $$
DECLARE
  v_tabela TEXT;
BEGIN
  -- Lista fixa de tabelas: impede que p_tipo seja usado para consultar outra tabela
  v_tabela := CASE p_tipo
    WHEN 'subterranea'          THEN 'subterranea_sync'
    WHEN 'superficial'          THEN 'superficial_sync'
    WHEN 'barragem'             THEN 'barragem_sync'
    WHEN 'lancamento_efluentes' THEN 'lancamento_efluentes_sync'
    WHEN 'lancamento_pluviais'  THEN 'lancamento_pluviais_sync'
  END;

  IF v_tabela IS NULL THEN
    RAISE EXCEPTION 'Tipo de outorga inválido: %', p_tipo;
  END IF;

  p_pagina  := GREATEST(COALESCE(p_pagina, 1), 1);
  p_tamanho := GREATEST(COALESCE(p_tamanho, 50), 1);

  RETURN QUERY EXECUTE format(
    'SELECT s.int_id::bigint, s.int_processo::text, s.int_num_ato::text,
            s.int_data_vencimento::timestamp, s.us_cpf_cnpj::text, s.us_nome::text,
            s.int_latitude::numeric, s.int_longitude::numeric,
            COUNT(*) OVER ()::bigint
     FROM %I s
     WHERE s.int_data_vencimento IS NULL OR s.int_data_vencimento::date < CURRENT_DATE
     -- Vencidas mais antigas primeiro, datas nulas por último; int_id mantém a ordem estável entre páginas
     ORDER BY s.int_data_vencimento ASC NULLS LAST, s.int_id
     LIMIT $1 OFFSET $2',
    v_tabela
  )
  USING p_tamanho, (p_pagina - 1) * p_tamanho;
END;
$$ LANGUAGE plpgsql STABLE;
