// Verilen dosyayı yerel Firebase emülatörlerine bağlı olarak çalıştırır.
// Kullanım: node scripts/emulator.js index.js
const path = require('path');

process.env.FIRESTORE_EMULATOR_HOST = '127.0.0.1:8080';
process.env.FIREBASE_AUTH_EMULATOR_HOST = '127.0.0.1:9099';
process.env.PORT ||= '3001'; // 3000'de gerçek projeye bağlı sunucu çalışıyor olabilir

require(path.resolve(process.argv[2]));
