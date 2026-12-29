# Splitway

Arkadaş grupları için ortak gidilecek yerler listesi, gezi bütçesi ve borç hesaplaşması.

## Neler yapabilir?

- Davet koduyla ortak gezi grubuna katılma
- Gidilecek yerleri öncelik, not ve ülke bilgisiyle listeleme
- Farklı para birimlerinde harcama ekleme, tutarı TL'ye çevirme
- Harcama kategorileri ve kimin ne kadar ödediğini gösteren grafik
- Alışveriş yapılan dükkânın adını harcamayla birlikte saklama
- Profilden avatar seçme
- Kimin kime ne kadar ödeyeceğini hesaplama. Kuruş hatası olmaması için hesap tam sayıyla yapılır

Üç kişilik ekip olarak dönem sonu projesi için geliştirildi.

**Teknolojiler:** Flutter, Provider, Firebase Auth, Cloud Firestore, Node.js (Express), Frankfurter API

```
lib/        Flutter uygulaması (core, models, services, providers, screens, widgets, utils)
test/       Flutter testleri
server/     Express sunucusu ve testleri
firestore.rules
```

## İlk kurulum

1. [Firebase konsolunda](https://console.firebase.google.com/project/splitway-3a8f6) **Authentication → Email/Password** yöntemini açın ve bir **Firestore** veritabanı oluşturun. Kayıt olan kullanıcıya doğrulama e-postası gider, bağlantıyı açmadan gruplara giremez.
2. Güvenlik kurallarını yükleyin: `firebase deploy --only firestore:rules`
3. *Proje Ayarları → Hizmet Hesapları → Yeni özel anahtar* ile inen dosyayı `server/serviceAccountKey.json` olarak kaydedin. Bu dosya `.gitignore` içindedir, **GitHub'a yüklenmemeli** ve ekip içinde özelden paylaşılmalıdır.

## Çalıştırma

```
flutter pub get
flutter run
```

Uygulama Render'daki sunucuyu kullanır: https://splitway-server.onrender.com

Sunucu kodunu değiştirirken bilgisayardaki sunucuyla denemek için:

```
cd server
npm install
npm start
```

Ayrı bir terminalde, Android emülatörü için (gerçek telefonda `10.0.2.2` yerine bilgisayarın IP adresi yazılır):

```
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000
```

## Testler

```
flutter test
cd server
npm test
```

## Yerel test ortamı (gerçek Firebase'e dokunmaz)

Firebase emülatörleri **Java 25 veya üstü** ister. Java'nız eskiyse IntelliJ içindekini sadece o terminal için kullanabilirsiniz (klasör adı sürüme göre değişir):

```powershell
$env:JAVA_HOME = "C:\Program Files\JetBrains\IntelliJ IDEA 2026.2.1\jbr"; $env:PATH = "$env:JAVA_HOME\bin;$env:PATH"
```

Her satır ayrı bir terminalde, proje klasöründe çalıştırılır:

```
firebase emulators:start --only auth,firestore
npm --prefix server run start:emulator
flutter run -d chrome --dart-define=USE_EMULATORS=true
```

- `npm --prefix server run seed` örnek verileri yükler: 3 kullanıcı, 1 grup (kod `DEMO26`), 5 yer, 8 harcama. Hesaplar: `ali@test.com`, `ayse@test.com`, `can@test.com`, şifre `test1234`, e-postaları doğrulanmış sayılır. Yeni açılan hesabın doğrulama bağlantısı, emülatörün çalıştığı terminale yazılır.
- `npm --prefix server run test:emulator` güvenlik kurallarını ve sunucuyu uçtan uca dener.

İkisi de emülatördeki eski veriyi siler. Emülatör kapanınca veriler kaybolur.

## Sunucuyu Render'a yükleme

Ayarlar `render.yaml` içindedir.

1. [render.com](https://render.com) üzerinde GitHub ile hesap açın.
2. **New → Blueprint** ile bu depoyu seçin.
3. `FIREBASE_SERVICE_ACCOUNT` sorulunca `serviceAccountKey.json` dosyasının **içeriğinin tamamını** yapıştırın.
4. Kurulum bitince `https://SUNUCU-ADRESI/api/health` adresi `{"status":"ok"}` göstermeli.

Adres değişirse `lib/core/constants.dart` içindeki varsayılanı güncelleyin.

Ücretsiz sunucu 15 dakika istek almazsa uykuya geçer ve yaklaşık 1 dakikada uyanır. Demodan 2 dakika önce `/api/health` adresini açın.

## Telefona kurma (APK)

```powershell
flutter build apk --release --split-per-abi
```

Çıkan `build/app/outputs/flutter-apk/app-arm64-v8a-release.apk` dosyası güncel Android telefonların hepsinde çalışır. Dosyayı telefona gönderip açın, sorulursa "bilinmeyen kaynaklardan yükleme" iznini verin. Uygulama Render'daki sunucuya bağlanır, ek ayar gerekmez.

APK'yı hep aynı bilgisayarda derleyin. İmza bilgisayara özeldir, imzası farklı sürüm eskisinin üstüne kurulmaz.

## Borç hatırlatmaları

Hesapta borcu görünen kişiye 1, 6 ve 24 saat sonra bildirim gelir. 22:00–10:00 arasına düşenler 10:00'a kayar. Bildirimi sunucu göndermez, borçlunun telefonu kendisi zamanlar (`lib/services/reminder_service.dart`). Bu yüzden borç oluştuktan sonra borçlunun uygulamayı en az bir kez açması gerekir. Web'de çalışmaz.

## Sunucu API

`/api/health` dışındaki her istek `Authorization: Bearer <Firebase ID token>` ister. Token yoksa veya geçersizse 401, e-posta doğrulanmamışsa 403 döner. Hata biçimi: `{ "error": "mesaj" }`

| Metot | Yol | Cevap | Hatalar |
|---|---|---|---|
| GET | `/api/health` | `{ status }` | |
| POST | `/api/groups/join` `{ code }` | `{ groupId, name }` | 400, 404, 409 |
| DELETE | `/api/groups/:id/members/:uid` | 204 | 400, 403, 404, 409 |
| DELETE | `/api/groups/:id` | 204 | 403, 404 |
| GET | `/api/groups/:id/settlement` | `{ total, perPerson, transfers, paid }` | 403, 404 |
| GET | `/api/convert?from&to&amount` | `{ from, to, amount, rate, result }` | 400, 502 |
| GET | `/api/countries?q` | `[{ name, code, currency, flagUrl }]` | 400 |

## Yol haritasından farklar

- **REST Countries yerine `/api/countries`:** v3.1 kapatıldı, v5 API anahtarı istiyor. Ülke verisi sunucudaki `world-countries` paketinden, bayraklar flagcdn.com'dan gelir. Türkçe arama da çalışır.
- **Frankfurter adresi** `api.frankfurter.dev/v1` oldu.
- **`flutter_secure_storage` kullanılmadı:** Firebase Auth oturumu kendisi saklar ve token'ı yeniler. Ayrı bir kopya eskir ve fazladan risk olur.
- **Grup silme sunucuda:** Firestore bir belgeyi silince alt koleksiyonları silmez, yerler ve harcamalar sahipsiz kalırdı.
- **Harcama ödemiş üye çıkarılamaz ve çıkamaz (409):** yoksa hesaplaşma tutmaz. Üyeler gruptan kendileri çıkabilir.
- **`users` belgesini sadece sahibi okur:** içinde e-posta var. Üye adları ve seçilen avatarlar grubun `memberNames` ve `memberAvatars` alanlarından gelir.
- **Flutter projesi `app/` yerine depo kökünde.**
