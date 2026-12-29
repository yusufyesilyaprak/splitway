// Gerçek güvenlik kuralları ve gerçek sunucu koduyla uçtan uca testler.
// Emülatörler açıkken: npm run test:emulator (emülatör verisini sıfırlar)
const assert = require('node:assert/strict');
const fs = require('fs');
const path = require('path');
const { initializeTestEnvironment, assertFails, assertSucceeds } = require('@firebase/rules-unit-testing');
const {
  doc, collection, collectionGroup, query, where, getDoc, getDocs, setDoc, addDoc, updateDoc, deleteDoc,
  writeBatch, serverTimestamp, Timestamp, deleteField, setLogLevel,
} = require('firebase/firestore');
const app = require('../../app');
const { db } = require('../../firebase');
const { seed, PASSWORD } = require('../../scripts/seed');

setLogLevel('silent'); // Beklenen "permission-denied" uyarıları ekranı doldurmasın
const AUTH = 'http://127.0.0.1:9099/identitytoolkit.googleapis.com/v1/accounts';
const tests = [];
const test = (name, fn) => tests.push([name, fn]);

let env;
let api;
const as = (uid, verified = true) =>
  env.authenticatedContext(uid, { email: `${uid}@test.com`, email_verified: verified }).firestore();

async function token(uid) {
  const res = await fetch(`${AUTH}:signInWithPassword?key=test`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ email: `${uid}@test.com`, password: PASSWORD, returnSecureToken: true }),
  });
  return (await res.json()).idToken;
}
async function call(uid, method, url, body) {
  const res = await fetch(api + url, {
    method,
    headers: { Authorization: `Bearer ${await token(uid)}`, 'Content-Type': 'application/json' },
    body: body && JSON.stringify(body),
  });
  return { status: res.status, body: res.status === 204 ? null : await res.json() };
}

const newPlace = (uid) => ({
  name: 'Oslo', country: 'Norveç', countryCode: 'NO', currency: 'NOK', note: '', priority: 1,
  flagUrl: 'https://flagcdn.com/w160/no.png', visited: false, createdBy: uid, createdAt: serverTimestamp(),
});
const newExpense = (uid) => ({
  title: 'Kahve', amount: 100, currency: 'TRY', amountTry: 100, paidBy: uid, placeId: null,
  createdBy: uid, createdAt: serverTimestamp(), date: Timestamp.now(),
});
const newGroup = (uid) => ({
  name: 'Yeni', ownerId: uid, inviteCode: 'ABC234', memberIds: [uid], memberNames: { [uid]: 'X' },
  createdAt: serverTimestamp(),
});
const groupRef = (uid) => doc(as(uid), 'groups/demo');
const expensesOf = (uid) => collection(as(uid), 'groups/demo/expenses');
const firstExpenseOf = async (uid, creator) =>
  (await getDocs(query(expensesOf(uid), where('createdBy', '==', creator)))).docs[0].ref;

// ---------- Kurallar: okuma ----------
test('üye grubu, yerleri ve harcamaları okur', async () => {
  await assertSucceeds(getDoc(groupRef('ayse')));
  const groups = query(collection(as('ayse'), 'groups'), where('memberIds', 'array-contains', 'ayse'));
  assert.equal((await assertSucceeds(getDocs(groups))).size, 1);
  assert.equal((await assertSucceeds(getDocs(expensesOf('ayse')))).size, 8);
});
test('yabancı ve oturumsuz kişi hiçbir şey okuyamaz', async () => {
  for (const f of [as('yabanci'), env.unauthenticatedContext().firestore()]) {
    await assertFails(getDoc(doc(f, 'groups/demo')));
    await assertFails(getDocs(collection(f, 'groups')));
    await assertFails(getDocs(query(collection(f, 'groups'), where('inviteCode', '==', 'DEMO26'))));
    await assertFails(getDocs(collection(f, 'groups/demo/places')));
    await assertFails(getDocs(collection(f, 'groups/demo/expenses')));
    await assertFails(getDocs(collectionGroup(f, 'expenses')));
    await assertFails(getDoc(doc(f, 'users/ali')));
  }
});
test('e-postası doğrulanmamış üye gruba erişemez, sadece kendi profilini görür', async () => {
  const f = as('ayse', false);
  await assertFails(getDoc(doc(f, 'groups/demo')));
  await assertFails(getDocs(collection(f, 'groups/demo/places')));
  await assertFails(getDocs(collection(f, 'groups/demo/expenses')));
  await assertFails(addDoc(collection(f, 'groups'), newGroup('ayse')));
  await assertSucceeds(getDoc(doc(f, 'users/ayse')));
});
test('üyeler birbirinin e-postasını okuyamaz', async () => {
  await assertSucceeds(getDoc(doc(as('ali'), 'users/ali')));
  await assertFails(getDoc(doc(as('ayse'), 'users/ali')));
});

