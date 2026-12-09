const express = require('express');
const { findExpiredGrants } = require('../controllers/outorga-vencida-controller');

const router = express.Router();

/**
 * Busca outorgas vencidas de um tipo de outorga, com paginação.
 * O vencimento é calculado com a data do dia da pesquisa.
 *
 * Exemplo: GET /expired-grants/find-expired-grants?tipo=subterranea&pagina=1&tamanho=30
 */
router.get('/find-expired-grants', findExpiredGrants);

module.exports = router;
