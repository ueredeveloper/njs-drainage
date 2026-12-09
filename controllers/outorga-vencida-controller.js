const { findExpiredGrants, TIPOS_OUTORGA } = require("../services/outorga-vencida-service");


exports.findExpiredGrants = async (req, res) => {

  const { tipo } = req.query;

  if (!TIPOS_OUTORGA.includes(tipo)) {
    return res.status(400).json({ error: `Tipo inválido. Use: ${TIPOS_OUTORGA.join(', ')}` });
  }

  const pagina = Math.max(parseInt(req.query.pagina, 10) || 1, 1);
  const tamanho = Math.min(Math.max(parseInt(req.query.tamanho, 10) || 50, 1), 500);

  try {
    const { total, dados } = await findExpiredGrants(tipo, pagina, tamanho);

    res.status(200).json({
      tipo,
      pagina,
      tamanho,
      total,
      total_paginas: Math.ceil(total / tamanho),
      dados,
    });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
};
