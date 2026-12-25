const { Router } = require('express');
const getGroup = require('../utils/getGroup');
const { HttpError } = require('../utils/httpError');
const { calculateSettlement } = require('../utils/settlement');

const router = Router();

// Kim kime ne kadar ödemeli? Sadece grup üyeleri görebilir.
router.get('/:id/settlement', async (req, res) => {
  const { ref, data } = await getGroup(req.params.id);
  if (!data.memberIds.includes(req.user.uid)) {
    throw new HttpError(403, 'Bu grubun üyesi değilsiniz');
  }
  const snap = await ref.collection('expenses').get();
  res.json(calculateSettlement(data.memberIds, snap.docs.map((d) => d.data())));
});

module.exports = router;
