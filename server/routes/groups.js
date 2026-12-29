const { Router } = require('express');
const { FieldValue, FieldPath } = require('firebase-admin/firestore');
const { db } = require('../firebase');
const getGroup = require('../utils/getGroup');
const { HttpError } = require('../utils/httpError');

const router = Router();
const MAX_MEMBERS = 50;

// Davet koduyla gruba katılma. Kullanıcı memberIds alanını kendisi değiştiremediği için
// (firestore.rules) bu iş sunucuda, admin yetkisiyle yapılır.
router.post('/join', async (req, res) => {
  const code = String(req.body?.code ?? '').trim().toUpperCase();
  if (!/^[A-Z0-9]{6}$/.test(code)) {
    throw new HttpError(400, 'Davet kodu 6 karakter olmalı');
  }

  const { uid } = req.user;
  const userSnap = await db.collection('users').doc(uid).get();
  const name = userSnap.data()?.name || req.user.name || 'İsimsiz';
  const avatar = userSnap.data()?.avatar; // Seçilmediyse yok

  // Transaction: okuma ile yazma arasında grup değişirse işlem baştan denenir.
  const result = await db.runTransaction(async (tx) => {
    const found = await tx.get(db.collection('groups').where('inviteCode', '==', code).limit(1));
    if (found.empty) throw new HttpError(404, 'Bu kodla bir grup bulunamadı');

    const doc = found.docs[0];
    const group = doc.data();
    if (group.memberIds.includes(uid)) throw new HttpError(409, 'Zaten bu grubun üyesisiniz');
    if (group.memberIds.length >= MAX_MEMBERS) throw new HttpError(409, 'Grup dolu');

    tx.update(
      doc.ref,
      'memberIds', FieldValue.arrayUnion(uid),
      new FieldPath('memberNames', uid), name,
      ...(avatar ? [new FieldPath('memberAvatars', uid), avatar] : []),
    );
    return { groupId: doc.id, name: group.name };
  });
  res.json(result);
});

// Üye çıkarma: grup sahibi herkesi, üye ise sadece kendini çıkarabilir.
router.delete('/:id/members/:uid', async (req, res) => {
  const { id, uid } = req.params;
  const { ref, data } = await getGroup(id);

  if (![data.ownerId, uid].includes(req.user.uid)) {
    throw new HttpError(403, 'Bu işlemi sadece grup sahibi yapabilir');
  }
  if (uid === data.ownerId) throw new HttpError(400, 'Grup sahibi gruptan çıkarılamaz');
  if (!data.memberIds.includes(uid)) throw new HttpError(404, 'Üye bulunamadı');

  // Ödeme yapmış biri çıkarılırsa hesaplar tutmaz, o yüzden önce harcamaları çözülmeli.
  const paid = await ref.collection('expenses').where('paidBy', '==', uid).limit(1).get();
  if (!paid.empty) {
    throw new HttpError(409, 'Bu üyenin ödediği harcamalar var. Önce onlar silinmeli veya düzenlenmeli');
  }

  await ref.update(
    'memberIds', FieldValue.arrayRemove(uid),
    new FieldPath('memberNames', uid), FieldValue.delete(),
    new FieldPath('memberAvatars', uid), FieldValue.delete(),
  );
  res.status(204).end();
});

// Grubu alt koleksiyonlarıyla (places, expenses) birlikte siler. Firestore bir belge
// silinince alt koleksiyonları silmediği için istemci yerine sunucuda yapılır.
router.delete('/:id', async (req, res) => {
  const { ref, data } = await getGroup(req.params.id);
  if (data.ownerId !== req.user.uid) {
    throw new HttpError(403, 'Bu işlemi sadece grup sahibi yapabilir');
  }
  await db.recursiveDelete(ref);
  res.status(204).end();
});

module.exports = router;
