const { getClient } = require("../db");

// Tipos de outorga aceitos; cada um corresponde a uma tabela *_sync no banco
exports.TIPOS_OUTORGA = ['subterranea', 'superficial', 'barragem', 'lancamento_efluentes', 'lancamento_pluviais'];

/**
 * Busca outorgas vencidas de um tipo de outorga, com paginação.
 * O vencimento é sempre calculado com a data do dia da pesquisa (CURRENT_DATE no banco).
 *
 * @param {string} tipo - subterranea, superficial, barragem, lancamento_efluentes ou lancamento_pluviais.
 * @param {number} pagina - Página, a partir de 1.
 * @param {number} tamanho - Registros por página.
 * @returns {Promise<{total: number, dados: Array<object>}>}
 */
exports.findExpiredGrants = async (tipo, pagina, tamanho) => {

    let client;

    try {
        // Obtém um cliente de conexão com o banco de dados
        client = await getClient();

        // A data de referência é omitida para que a função use a data do dia
        const query = `SELECT * FROM find_expired_grants($1, $2, $3);`;

        const { rows } = await client.query(query, [tipo, pagina, tamanho]);

        // O total vem repetido em cada linha; separa da lista de dados
        const total = rows.length ? Number(rows[0].total) : 0;
        const dados = rows.map(({ total, ...row }) => row);

        return { total, dados };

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

}