// ---------- Kurallar: kullanıcı ve grup ----------
test('profil: yeni kullanıcı kendi belgesini okur, oluşturur ve günceller', async () => {
  const ref = doc(as('deniz'), 'users/deniz');
  assert.equal((await assertSucceeds(getDoc(ref))).exists(), false);
  await assertFails(setDoc(ref, { name: 'D', email: 'baska@test.com', createdAt: serverTimestamp() }));
  await assertSucceeds(setDoc(ref, { name: 'Deniz', email: 'deniz@test.com', createdAt: serverTimestamp() }));
  await assertFails(updateDoc(ref, { isAdmin: true }));
  await assertFails(updateDoc(ref, { name: 'x'.repeat(51) }));
  await assertFails(setDoc(doc(as('deniz'), 'users/ali'), { name: 'D', email: 'deniz@test.com', createdAt: serverTimestamp() }));
});
test('isim değişikliği profil ve grupta birlikte yazılır', async () => {
  const f = as('ayse');
  const batch = writeBatch(f);
  batch.update(doc(f, 'users/ayse'), { name: 'Ayşe Y.' });
  batch.update(doc(f, 'groups/demo'), { 'memberNames.ayse': 'Ayşe Y.' });
  await assertSucceeds(batch.commit());
});
test('avatar: listeden seçilir, herkes sadece kendininkini değiştirir', async () => {
  const f = as('ayse');
  const batch = writeBatch(f);
  batch.update(doc(f, 'users/ayse'), { avatar: 'elif' });
  batch.update(doc(f, 'groups/demo'), { 'memberAvatars.ayse': 'elif' }); // Alan ilk kez oluşur
  await assertSucceeds(batch.commit());
  await assertSucceeds(updateDoc(groupRef('ali'), { 'memberAvatars.ali': 'mert' }));
  await assertSucceeds(updateDoc(groupRef('ayse'), { 'memberAvatars.ayse': 'ada' }));
  await assertFails(updateDoc(groupRef('ayse'), { 'memberAvatars.ali': 'ada' }));
  await assertFails(updateDoc(groupRef('ayse'), { memberAvatars: { ayse: 'ada' } })); // Ali'ninki silinirdi
  await assertFails(updateDoc(groupRef('ayse'), { 'memberAvatars.ayse': 'x'.repeat(1000) }));
  await assertFails(updateDoc(groupRef('ayse'), { 'memberAvatars.ayse': 5 }));
  await assertFails(updateDoc(groupRef('ayse'), { 'memberAvatars.ayse': 'elif', ownerId: 'ayse' }));
  await assertFails(updateDoc(groupRef('yabanci'), { 'memberAvatars.yabanci': 'elif' }));
  await assertFails(updateDoc(doc(as('ayse', false), 'groups/demo'), { 'memberAvatars.ayse': 'elif' }));
  await assertFails(updateDoc(doc(f, 'users/ayse'), { avatar: 'yok' }));
});
test('avatar: yeni grupta ve gruba katılınca taşınır, çıkınca silinir', async () => {
  const groups = collection(as('can'), 'groups');
  await assertSucceeds(addDoc(groups, { ...newGroup('can'), memberAvatars: { can: 'bora' } }));
  await assertFails(addDoc(groups, { ...newGroup('can'), memberAvatars: { can: 'yok' } }));
  await assertFails(addDoc(groups, { ...newGroup('can'), memberAvatars: { ali: 'bora' } }));

  const demo = async () => (await db.doc('groups/demo').get()).data();
  const paid = await db.collection('groups/demo/expenses').where('paidBy', '==', 'can').get();
  await Promise.all(paid.docs.map((d) => d.ref.delete()));
  assert.equal((await call('can', 'DELETE', '/api/groups/demo/members/can')).status, 204); // Avatarsız üye
  await db.doc('users/can').update({ avatar: 'bora' });
  assert.equal((await call('can', 'POST', '/api/groups/join', { code: 'DEMO26' })).status, 200);
  assert.deepEqual((await demo()).memberAvatars, { can: 'bora' });
  assert.equal((await call('can', 'DELETE', '/api/groups/demo/members/can')).status, 204);
  assert.deepEqual((await demo()).memberAvatars ?? {}, {});
});
test('grup kurma: sadece kendini sahip ve tek üye yapabilir', async () => {
  const groups = collection(as('can'), 'groups');
  await assertSucceeds(addDoc(groups, newGroup('can')));
  await assertFails(addDoc(groups, newGroup('ali')));
  await assertFails(addDoc(groups, { ...newGroup('can'), memberIds: ['can', 'ali'] }));
  await assertFails(addDoc(groups, { ...newGroup('can'), inviteCode: 'kısa' }));
  await assertFails(addDoc(groups, { ...newGroup('can'), fazladan: 1 }));
});
test('kimse kendini gruba ekleyemez, sahipliği alamaz, grubu doğrudan silemez', async () => {
  await assertFails(updateDoc(groupRef('yabanci'), { memberIds: ['ali', 'ayse', 'can', 'yabanci'] }));
  await assertFails(updateDoc(groupRef('ayse'), { ownerId: 'ayse' }));
  await assertFails(updateDoc(groupRef('ali'), { memberIds: ['ali'] }));
  await assertFails(updateDoc(groupRef('ali'), { inviteCode: 'ZZZZZZ' }));
  await assertFails(deleteDoc(groupRef('ali')));
});
test('grup adını sahip, üye adını sadece kendisi değiştirir', async () => {
  await assertSucceeds(updateDoc(groupRef('ali'), { name: 'Yeni ad' }));
  await assertFails(updateDoc(groupRef('ayse'), { name: 'Ele geçirildi' }));
  await assertFails(updateDoc(groupRef('ayse'), { 'memberNames.ali': 'Sahte' }));
  await assertFails(updateDoc(groupRef('ayse'), { 'memberNames.ayse': deleteField() }));
});

