const { listRestrictionAreas, findRestrictionAreasByPoint } = require("../services/area-restricao-service");


exports.listRestrictionAreas = async (req, res) => {

  const incluirInativos = req.query.incluirInativos === 'true';

  try {
    const areas = await listRestrictionAreas(incluirInativos);
    res.status(200).json(areas);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
};

exports.findRestrictionAreasByPoint = async (req, res) => {

  const latitude = Number(req.query.latitude);
  const longitude = Number(req.query.longitude);

  const valida = (v, limite) => req.query[v] !== undefined && req.query[v] !== '' && Math.abs(Number(req.query[v])) <= limite;

  if (!valida('latitude', 90) || !valida('longitude', 180)) {
    return res.status(400).json({ error: 'Informe latitude e longitude válidas.' });
  }

  try {
    const areas = await findRestrictionAreasByPoint(latitude, longitude);

    res.status(200).json({
      restrita: areas.length > 0,
      areas,
    });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
};
