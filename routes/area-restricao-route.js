const express = require('express');
const { listRestrictionAreas, findRestrictionAreasByPoint } = require('../controllers/area-restricao-controller');

const router = express.Router();

/**
 * Lista as áreas de restrição de outorga (centro + raio em metros),
 * para desenhar os círculos no mapa. Por padrão só as ativas.
 *
 * Exemplo: GET /restriction-areas/list-all
 *          GET /restriction-areas/list-all?incluirInativos=true
 */
router.get('/list-all', listRestrictionAreas);

/**
 * Verifica se uma coordenada está dentro de alguma área de restrição.
 * Retorna { restrita: boolean, areas: [...] }, cada área com "distancia"
 * (metros até o centro), da mais próxima para a mais distante.
 *
 * Exemplo: GET /restriction-areas/find-by-point?latitude=-15.851426&longitude=-47.954376
 */
router.get('/find-by-point', findRestrictionAreasByPoint);

module.exports = router;
