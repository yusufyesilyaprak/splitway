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
| Grafik, çizim, animasyon | `widgets/spending_chart.dart`, `widgets/landmarks.dart`, `widgets/avatar.dart`, `widgets/pop_in.dart` |
| REST API | `services/api_service.dart`, `server/routes/` |

## Koddan örneklerle çalışma kâğıdı

Aşağıdaki parçalar projeden aynen alındı. Her birinin altında hocaya nasıl anlatacağınız yazıyor. Dosyayı açıp yerini kendiniz de bulun.

**Katmanlar:** Ekran (`screens/`) → Provider (`providers/`) → Servis (`services/`) → Firestore veya Express sunucusu. Ekran Firebase'i ve HTTP'yi doğrudan çağırmaz.

### Sayfaları bağlayan kod

#### 1. Uygulama açılınca hangi sayfa gelir?

`lib/screens/auth/auth_gate.dart`

```dart
final auth = context.watch<AuthProvider>();
if (!auth.isReady) {
  return const Scaffold(body: Center(child: CircularProgressIndicator()));
}
if (auth.currentUser == null) return const LoginScreen();
if (!auth.isEmailVerified) return const VerifyEmailScreen();
return const GroupsScreen();
```

- `watch` oturumu dinler. Giriş, doğrulama veya çıkış olunca bu `build` yeniden çalışır.
- Bu yüzden girişten sonra gruplar sayfasına `Navigator` ile gidilmez, sayfa kendiliğinden değişir.

#### 2. Gruplar sayfasından grup detayına geçiş

`lib/screens/groups/groups_screen.dart`, `_GroupCard`

```dart
onTap: () => Navigator.push(
  context,
  MaterialPageRoute<void>(
    builder: (_) => GroupDetailScreen(groupId: group.id),
  ),
),
```

- Bu parça iki sayfayı bağlar: karta dokununca `GroupDetailScreen` üste açılır.
- Grubun kendisi değil `id`'si gönderilir. Detay sayfası güncel grubu `GroupProvider.byId` ile alır, böylece ad değişince eski veri kalmaz.

#### 3. Formu açıp sonucunu bekleme

`lib/screens/expenses/expenses_tab.dart`, `_openForm`

```dart
Future<void> _openForm([Expense? expense]) async {
  final saved = await Navigator.push<bool>(
    context,
    MaterialPageRoute(
      builder: (_) =>
          ExpenseFormScreen(group: widget.group, expense: expense),
    ),
  );
  if (saved == true && mounted) showMessage(context, 'Harcama kaydedildi');
}
```

`lib/screens/expenses/expense_form_screen.dart`, `_save` fonksiyonunun sonu

```dart
if (ok) Navigator.pop(context, true);
```

- Listeden forma veri **constructor** ile gider (`group`, `expense`). `expense` boşsa ekleme, doluysa düzenleme modudur.
- Formdan listeye veri `pop` ile döner. Geri tuşuna basılırsa sonuç `null` olur ve mesaj çıkmaz.

#### 4. Alttan açılan pencereden seçim alma

`lib/screens/profile/profile_screen.dart`, `_changeAvatar`

```dart
Future<void> _changeAvatar(Avatar current) async {
  final auth = context.read<AuthProvider>();
  final avatar = await pickAvatar(context, current);
  if (avatar == null) return;
  final ok = await auth.updateAvatar(avatar.name);
  if (mounted) showMessage(context, ok ? 'Avatar güncellendi' : auth.error!);
}
```

- `pickAvatar` pencereyi açar ve seçilen avatarı döner. Seçmeden kapatılırsa `null` gelir ve hiçbir şey yazılmaz.
- `mounted` kontrolü, kayıt beklenirken sayfa kapandıysa hata çıkmasını önler.

### API'ye bağlanan kod

#### 5. Sunucuya giden her isteğin geçtiği yer

`lib/services/api_service.dart`, `_headers` ve `_send`

```dart
Future<Map<String, String>> _headers() async => {
  'Authorization': 'Bearer ${await getToken() ?? ''}',
  'Content-Type': 'application/json',
};
```

