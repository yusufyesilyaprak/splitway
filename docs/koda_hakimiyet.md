# Koda hakimiyet notları

Hocanın değerlendirme kriterlerinin koddaki yerleri ve sorabileceği sorular. Değerlendirmede yapay zeka kullanılamaz ve her üye kodun tamamından sorumludur, bu yüzden cevapları ezberlemek yerine dosyayı açıp takip edin.

## Kriter nerede karşılanıyor?

| Kriter | Bakılacak yer |
|---|---|
| Arayüz ve ekran uyumu | `core/app_theme.dart`, `widgets/responsive.dart` (700 pikselden genişte iki sütun) |
| Modüler yapı, OOP | `models/`, `core/exceptions.dart` (soyut sınıf ve kalıtım), `widgets/` |
| State ve ekranlar arası iletişim | `providers/`, `screens/places/places_tab.dart` (`setState`, callback, `push<bool>` sonucu) |
| Form doğrulama | `utils/validators.dart`, `screens/expenses/expense_form_screen.dart` |
| Kimlik doğrulama | `services/auth_service.dart`, `providers/auth_provider.dart`, `screens/auth/` |
| Kalıcı veri, CRUD | `services/firestore_service.dart` |
| Güvenlik, hata yönetimi | `firestore.rules`, `server/middleware/verifyToken.js`, `core/exceptions.dart` |
| REST API | `services/api_service.dart`, `server/routes/` |

## Olası sorular

**Uygulama açılınca hangi ekranın geleceğine kim karar veriyor?**
`AuthGate`. `AuthProvider`'ı dinler: oturum yoksa `LoginScreen`, e-posta doğrulanmadıysa `VerifyEmailScreen`, ikisi de tamamsa `GroupsScreen`.

**`refreshUser` içinde neden önce token yenileniyor?**
Güvenlik kuralları `email_verified` değerini token'dan okur. Ekran değişmeden önce yeni token hazır olmazsa grupları okuma isteği reddedilir.

**`watch` ile `read` farkı ne?**
`context.watch` değişiklikte ekranı yeniden çizer, `build` içinde kullanılır. `context.read` değeri bir kez okur, buton işlemlerinde kullanılır.

**Form kapanınca liste kaydın yapıldığını nereden biliyor?**
Form `Navigator.pop(context, true)` ile kapanır, listeyi açan `await Navigator.push<bool>` bu sonucu alır. Geri tuşuyla çıkılırsa sonuç `null` olur ve mesaj gösterilmez.

**`if (!mounted) return;` neden var?**
`await` beklerken kullanıcı ekranı kapatmış olabilir. Kapanan ekranda `setState` çağırmak hata verir.

**Stream neden `build` içinde açılmıyor?**
`build` birçok kez çalışır, her seferinde Firestore yeniden dinlenirdi. Stream, State alanında bir kez oluşturulur.

**Düzenle butonunu gizlemek güvenlik için yeterli mi?**
Hayır. Asıl kontrol `firestore.rules` içindeki `canEdit()` fonksiyonudur. Buton sadece kullanım kolaylığı için gizlenir.

**Gruba katılma neden sunucuda?**
Kurallar kimsenin `memberIds` alanını değiştirmesine izin vermez, yoksa herkes kendini istediği gruba ekleyebilirdi. Sunucu kodu kontrol edip üyeyi admin yetkisiyle ekler.

**Sunucu isteği atanın kim olduğunu nereden biliyor?**
`ApiService` her isteğe `Authorization: Bearer <token>` ekler, `verifyToken.js` bunu Firebase ile doğrular. Token yoksa 401, e-posta doğrulanmamışsa 403 döner.

**Hesaplaşma nasıl hesaplanıyor?**
Tutarlar tam sayı kuruşa çevrilir. Herkesin bakiyesi ödediği eksi payıdır. En büyük borçlu en büyük alacaklıya öder, hesabı kapanan listeden düşer. Aynı algoritma Dart'ta (`settlement_calculator.dart`) ve sunucuda (`settlement.js`) var, sunucu kapalıysa cihazdaki çalışır.

**İnternet yokken ne olur?**
`ApiService` ve `FirestoreService` hataları `AppException` türüne çevirir, ekran Türkçe mesajı gösterir. Firestore yazmaları 10 saniye sonra kullanıcıya haber verir.
