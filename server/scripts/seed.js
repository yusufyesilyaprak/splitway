// Emülatörü örnek verilerle doldurur: 3 kullanıcı, 1 grup, 5 yer, 8 harcama.
// Önceki emülatör verisini siler. Gerçek projede çalışmayı reddeder.
const { FieldValue, Timestamp } = require('firebase-admin/firestore');

const { FIRESTORE_EMULATOR_HOST: dbHost, FIREBASE_AUTH_EMULATOR_HOST: authHost } = process.env;
if (!dbHost || !authHost) {
  console.error('Seeder sadece emülatörde çalışır: npm run seed');
  process.exit(1);
}
const { auth, db } = require('../firebase');

const PROJECT = process.env.FIREBASE_PROJECT_ID || 'splitway-3a8f6';
const PASSWORD = 'test1234'; // Sadece emülatördeki sahte hesaplar için
const USERS = { ali: 'Ali', ayse: 'Ayşe', can: 'Can' };

const flag = (code) => (code ? `https://flagcdn.com/w160/${code.toLowerCase()}.png` : '');
const place = (name, country, countryCode, currency, priority, note = '', visited = false) => ({
  name, country, countryCode, currency, priority, note, visited, flagUrl: flag(countryCode),
});
const expense = (title, amount, currency, rate, paidBy, day, category, placeId = null, shop = '') => ({
  title, shop, category, amount, currency, paidBy, placeId,
  amountTry: Math.round(amount * rate * 100) / 100,
  date: Timestamp.fromDate(new Date(2026, 11, day)),
});

const PLACES = {
  roma: place('Roma', 'İtalya', 'IT', 'EUR', 3, 'Kolezyum biletini önceden al'),
  floransa: place('Floransa', 'İtalya', 'IT', 'EUR', 2),
  paris: place('Paris', 'Fransa', 'FR', 'EUR', 2, 'Louvre salı günü kapalı'),
  londra: place('Londra', 'Birleşik Krallık', 'GB', 'GBP', 1),
  atina: place('Atina', 'Yunanistan', 'GR', 'EUR', 2, '', true),
};
const EXPENSES = [
  expense('Uçak bileti', 9000, 'TRY', 1, 'ali', 1, 'transport'),
  expense('Otel', 240, 'EUR', 55, 'ayse', 2, 'lodging', 'atina'),
  expense('Akşam yemeği', 60, 'EUR', 55, 'can', 2, 'food', 'atina', 'Taverna Plaka'),
  expense('Müze', 45, 'EUR', 55, 'ali', 3, 'activity', 'atina'),
  expense('Taksi', 20, 'EUR', 55, 'can', 3, 'transport', 'atina'),
  expense('Kahvaltı', 750.5, 'TRY', 1, 'ayse', 4, 'food'),
  expense('Feribot', 90, 'EUR', 55, 'ali', 4, 'transport', 'atina'),
  expense('Market', 1249.99, 'TRY', 1, 'can', 5, 'shopping'),
];

async function seed() {
  // Emülatörlerin kendi temizleme adresleri, gerçek Firebase'de yoktur.
  await fetch(`http://${dbHost}/emulator/v1/projects/${PROJECT}/databases/(default)/documents`, { method: 'DELETE' });
  await fetch(`http://${authHost}/emulator/v1/projects/${PROJECT}/accounts`, { method: 'DELETE' });

  const createdAt = FieldValue.serverTimestamp();
  for (const [uid, name] of Object.entries(USERS)) {
    const email = `${uid}@test.com`;
    await auth.createUser({ uid, email, password: PASSWORD, displayName: name, emailVerified: true });
    await db.collection('users').doc(uid).set({ name, email, createdAt });
  }

  const group = db.collection('groups').doc('demo');
  await group.set({
    name: 'Avrupa turu', ownerId: 'ali', inviteCode: 'DEMO26',
    memberIds: Object.keys(USERS), memberNames: USERS, createdAt,
  });
  const batch = db.batch();
  for (const [id, data] of Object.entries(PLACES)) {
    batch.set(group.collection('places').doc(id), { ...data, createdBy: 'ali', createdAt });
  }
  for (const data of EXPENSES) {
    batch.set(group.collection('expenses').doc(), { ...data, createdBy: data.paidBy, createdAt });
  }
  await batch.commit();
}

module.exports = { seed, PASSWORD };

// scripts/emulator.js üzerinden doğrudan çalıştırıldığında:
if (process.argv[2]?.endsWith('seed.js')) {
  seed().then(
    () => console.log(`Hazır. Giriş: ali@test.com, ayse@test.com, can@test.com / ${PASSWORD}`),
    (err) => { console.error(err); process.exitCode = 1; },
  );
}
