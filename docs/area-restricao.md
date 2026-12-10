# Áreas de restrição de outorga

Planejamento da camada de **áreas de restrição**: pontos onde não se pode outorgar porque há contaminante no solo, uma decisão judicial ou um motivo ambiental. Cada área é um **círculo** com raio padrão de **300 m**, e o raio pode ser editado.

> Este documento registra a análise e as decisões tomadas no planejamento.
>
> **Implementado:**
> - Tabelas e carga das 34 áreas: `postgres/tables/area-restricao - create tables.sql` e `postgres/tables/area-restricao - insert data.sql`.
> - Funções: `postgres/functions/area-restricao - functions.sql` (`list_restriction_areas` e `find_restriction_areas_by_point`).
> - Endpoints, com autenticação:
>   - `GET /restriction-areas/list-all`: lista as áreas ativas; `?incluirInativos=true` traz todas.
>   - `GET /restriction-areas/find-by-point?latitude=&longitude=`: devolve `{ restrita, areas }`, com a distância em metros até o centro de cada área.
> - No front, o alerta só informa: não bloqueia buscas nem cálculos. Por isso as pendências de bloqueio da seção 7 ficam para depois.

---

## 1. Análise do arquivo de origem

Arquivo: `json/BuffersEtabelaFinalG.geojson`

### Geometria

- **34 feições**, todas `MultiPolygon` com uma única parte, sem buracos e sem coordenada Z.
- **São círculos**, gerados como buffers de **300 m de raio** em volta do ponto `Lon`/`Lat`. A distância entre o centro e os vértices fica entre 299,3 e 301,2 m.
  - 29 círculos têm 257 vértices.
  - 4 têm 129 vértices, gerados com resolução menor.
- **CRS:** `CRS84`, equivalente a WGS84 (lon/lat). As funções do projeto usam **SIRGAS 2000 (SRID 4674)**. No DF a diferença entre os dois é desprezível, então os dados podem ser gravados com `ST_SetSRID(..., 4674)`.
- **Extensão:** longitude de -48,14 a -47,66 e latitude de -16,03 a -15,62. Fica toda dentro do DF.

### Atributos do GeoJSON

| Campo | Tipo | Conteúdo |
|---|---|---|
| `Num_Proc` | string | Número do processo SEI, ex.: `00391-00001355/2022-47`. Único nas 34 feições. |
| `Possui_Out` | string | "Sem Outorga" (19), "Com Outorga" (10), vazio (5) |
| `tipoRestri` | número | 3 (33 registros), 1 (1 registro) |
| `atividRest` | número | 1 (4 registros), 2 (29), 3 (1) |
| `tipoContam` | string | Texto livre, 27 valores diferentes |
| `origeNotif` | string | Órgão notificador, 7 valores (com variações) |
| `dataNotifi` | string | Data `YYYY-MM-DD`, entre 2017 e 2026 |
| `Lon` / `Lat` | número | Centro do círculo |

### Problemas encontrados

1. **Feição sem geometria:** o processo `00391-00006974/2026-51` tem um MultiPolygon vazio. Isso se resolve gerando o círculo a partir de `Lon`/`Lat`.
2. **Duas feições no mesmo ponto** (-48.070864, -15.804477): os processos `00391-00001950/2018-04` e `00391-00009460/2025-77`. Isso é aceitável, e a consulta vai devolver os dois.
3. **Textos sujos:**
   - Há `\t` no fim de alguns valores, como `"IBRAM (SULAM/DIREM)\t"`. Isso faz o mesmo órgão aparecer como dois valores diferentes, 14 vezes cada.
   - Falta um parêntese em `"IBRAM (SULAM/DIREM"`.
   - Há um valor corrompido: `"NULHidrocarbonetos (benzeno)L"`.
   - `tipoContam` não é padronizado, por exemplo "Benzeno (BTEX)", "Benzeno(BTEX)" e "Benzeno. Etilbenzeno e Xilenos".
   - "não informado" e "Nao se aplica" devem virar `NULL`.
4. **`Possui_Out` está vazio em 5 registros.** Esse campo não entra no modelo final (ver seção 3).

---

## 2. Como representar o círculo no PostgreSQL

O tipo nativo `circle` do PostgreSQL **não serve**. Ele trabalha num plano cartesiano, não tem SRID e o raio ficaria em graus. O PostGIS também não tem um tipo "círculo".

**Decisão:** guardar o **centro (ponto) e o raio em metros**, e gerar o polígono a partir deles.