// ---------- Kurallar: yerler ve harcamalar ----------
test('yer: üye ekler, günceller, siler; bozuk veri reddedilir', async () => {
  const places = collection(as('can'), 'groups/demo/places');
  const ref = await assertSucceeds(addDoc(places, newPlace('can')));
  await assertSucceeds(updateDoc(ref, { visited: true }));
  await assertFails(updateDoc(ref, { priority: 9 }));
  await assertFails(updateDoc(ref, { note: 'x'.repeat(501) }));
  await assertFails(updateDoc(ref, { createdBy: 'ali' }));
  await assertFails(updateDoc(ref, { flagUrl: 'https://kotu.example/takip.png' }));
  await assertFails(addDoc(places, newPlace('ali')));
  await assertFails(addDoc(collection(as('yabanci'), 'groups/demo/places'), newPlace('yabanci')));
  await assertSucceeds(deleteDoc(ref));
});
test('harcama: bozuk veri reddedilir', async () => {
  await assertSucceeds(addDoc(expensesOf('can'), newExpense('can'))); // Dükkân adı olmayan eski sürüm
  const ref = await assertSucceeds(addDoc(expensesOf('can'), { ...newExpense('can'), shop: 'Zara', category: 'shopping' }));
  await assertSucceeds(updateDoc(ref, { shop: '' }));
  await assertFails(updateDoc(ref, { shop: 'x'.repeat(81) }));
  for (const wrong of [
    { amount: -5, amountTry: -5 }, { amount: 0, amountTry: 0 }, { amount: '100' }, { amountTry: 1 },
    { paidBy: 'yabanci' }, { createdBy: 'ali' }, { title: '' }, { shop: 5 }, { category: 'yok' }, { category: 1 }, { currency: 'try' }, { fazladan: 1 },
    { createdAt: Timestamp.fromDate(new Date(2020, 1, 1)) },
  ]) {
    await assertFails(addDoc(expensesOf('can'), { ...newExpense('can'), ...wrong }));
  }
});
test('harcama: ekleyen ve sahip değiştirir, diğer üye değiştiremez', async () => {
  const byAyse = await firstExpenseOf('ayse', 'ayse');
  await assertSucceeds(updateDoc(byAyse, { title: 'Düzeltildi' }));
  await assertSucceeds(updateDoc(doc(as('ali'), byAyse.path), { title: 'Sahip düzeltti' }));
  await assertFails(updateDoc(doc(as('can'), byAyse.path), { title: 'İzinsiz' }));
  await assertFails(deleteDoc(doc(as('can'), byAyse.path)));
  await assertSucceeds(deleteDoc(doc(as('ali'), byAyse.path)));
});