```dart
final uri = Uri.parse('$baseUrl$path').replace(queryParameters: query);
final request = http.Request(method, uri)..headers.addAll(await _headers());
if (body != null) request.body = jsonEncode(body);

final http.Response response;
try {
  response = await _client
      .send(request)
      .then(http.Response.fromStream)
      .timeout(timeout);
} on http.ClientException {
  throw const ApiException('Sunucuya ulaşılamadı');
} on TimeoutException {
  throw const ApiException('Sunucu cevap vermedi, tekrar deneyin');
}
return _handle(response);
```

- `Authorization` başlığı sunucuya isteği kimin attığını söyler.
- Tek yerde olduğu için token, zaman aşımı ve hata mesajı her istekte aynı çalışır.

#### 6. Bir API çağrısı: dövizi TL'ye çevirme

`lib/services/api_service.dart`, `convertToTry`

```dart
Future<double> convertToTry(double amount, String from) async {
  if (from == 'TRY') return amount;
  final json = await _send(
    'GET',
    '/api/convert',
    query: {'from': from, 'to': 'TRY', 'amount': '$amount'},
  );
  return _parse(
    () => ((json as Map<String, dynamic>)['result'] as num).toDouble(),
  );
}
```

- `GET /api/convert?from=EUR&to=TRY&amount=20` isteğini atar ve cevaptaki `result` alanını alır.
- TL seçiliyse sunucuya hiç gidilmez.

#### 7. Aynı isteğin sunucudaki karşılığı

`server/app.js` isteği doğru dosyaya yönlendirir:

```js
app.use('/api', verifyToken);
app.use('/api/groups', require('./routes/groups'));
app.use('/api/groups', require('./routes/settlement'));
app.use('/api/convert', require('./routes/convert'));
app.use('/api/countries', require('./routes/countries'));
```

`server/routes/convert.js`, `getRate` kuru dış servisten çeker:

```js
({ data } = await axios.get('https://api.frankfurter.dev/v1/latest', {
  params: { base: from, symbols: to },
  timeout: 8000,
}));
```

- Yol: Flutter → bizim Express sunucumuz → Frankfurter API → geri.
- `verifyToken` ilk sırada olduğu için token'ı olmayan hiçbir istek alttaki yollara ulaşamaz.
- Kur bir saat bellekte tutulur, her istekte Frankfurter'a gidilmez.

#### 8. Yazarken istek atmayı geciktirme (debounce)

`lib/screens/expenses/expense_form_screen.dart`, `_schedulePreview`

```dart
_debounce?.cancel();
setState(() => _preview = null);
final amount = parseAmount(_amount.text);
if (_currency == 'TRY' || amount == null || amount <= 0) return;
_debounce = Timer(
  const Duration(milliseconds: 500),
  () => _loadPreview(amount, _currency),
);
```

- Her tuşta eski sayaç iptal edilir. Kullanıcı 500 ms durunca tek istek gider.

#### 9. Sunucu kapalıysa cihazda hesaplama

`lib/screens/expenses/settlement_screen.dart`, `_calculate`

```dart
try {
  return await context.read<ApiService>().getSettlement(widget.group.id);
} on ApiException catch (e) {
  if (!e.isServerDown) rethrow;
  final expenses = await firestore.getExpenses(widget.group.id);
  _isLocal = true;
  return calculateSettlement(widget.group.memberIds, expenses);
}
```

- Sadece sunucuya ulaşılamadıysa veya sunucu hatası (5xx) varsa cihazda hesaplanır. Yetki hatası gibi durumlar `rethrow` ile ekrana gider.

### Veritabanına bağlanan kod

#### 10. Canlı dinleme

`lib/services/firestore_service.dart`, `watchMyGroups`

```dart
Stream<List<Group>> watchMyGroups(String uid) => _watch(
  _groups.where('memberIds', arrayContains: uid),
  Group.fromMap,
  // Yeni grup üstte. createdAt henüz gelmediyse grup az önce oluşturulmuştur.
  (a, b) => (b.createdAt ?? DateTime.now()).compareTo(
    a.createdAt ?? DateTime.now(),
  ),
);
```

- `arrayContains`: sadece benim üyesi olduğum gruplar gelir.
- `Stream` olduğu için arkadaş bir şey değiştirince ekran yenileme olmadan güncellenir.

#### 11. Aynı bilgiyi birden çok yere birlikte yazma

