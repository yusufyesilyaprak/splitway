// Durum kodu taşıyan hata. Route'lar fırlatır, app.js'teki yakalayıcı cevaba çevirir.
class HttpError extends Error {
  constructor(status, message) {
    super(message);
    this.status = status;
  }
}

module.exports = { HttpError };
