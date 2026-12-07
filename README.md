# Projeto de Manipulação de Bacias Hidrográficas e Cálculo de Demanda Hídrica no DF

## Descrição
Este projeto visa a manipulação e análise de bacias hidrográficas georreferenciadas no Distrito Federal, além do cálculo da demanda hídrica com base nos pontos de pesquisa nas bacias.

## Objetivos
- Realizar a identificação e delimitação das bacias hidrográficas do Distrito Federal.
- Coletar dados de pontos específicos dentro das bacias para análise da demanda hídrica.
- Implementar cálculos para estimar a demanda de água com base nos pontos de pesquisa.
- Apresentar visualizações e relatórios com os resultados obtidos.

## Tecnologias Utilizadas
- Linguagem de Programação: Javascript
- Bibliotecas: Turf
- Ferramentas GIS (Sistemas de Informação Geográfica): Gmaps API
- Banco de Dados Geoespaciais: PostGIS

## Deploy e arquivos da pasta `json`

Todo push na branch `main` publica o backend no Azure automaticamente. Dois arquivos **não vão junto**, porque são grandes demais para o GitHub, e o backend **não inicia sem eles** (responde erro 500):

- `json/a-d-bho-211022.json` (199 MB)
- `json/rios-df-141223.json` (86 MB)

Eles são enviados manualmente para o servidor. Até 07/12/2026, o deploy apagava esses arquivos, e era preciso reenviá-los depois do push. Agora o workflow usa `clean: false`, que mantém no servidor o que foi enviado manualmente. **Não remova essa opção.**

Com `clean: false`, arquivos excluídos do projeto também continuam no servidor. Se for preciso, apague-os manualmente.

### Se o backend responder erro 500 depois de um push

1. No portal do Azure, abra `app-sis-out-srh-backend-01` > **Ferramentas Avançadas** > **Ir** > **Debug console** > **CMD**.
2. Veja se os dois arquivos estão lá:

   ```bat
   dir "%HOME%\site\wwwroot\json"
   ```

3. Se a pasta não existir, crie:

   ```bat
   mkdir "%HOME%\site\wwwroot\json"
   ```

4. Envie os arquivos que faltam para `/site/wwwroot/json` pelo FileZilla ([como conectar](file-zilla-connection.md)).
5. Reinicie o aplicativo no portal do Azure.