`lib/services/firestore_service.dart`, `_updateUser`

```dart
final groups = await _groups.where('memberIds', arrayContains: uid).get();
final batch = _db.batch()
  ..update(_db.collection('users').doc(uid), {field: value});
for (final doc in groups.docs) {
  batch.update(doc.reference, {'$groupField.$uid': value});
}
await batch.commit();
```

- İsim ve avatar hem profilde hem gruplarda durur. `batch` hepsini tek işlemde yazar: ya hepsi olur ya hiçbiri.

#### 12. Firestore belgesini nesneye çevirme

`lib/models/expense.dart`, `Expense.fromMap`

```dart
factory Expense.fromMap(String id, Map<String, dynamic> map) => Expense(
  id: id,
  title: map['title'] as String? ?? '',
  shop: map['shop'] as String? ?? '',
  category: ExpenseCategory.byName(map['category'] as String?),
  amount: (map['amount'] as num?)?.toDouble() ?? 0,
  currency: map['currency'] as String? ?? 'TRY',
  amountTry: (map['amountTry'] as num?)?.toDouble() ?? 0,
  paidBy: map['paidBy'] as String? ?? '',
  placeId: map['placeId'] as String?,
  createdBy: map['createdBy'] as String? ?? '',
  date: (map['date'] as Timestamp?)?.toDate() ?? DateTime(2000),
);
```

- `??` eksik alana varsayılan değer koyar. Dükkân adı ve kategori sonradan eklendi, onlar olmayan eski kayıtlar bu sayede açılır.

#### 13. Güvenlik kuralı

`firestore.rules`, `canEdit`

```js
function canEdit() {
  return isMember(groupId)
    && (resource.data.createdBy == request.auth.uid
        || groupData(groupId).ownerId == request.auth.uid);
}
```

- Harcamayı sadece ekleyen kişi veya grup sahibi değiştirebilir. Kontrol Firebase tarafında yapılır, uygulama değiştirilse bile aşılamaz.

### State ve arayüz

#### 14. Provider'ların kurulması

`lib/main.dart`

```dart
ChangeNotifierProvider(
  create: (_) => AuthProvider(authService, firestoreService),
),
// Oturum değişince grupları yeni kullanıcı için dinler. E-postası
// doğrulanmamış kullanıcıya kurallar izin vermediği için beklenir.
ChangeNotifierProxyProvider<AuthProvider, GroupProvider>(
  create: (_) => GroupProvider(firestoreService, reminderService),
  update: (_, auth, groups) =>
      groups!..setUser(auth.isEmailVerified ? auth.uid : ''),
),
```

- `ProxyProvider` iki provider'ı bağlar: oturum değişince gruplar yeni kullanıcı için dinlenir, çıkışta temizlenir.

#### 15. Provider ekrana nasıl haber veriyor?

`lib/providers/auth_provider.dart`, `_run`

```dart
Future<bool> _run(Future<void> Function() action) async {
  _isLoading = true;
  _error = null;
  notifyListeners();
  try {
    await action();
    return true;
  } on AppException catch (e) {
    _error = e.message;
    return false;
  } finally {
    _isLoading = false;
    notifyListeners();
  }
}
```

- `notifyListeners`, `watch` kullanan ekranları yeniden çizer: önce yükleniyor simgesi, sonra sonuç görünür.
- `finally` hata olsa da çalışır, düğme sonsuza kadar kilitli kalmaz.

#### 16. Telefon ve tablet uyumu

`lib/widgets/responsive.dart`, `ResponsiveList`

```dart
final columns = constraints.maxWidth >= wideBreakpoint ? 2 : 1;
final rows = (itemCount / columns).ceil();
```

- `LayoutBuilder` eldeki genişliği verir. 700 pikselden genişse liste iki sütun olur.

#### 17. Pasta grafiğin çizimi

`lib/widgets/spending_chart.dart`, `_RingPainter`

```dart
for (final slice in visible) {
  final sweep = slice.amount / total * 2 * pi * progress;
  canvas.drawArc(
    ring,
    start + gap / 2,
    max(sweep - gap, 0.01),
    false,
    Paint()
      ..color = slice.color
      ..style = PaintingStyle.stroke
      ..strokeWidth = _stroke,
  );
  start += sweep;
}
```

