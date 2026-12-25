// Express uygulaması. index.js'ten ayrı duruyor, böylece testler port açmadan kullanabiliyor.
const express = require('express');
const cors = require('cors');
const verifyToken = require('./middleware/verifyToken');
const { HttpError } = require('./utils/httpError');

const app = express();
app.use(cors());
app.use(express.json({ limit: '10kb' }));

app.get('/api/health', (req, res) => res.json({ status: 'ok' }));

// Bu satırdan sonraki bütün yollar geçerli bir Firebase ID token'ı ister.
app.use('/api', verifyToken);
app.use('/api/groups', require('./routes/groups'));
app.use('/api/groups', require('./routes/settlement'));
app.use('/api/convert', require('./routes/convert'));
app.use('/api/countries', require('./routes/countries'));

app.use((req, res) => res.status(404).json({ error: 'Adres bulunamadı' }));

// Ortak hata yakalayıcı. Express 5, async fonksiyonların hatalarını da buraya iletir.
app.use((err, req, res, next) => {
  if (err instanceof HttpError) {
    return res.status(err.status).json({ error: err.message });
  }
  if (err.type === 'entity.parse.failed') {
    return res.status(400).json({ error: 'Geçersiz JSON gövdesi' });
  }
  console.error(err); // Ayrıntı sadece sunucu logunda kalır, kullanıcıya sızdırılmaz.
  res.status(500).json({ error: 'Sunucuda beklenmeyen bir hata oluştu' });
});

module.exports = app;
