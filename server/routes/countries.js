const { Router } = require('express');
const countries = require('world-countries');
const { HttpError } = require('../utils/httpError');

const router = Router();

// Aramada büyük/küçük harf ve aksan farkını yok sayar: "İtalya" ve "italya" aynıdır.
const normalize = (text) =>
  text
    .toLocaleLowerCase('tr')
    .replaceAll('ı', 'i')
    .normalize('NFD')
    .replace(/\p{M}/gu, '');

// Ülke listesi pakette hazır geldiği için bir kez hazırlanıp bellekte tutulur.
const list = countries.map((c) => ({
  name: c.translations.tur?.common ?? c.name.common,
  code: c.cca2,
  currency: Object.keys(c.currencies)[0] ?? '',
  flagUrl: `https://flagcdn.com/w160/${c.cca2.toLowerCase()}.png`,
  names: [c.translations.tur?.common ?? '', c.name.common].map(normalize),
}));

router.get('/', (req, res) => {
  const query = normalize(String(req.query.q ?? '').trim());
  if (query.length < 2) throw new HttpError(400, 'En az 2 harf yazın');

  const starts = (c) => c.names.some((n) => n.startsWith(query));
  const results = list
    .filter((c) => c.names.some((n) => n.includes(query)))
    .sort((a, b) => starts(b) - starts(a) || a.name.localeCompare(b.name, 'tr'))
    .slice(0, 10)
    .map(({ names, ...country }) => country);
  res.json(results);
});

module.exports = router;