// ---------- Sunucu ----------
test('sunucu: katılma', async () => {
  await db.doc('groups/demo').update({ memberIds: ['ali', 'ayse'], 'memberNames.can': '-' });
  await assertFails(getDoc(groupRef('can')));
  const joined = await call('can', 'POST', '/api/groups/join', { code: 'demo26' });
  assert.deepEqual(joined, { status: 200, body: { groupId: 'demo', name: 'Avrupa turu' } });
  assert.equal((await assertSucceeds(getDoc(groupRef('can')))).data().memberNames.can, 'Can');
  assert.equal((await call('can', 'POST', '/api/groups/join', { code: 'DEMO26' })).status, 409);
  assert.equal((await call('can', 'POST', '/api/groups/join', { code: 'YOKYOK' })).status, 404);
});
test('sunucu: hesaplaşma herkesi eşitler', async () => {
  const { status, body } = await call('ayse', 'GET', '/api/groups/demo/settlement');
  assert.equal(status, 200);
  const cents = (n) => Math.round(n * 100);
  const spent = (await db.collection('groups/demo/expenses').get()).docs.map((d) => d.data());
  const net = { ali: 0, ayse: 0, can: 0 };
  for (const e of spent) net[e.paidBy] += cents(e.amountTry);
  for (const t of body.transfers) { net[t.from] += cents(t.amount); net[t.to] -= cents(t.amount); }
  const values = Object.values(net);
  assert.ok(Math.max(...values) - Math.min(...values) <= 1, JSON.stringify(net));
});
test('sunucu: üye çıkarma yetkisi ve ödeme kontrolü', async () => {
  assert.equal((await call('ayse', 'DELETE', '/api/groups/demo/members/can')).status, 403);
  assert.equal((await call('ali', 'DELETE', '/api/groups/demo/members/can')).status, 409);
  const paid = await db.collection('groups/demo/expenses').where('paidBy', '==', 'can').get();
  await Promise.all(paid.docs.map((d) => d.ref.delete()));
  assert.equal((await call('can', 'DELETE', '/api/groups/demo/members/can')).status, 204);
  await assertFails(getDoc(groupRef('can')));
});
test('sunucu: grup silinince alt koleksiyonlar da silinir', async () => {
  assert.equal((await call('ayse', 'DELETE', '/api/groups/demo')).status, 403);
  assert.equal((await call('ali', 'DELETE', '/api/groups/demo')).status, 204);
  for (const name of ['places', 'expenses']) {
    assert.equal((await db.collection(`groups/demo/${name}`).get()).size, 0);
  }
});
test('sunucu: gerçek Frankfurter kuru', async () => {
  const { status, body } = await call('ali', 'GET', '/api/convert?from=EUR&to=TRY&amount=20');
  assert.equal(status, 200);
  assert.ok(body.result > 20, JSON.stringify(body));
  assert.equal((await call('ali', 'GET', '/api/convert?from=XXX&to=TRY&amount=20')).status, 400);
});

(async () => {
  env = await initializeTestEnvironment({
    projectId: 'splitway-3a8f6',
    firestore: {
      host: '127.0.0.1', port: 8080,
      rules: fs.readFileSync(path.join(__dirname, '../../../firestore.rules'), 'utf8'),
    },
  });
  const server = app.listen(0);
  await new Promise((resolve) => server.once('listening', resolve));
  api = `http://127.0.0.1:${server.address().port}`;

  let failed = 0;
  for (const [name, fn] of tests) {
    await seed(); // Her test aynı temiz veriyle başlar
    try {
      await fn();
      console.log(`✓ ${name}`);
    } catch (err) {
      failed++;
      console.log(`✗ ${name}\n   ${err.stack}`);
    }
  }
  await seed();
  console.log(`\n${tests.length - failed} geçti, ${failed} kaldı`);
  process.exit(failed ? 1 : 0);
})();