- Hazır grafik paketi yok, `CustomPainter` ile çiziliyor. Dilimin açısı = kişinin ödediği / toplam × 360 derece.
- `progress` 0'dan 1'e gider, halka bu sayede açılarak çizilir.

#### 18. Yeni harcamanın animasyonu

`lib/screens/expenses/expenses_tab.dart`, `_watch`

```dart
final ids = {for (final expense in expenses) expense.id};
_newIds.addAll(ids.difference(_knownIds ?? ids));
_knownIds = ids;
```

- Gelen id'ler öncekilerle karşılaştırılır, sadece yeni olanlar `PopIn` ile büyüyerek gelir. İlk açılışta hiçbiri yeni sayılmaz.

### Bir harcama eklenince sırasıyla ne olur?

1. `ExpenseFormScreen._save` formu doğrular.
2. `ApiService.convertToTry` tutarı sunucuya sorar, sunucu kuru Frankfurter'dan alır.
3. `FirestoreService.saveExpense` harcamayı yazar, `firestore.rules` alanları ve yetkiyi kontrol eder.
4. Form `pop(context, true)` ile kapanır.
5. `watchExpenses` yeni listeyi gönderir: kart animasyonla gelir, toplam ve borç hatırlatması güncellenir. Arkadaşların ekranında da aynısı olur.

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

**Avatarlar nerede saklanıyor?**
Avatar resim dosyası değildir, `widgets/avatar.dart` içinde `CustomPainter` ile çizilir. Veritabanında sadece seçilen karakterin ismi durur. Hiç seçmeyene kullanıcı id'sinden bir avatar hesaplanır, bu yüzden herkes onu aynı görür.

**Avatar neden hem `users` hem `groups` içinde?**
`users` belgesinde e-posta olduğu için onu sadece sahibi okuyabilir. Arkadaşlar avatarı grubun `memberAvatars` alanından görür. `_updateUser` ikisini tek `batch` ile yazar: ya hepsi yazılır ya hiçbiri.

**Biri başkasının avatarını değiştirebilir mi, listede olmayan bir değer yazabilir mi?**
Hayır. `firestore.rules` içinde `affectedKeys().hasOnly([request.auth.uid])` sadece kendi alanına izin verir, `isAvatar()` da değerin 10 isimden biri olduğunu kontrol eder.

**Avatar seçilince ekran kendiliğinden nasıl değişiyor?**
`AuthProvider`, `watchAvatar` ile profil belgesini dinler ve `notifyListeners` çağırır. Grup ekranları da grubu canlı dinlediği için arkadaşların ekranı da yenilenir.

**Dükkân adı sonradan eklendi, eski harcamalar bozulmadı mı?**
Hayır. Eski kayıtlarda `shop` alanı yok. `Expense.fromMap` bunun yerine boş metin koyar, güvenlik kuralı da alanı isteğe bağlı sayar. Hesaplaşmaya etkisi yoktur.

**Gruba katılma neden sunucuda?**
Kurallar kimsenin `memberIds` alanını değiştirmesine izin vermez, yoksa herkes kendini istediği gruba ekleyebilirdi. Sunucu kodu kontrol edip üyeyi admin yetkisiyle ekler.

**Sunucu isteği atanın kim olduğunu nereden biliyor?**
`ApiService` her isteğe `Authorization: Bearer <token>` ekler, `verifyToken.js` bunu Firebase ile doğrular. Token yoksa 401, e-posta doğrulanmamışsa 403 döner.

**Hesaplaşma nasıl hesaplanıyor?**
Tutarlar tam sayı kuruşa çevrilir. Herkesin bakiyesi ödediği eksi payıdır. En büyük borçlu en büyük alacaklıya öder, hesabı kapanan listeden düşer. Aynı algoritma Dart'ta (`settlement_calculator.dart`) ve sunucuda (`settlement.js`) var, sunucu kapalıysa cihazdaki çalışır.

**İnternet yokken ne olur?**
`ApiService` ve `FirestoreService` hataları `AppException` türüne çevirir, ekran Türkçe mesajı gösterir. Firestore yazmaları 10 saniye sonra kullanıcıya haber verir.
