const { auth } = require('../firebase');
const { HttpError } = require('../utils/httpError');

// "Authorization: Bearer <idToken>" başlığını doğrular ve kullanıcıyı req.user'a yazar.
module.exports = async function verifyToken(req, res, next) {
  const [scheme, token] = (req.headers.authorization || '').split(' ');
  if (scheme !== 'Bearer' || !token) {
    throw new HttpError(401, 'Oturum bilgisi eksik');
  }

  let decoded;
  try {
    decoded = await auth.verifyIdToken(token);
  } catch {
    throw new HttpError(401, 'Oturum geçersiz veya süresi dolmuş');
  }
  // Aynı kural firestore.rules içinde de var: doğrulanmamış hesap veriye erişemez.
  if (!decoded.email_verified) throw new HttpError(403, 'Önce e-posta adresinizi doğrulayın');
  req.user = { uid: decoded.uid, name: decoded.name };
  next();
};