```sql
ponto   geometry(Point, 4674) NOT NULL,
raio_m  numeric(8,2) NOT NULL DEFAULT 300 CHECK (raio_m > 0),
area    geometry(Polygon, 4674)
        GENERATED ALWAYS AS (ST_Buffer(ponto::geography, raio_m)::geometry) STORED
```

Por que essa forma:

- **O ponto e o raio são o dado de verdade.** Se o raio ou o centro mudarem, o polígono é recalculado sozinho.
- **O `::geography` faz o raio ser em metros reais.** Em `geometry` com SRID 4674 o raio seria em graus.
- **O polígono gerado (`area`)** serve para desenhar no mapa e permite um índice espacial (GIST) eficiente.
- **No front, ponto e raio bastam.** Google Maps, Leaflet e OpenLayers desenham um círculo nativo a partir do centro e do raio, o que é mais leve do que enviar 257 vértices por feição.

**Plano B:** se o Postgres recusar a coluna gerada por exigir função `IMMUTABLE` (depende da versão do PostGIS), use uma trigger `BEFORE INSERT OR UPDATE OF ponto, raio_m` que preenche `area`.

### Raio editável

- O padrão é **300 m**. Se o insert não informar o raio, ele fica com 300.
- O `CHECK (raio_m > 0)` impede gravar raio zero ou negativo. Se houver um limite máximo razoável, por exemplo 5000 m, inclua no mesmo `CHECK`.
- Um `UPDATE ... SET raio_m = 500` recalcula `area` e o índice na mesma operação.
- As consultas já usam o raio de cada registro, então não é preciso mudar nada nelas.

---

## 3. Modelo de dados

### Tabelas de domínio

```
tipo_restricao       (id smallint PK, descricao varchar)
  1 Judicial
  2 Ambiental
  3 Contaminante

atividade_restrita   (id smallint PK, descricao varchar)
  1 Comercial
  2 Abastecimento humano
  3 Agrícola
```

Opcional: uma terceira tabela de domínio para `origem_notificacao`, já que há só uns 7 órgãos.

### Tabela principal: `area_restricao` (ou `area_restricao_outorga`)

| Coluna | Tipo | Observação |
|---|---|---|
| `id` | serial PK | |
| `numero_processo` | varchar(30) NOT NULL | Pode ser UNIQUE, ou FK para a tabela de processo se o processo já existir lá |
| `tipo_restricao_id` | smallint FK, NOT NULL | Aponta para `tipo_restricao` |
| `atividade_restrita_id` | smallint FK, NOT NULL | Aponta para `atividade_restrita` (ver a pendência da seção 6) |
| `contaminante` | text NULL | `NULL` para "não se aplica"; o front mostra o texto |
| `origem_notificacao` | varchar(100) | Órgão notificador |
| `data_notificacao` | date | |
| `ponto` | geometry(Point,4674) NOT NULL | Centro do círculo, com índice GIST |
| `raio_m` | numeric(8,2) NOT NULL DEFAULT 300 | `CHECK (raio_m > 0)` |
| `area` | geometry(Polygon,4674), gerada | Com índice GIST |
| `ativo` | boolean DEFAULT true | Permite desativar a restrição após remediação sem apagar o registro |
| `data_fim` | date NULL | Opcional: quando a restrição deixou de valer |
| `observacao` | text NULL | Detalhes do laudo ou da notificação |
| `atualizado_em` / `atualizado_por` | timestamp / FK usuário | Opcional: rastreia quem editou o raio ou o centro |

Campos do GeoJSON que **não entram**: `Possui_Out` (pode ser obtido cruzando com as outorgas) e o polígono original (é gerado a partir de `Lon`, `Lat` e `raio_m`).

Mapeamento do GeoJSON para a tabela:

| GeoJSON | Tabela |
|---|---|
| `Num_Proc` | `numero_processo` |
| `tipoRestri` | `tipo_restricao_id` |
| `atividRest` | `atividade_restrita_id` |
| `tipoContam` | `contaminante` |
| `origeNotif` | `origem_notificacao` |
| `dataNotifi` | `data_notificacao` |
| `Lon`, `Lat` | `ponto` (`ST_SetSRID(ST_MakePoint(Lon, Lat), 4674)`) |
| (padrão) | `raio_m` = 300 |

---

## 4. Saber se uma coordenada está dentro de algum círculo

### A) Usar o polígono, com índice (recomendada)

```sql
CREATE INDEX ON area_restricao USING gist (area);

SELECT *
FROM area_restricao
WHERE ativo
  AND ST_Intersects(area, ST_SetSRID(ST_MakePoint(:lon, :lat), 4674));
```

