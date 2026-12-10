const { getClient } = require("../db");

/**
 * Executa uma função do banco que devolve JSONB e retorna esse JSON.
 *
 * @param {string} query - SQL com o resultado nomeado como "result".
 * @param {Array} values - Parâmetros da query.
 * @returns {Promise<Array<object>>}
 */
const runJsonQuery = async (query, values = []) => {

    let client;

    try {
        // Obtém um cliente de conexão com o banco de dados
        client = await getClient();

        const { rows } = await client.query(query, values);

        // A função devolve um array JSON no campo "result"
        return rows[0]?.result || [];

    } catch (err) {
        // Loga o erro e relança para ser tratado em nível superior
        console.error('Error executing query:', err.stack);
        throw err;
    } finally {
        // Encerra a conexão com o banco, independentemente de sucesso ou erro
        if (client) {
            await client.end();
        }
    }
};

/**
 * Lista as áreas de restrição de outorga, para desenhar os círculos no mapa.
 *
 * @param {boolean} incluirInativos - true traz também as áreas desativadas.
 * @returns {Promise<Array<object>>}
 */
exports.listRestrictionAreas = (incluirInativos = false) =>
    runJsonQuery(`SELECT list_restriction_areas($1) AS result;`, [incluirInativos]);

/**
 * Busca as áreas de restrição ativas que contêm a coordenada,
 * da mais próxima para a mais distante. Lista vazia = fora de qualquer área.
 *
 * @param {number} latitude
 * @param {number} longitude
 * @returns {Promise<Array<object>>}
 */
exports.findRestrictionAreasByPoint = (latitude, longitude) =>
    runJsonQuery(`SELECT find_restriction_areas_by_point($1, $2) AS result;`, [longitude, latitude]);
