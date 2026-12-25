// Firebase Admin SDK bağlantısı. Kimlik bilgisi şu sırayla aranır:
//  1. Emülatör modu: anahtar hiç okunmaz, gerçek projeye bağlanılamaz
//  2. FIREBASE_SERVICE_ACCOUNT ortam değişkeni (Render'da JSON içeriği)
//  3. server/serviceAccountKey.json (yerel geliştirme, git'e eklenmez)
const fs = require('fs');
const path = require('path');
const { initializeApp, cert } = require('firebase-admin/app');
const { getAuth } = require('firebase-admin/auth');
const { getFirestore } = require('firebase-admin/firestore');

const keyPath = path.join(__dirname, 'serviceAccountKey.json');

const projectId = process.env.FIREBASE_PROJECT_ID || 'splitway-3a8f6';

// JSON.parse'ın kendi hatası metnin bir parçasını içerir. Anahtar loglara
// yazılmasın diye onun yerine kendi mesajımızı veriyoruz.
function parseServiceAccount(text) {
  try {
    return JSON.parse(text);
  } catch {
    throw new Error('FIREBASE_SERVICE_ACCOUNT geçerli bir JSON değil. Dosyanın tamamını yapıştırın');
  }
}

function options() {
  const emulators = [process.env.FIRESTORE_EMULATOR_HOST, process.env.FIREBASE_AUTH_EMULATOR_HOST];
  if (emulators.some(Boolean)) {
    // Sadece biri ayarlıysa diğeri gerçek projeye giderdi.
    if (!emulators.every(Boolean)) throw new Error('İki emülatör adresi birlikte verilmeli');
    return { projectId };
  }
  if (process.env.FIREBASE_SERVICE_ACCOUNT) {
    return { credential: cert(parseServiceAccount(process.env.FIREBASE_SERVICE_ACCOUNT)) };
  }
  if (fs.existsSync(keyPath)) {
    return { credential: cert(JSON.parse(fs.readFileSync(keyPath, 'utf8'))) };
  }
  console.warn(
    'UYARI: serviceAccountKey.json bulunamadı. Grup ve hesaplaşma istekleri çalışmayacak.',
  );
  return { projectId };
}

const app = initializeApp(options());

module.exports = { auth: getAuth(app), db: getFirestore(app) };