### B) Usar a distância até o centro (precisão exata)

```sql
SELECT *, ST_Distance(ponto::geography, p::geography) AS distancia_m
FROM area_restricao, ST_SetSRID(ST_MakePoint(:lon, :lat), 4674) p
WHERE ativo
  AND ST_DWithin(ponto::geography, p::geography, raio_m);
```

Limitação da B: como cada linha tem o seu próprio raio, o índice não ajuda muito. Com dezenas ou centenas de registros isso não faz diferença.

### Combinação sugerida

Filtrar com a A, que usa o índice, e devolver a `distancia_m` da B na mesma consulta. Isso permite mostrar, por exemplo, "a 120 m do centro da restrição".

Crie a função `area_restricao_find_by_point(longitude, latitude)` seguindo o padrão das que já existem, como `postgres/functions/bacia-unidade - find by point.sql`. Ela deve devolver o processo, o tipo de restrição, a atividade, o contaminante, a origem, a data, o raio e a distância.

---

## 5. Integração com o sistema

- **No cadastro ou edição de interferência:** quando o usuário informa a coordenada, o backend chama `area_restricao_find_by_point`.
  - Se retornar alguma linha, o sistema bloqueia ou alerta e mostra o processo, o motivo, o contaminante e a distância.
  - Faça essa checagem **no backend**, por exemplo dentro de `postgres/functions/interferencia - upsert.sql` ou antes de chamá-lo. Não confie só no front.
- **Bloquear ou só avisar:**
  - Se a regra for rígida, o upsert pode lançar uma exceção.
  - Se o analista puder decidir, por exemplo numa restrição judicial já resolvida, devolva um aviso e deixe a decisão com ele.
- **No mapa:**
  - Desenhe os círculos, a partir do centro e do raio, como uma camada de alerta, para o analista ver a área antes de lançar o ponto.
  - Se a edição for pelo mapa (Google Maps: `editable: true` e o evento `radius_changed`), arredonde o raio antes de gravar.
  - Se a edição for por formulário, use um campo numérico em metros, já preenchido com 300.

---

## 6. Importação do GeoJSON

1. **Não importe o polígono do arquivo.** Monte o ponto a partir de `Lon` e `Lat`. Isso também resolve a feição sem geometria (`00391-00006974/2026-51`).
2. **Não informe o raio.** Os 34 registros têm 300 m, que é o padrão.
3. **Limpe os textos antes de gravar:**
   - tire os `\t` do fim dos valores com trim;
   - corrija `"IBRAM (SULAM/DIREM"`;
   - corrija `"NULHidrocarbonetos (benzeno)L"`;
   - troque "não informado" e "Nao se aplica" por `NULL`;
   - se possível, padronize os nomes de contaminantes e de órgãos.
4. **Converta** `dataNotifi` para `date`.
5. **Mantenha os dois processos** que estão no mesmo ponto.

---

## 7. Pendências

- [ ] **A atividade restrita bloqueia tudo ou só aquela atividade?** Confirmar com a área técnica.
  - Se bloquear qualquer outorga, a consulta só responde "está dentro, sim ou não".
  - Se bloquear só a atividade, a função recebe também a finalidade da interferência e compara com a atividade restrita. Nesse caso, se uma área puder restringir mais de uma atividade, `atividade_restrita_id` sai da tabela principal e entra uma tabela de ligação `area_restricao_atividade (area_restricao_id, atividade_restrita_id)`.
- [ ] **Bloqueio rígido (exceção) ou apenas aviso** ao cadastrar uma interferência dentro de uma área.
- [ ] **`numero_processo`:** decidir se vira FK para a tabela de processo existente.
- [ ] **`origem_notificacao`:** decidir se vira tabela de domínio.
- [ ] **Raio máximo:** definir se existe um limite para o `CHECK`.
- [ ] **Histórico de edições:** decidir entre colunas de auditoria e uma tabela de histórico.
- [ ] **Verificar `json/area-de-restricao-1.geojson`:** confirmar se é uma versão nova desta mesma camada.

---

## 8. Próximos passos

1. Fechar as pendências da seção 7.
2. Criar as tabelas de domínio com os dados iniciais.
3. Criar a tabela `area_restricao` com os índices GIST.
4. Criar o script de importação a partir do GeoJSON, com a limpeza dos textos.
5. Criar a função `area_restricao_find_by_point`.
6. Ligar a verificação ao upsert de interferência e expor um endpoint para o front.
7. Criar a camada no mapa do front, com o círculo editável.
