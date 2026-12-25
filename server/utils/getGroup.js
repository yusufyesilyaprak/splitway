const { db } = require('../firebase');
const { HttpError } = require('./httpError');

// Grubu okur, yoksa 404 fırlatır.
module.exports = async function getGroup(id) {
  const ref = db.collection('groups').doc(id);
  const snap = await ref.get();
  if (!snap.exists) throw new HttpError(404, 'Grup bulunamadı');
  return { ref, data: snap.data() };
};
