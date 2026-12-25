// Firebase Admin SDK bağlantısı. Kimlik bilgisi şu sırayla aranır:
//  1. FIREBASE_SERVICE_ACCOUNT ortam değişkeni (Render'da JSON içeriği)
//  2. server/serviceAccountKey.json (yerel geliştirme, git'e eklenmez)
//  3. Hiçbiri: yalnızca Firebase emülatörleriyle çalışır
const fs = require('fs');
const path = require('path');
const { initializeApp, cert } = require('firebase-admin/app');
const { getAuth } = require('firebase-admin/auth');
const { getFirestore } = require('firebase-admin/firestore');

const keyPath = path.join(__dirname, 'serviceAccountKey.json');

function options() {
  if (process.env.FIREBASE_SERVICE_ACCOUNT) {
    return { credential: cert(JSON.parse(process.env.FIREBASE_SERVICE_ACCOUNT)) };
  }
  if (fs.existsSync(keyPath)) {
    return { credential: cert(JSON.parse(fs.readFileSync(keyPath, 'utf8'))) };
  }
  if (!process.env.FIRESTORE_EMULATOR_HOST) {
    console.warn(
      'UYARI: serviceAccountKey.json bulunamadı. Grup ve hesaplaşma istekleri çalışmayacak.',
    );
  }
  return { projectId: process.env.FIREBASE_PROJECT_ID || 'splitway-3a8f6' };
}

const app = initializeApp(options());

module.exports = { auth: getAuth(app), db: getFirestore(app) };
