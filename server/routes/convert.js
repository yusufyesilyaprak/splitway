const { Router } = require('express');
const axios = require('axios');
const { HttpError } = require('../utils/httpError');

const router = Router();
const CACHE_MS = 60 * 60 * 1000; // 1 saat
const cache = new Map(); // "EUR-TRY" -> { rate, savedAt }

async function getRate(from, to) {
  if (from === to) return 1;

  const key = `${from}-${to}`;
  const cached = cache.get(key);
  if (cached && Date.now() - cached.savedAt < CACHE_MS) return cached.rate;

  let data;
  try {
    ({ data } = await axios.get('https://api.frankfurter.dev/v1/latest', {
      params: { base: from, symbols: to },
      timeout: 8000,
    }));
  } catch (err) {
    // Frankfurter bilmediği para birimi için 4xx döner; bu bizim değil isteğin hatasıdır.
    const status = err.response?.status;
    if (status === 404 || status === 422) {
      throw new HttpError(400, 'Bu para birimi desteklenmiyor');
    }
    throw new HttpError(502, 'Döviz servisine ulaşılamadı');
  }

  const rate = data?.rates?.[to];
  if (typeof rate !== 'number') throw new HttpError(502, 'Döviz servisi geçersiz cevap verdi');
  cache.set(key, { rate, savedAt: Date.now() });
  return rate;
}

router.get('/', async (req, res) => {
  const from = String(req.query.from ?? '').toUpperCase();
  const to = String(req.query.to ?? '').toUpperCase();
  const amount = Number(req.query.amount);

  if (!/^[A-Z]{3}$/.test(from) || !/^[A-Z]{3}$/.test(to)) {
    throw new HttpError(400, 'Para birimi kodu 3 harf olmalı');
  }
  if (!Number.isFinite(amount) || amount <= 0) {
    throw new HttpError(400, 'Tutar sıfırdan büyük bir sayı olmalı');
  }

  const rate = await getRate(from, to);
  res.json({ from, to, amount, rate, result: Math.round(amount * rate * 100) / 100 });
});

module.exports = router;
