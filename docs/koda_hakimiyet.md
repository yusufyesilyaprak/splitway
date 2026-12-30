# Koda hakimiyet notları

Hocanın değerlendirme kriterlerinin koddaki yerleri ve sorabileceği sorular. Değerlendirmede yapay zeka kullanılamaz ve her üye kodun tamamından sorumludur, bu yüzden cevapları ezberlemek yerine dosyayı açıp takip edin.

## Kriter nerede karşılanıyor?

| Kriter | Bakılacak yer |
|---|---|
| Arayüz ve ekran uyumu | `core/app_theme.dart`, `widgets/responsive.dart` (700 pikselden genişte iki sütun) |
| Modüler yapı, OOP | `models/`, `core/exceptions.dart` (soyut sınıf ve kalıtım), `widgets/` |
| State ve ekranlar arası iletişim | `providers/`, `screens/expenses/expense_list.dart` (`setState`, callback, `push<bool>` sonucu) |
| Form doğrulama | `utils/validators.dart`, `screens/expenses/expense_form_screen.dart` |
| Kimlik doğrulama | `services/auth_service.dart`, `providers/auth_provider.dart`, `screens/auth/` |
| Kalıcı veri, CRUD | `services/firestore_service.dart` |
| Güvenlik, hata yönetimi | `firestore.rules`, `server/middleware/verifyToken.js`, `core/exceptions.dart` |
| Grafik, çizim, animasyon | `widgets/spending_chart.dart`, `widgets/landmarks.dart`, `widgets/avatar.dart`, `widgets/pop_in.dart` |
| REST API | `services/api_service.dart`, `server/routes/` |
| Bildirimler | `services/reminder_service.dart` |
| Testler | `test/`, `server/tests/` |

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

`lib/screens/expenses/expense_list.dart`, `_openForm`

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

`lib/screens/expenses/expense_list.dart`, `_watch`

```dart
final ids = {for (final expense in expenses) expense.id};
_newIds.addAll(ids.difference(_knownIds ?? ids));
_knownIds = ids;
```

- Gelen id'ler öncekilerle karşılaştırılır, sadece yeni olanlar `PopIn` ile büyüyerek gelir. İlk açılışta hiçbiri yeni sayılmaz.

### Form doğrulama ve ekranın ömrü

#### 19. Formu kontrol etme

`lib/screens/expenses/expense_form_screen.dart`

```dart
final _formKey = GlobalKey<FormState>();
```

```dart
validator: Validators.amount,
```

```dart
if (!_formKey.currentState!.validate()) return;
```

`lib/utils/validators.dart`, `amount`

```dart
static String? amount(String? value) {
  final amount = parseAmount(value ?? '');
  if (amount == null) return 'Geçerli bir tutar yazın';
  if (amount <= 0) return 'Tutar sıfırdan büyük olmalı';
  if (amount > maxAmount) return 'Tutar çok büyük';
  return null;
}
```

- `GlobalKey` formun durumuna ulaşmayı sağlar. `validate()` formdaki bütün `validator`'ları çalıştırır.
- `validator` hata varsa mesajı, yoksa `null` döner. Bir tane bile hata varsa `_save` durur ve mesaj alanın altında görünür.

#### 20. Ekran kapanınca temizlik

`lib/screens/expenses/expense_form_screen.dart`, `dispose`

```dart
@override
void dispose() {
  _debounce?.cancel();
  _title.dispose();
  _shop.dispose();
  _amount.dispose();
  super.dispose();
}
```

- Ekran kapanınca bir kez çalışır. Controller'lar bellekten silinir, bekleyen sayaç iptal edilir.
- Yazılmasaydı kapanan ekranın sayacı yine çalışır, bellek de boşuna dolu kalırdı.

#### 21. Canlı veriyi ekrana çizme

`lib/screens/expenses/expense_list.dart`, `build`

```dart
body: StreamBuilder<List<Expense>>(
  stream: _expenses,
  builder: (context, snapshot) {
    if (snapshot.hasError) {
      return ErrorView(
        message: '${snapshot.error}',
        onRetry: () => setState(() => _expenses = _watch()),
      );
    }
    if (!snapshot.hasData) {
      return const Center(child: CircularProgressIndicator());
    }
```

- Üç durum vardır: hata, yükleniyor, veri geldi. Yeni veri geldikçe `builder` yeniden çalışır.
- Hesaplaşma ekranı `FutureBuilder` kullanır, çünkü orada sonuç bir kez gelir, canlı akmaz.

### Sunucudaki işler

#### 22. Davet koduyla gruba katılma

`server/routes/groups.js`, `POST /join`

```js
const result = await db.runTransaction(async (tx) => {
  const found = await tx.get(db.collection('groups').where('inviteCode', '==', code).limit(1));
  if (found.empty) throw new HttpError(404, 'Bu kodla bir grup bulunamadı');

  const doc = found.docs[0];
  const group = doc.data();
  if (group.memberIds.includes(uid)) throw new HttpError(409, 'Zaten bu grubun üyesisiniz');
  if (group.memberIds.length >= MAX_MEMBERS) throw new HttpError(409, 'Grup dolu');
```

- `uid` istekten değil, doğrulanmış token'dan (`req.user`) alınır. Kimse başkasını gruba ekleyemez.
- **Transaction:** okuma ile yazma arasında grup değişirse işlem baştan denenir. Aynı anda katılan iki kişi 50 kişi sınırını aşamaz.
- `batch` ile farkı: `batch` sadece birlikte yazar, transaction önce okuyup karar verir.

#### 23. Grubu silme

`server/routes/groups.js`, `DELETE /:id`

```js
const { ref, data } = await getGroup(req.params.id);
if (data.ownerId !== req.user.uid) {
  throw new HttpError(403, 'Bu işlemi sadece grup sahibi yapabilir');
}
await db.recursiveDelete(ref);
res.status(204).end();
```

- Firestore bir belgeyi silince altındaki `expenses` koleksiyonunu silmez. `recursiveDelete` ikisini birlikte siler.
- 204: işlem başarılı, geri dönecek veri yok.

#### 24. Hesaplaşma algoritması

`lib/utils/settlement_calculator.dart` (aynısı `server/utils/settlement.js` içinde)

```dart
final share = total ~/ members.length;
final remainder = total % members.length;
```

```dart
final balance = paid[id]! - share - (i < remainder ? 1 : 0);
if (balance > 0) creditors.add(_Balance(id, balance));
if (balance < 0) debtors.add(_Balance(id, -balance));
```

```dart
while (c < creditors.length && d < debtors.length) {
  final creditor = creditors[c];
  final debtor = debtors[d];
  final amount = creditor.left < debtor.left ? creditor.left : debtor.left;
  transfers.add(
    Transfer(from: debtor.id, to: creditor.id, amount: amount / 100),
  );
  creditor.left -= amount;
  debtor.left -= amount;
  if (creditor.left == 0) c++;
  if (debtor.left == 0) d++;
}
```

- `~/` tam sayı bölmesi, `%` kalan. Bütün tutarlar kuruştur, bölünmeyen kuruşlar ilk kişilere birer birer dağıtılır.
- Bakiye = ödediği − payı. Artı alacaklı, eksi borçlu.
- Her turda en az bir kişinin hesabı kapanır. Bu yüzden N kişi için en fazla N − 1 ödeme çıkar.
- Greedy bir yöntemdir. Az ödeme çıkarır ama her durumda en azını garanti etmez.

Sunumdaki örnek: toplam 36.025,49 TL, 3 kişi. Ali 16.425,00 ödedi, payı 12.008,50, alacağı 4.416,50. Ayşe'nin alacağı 1.942,00. Can 5.649,99 ödedi, borcu 6.358,50. Sonuç: Can → Ali 4.416,50 ve Can → Ayşe 1.942,00.

### Borç hatırlatma bildirimleri

#### 25. Bildirim ne zaman gelir?

`lib/services/reminder_service.dart`, `timesFrom` ve `_avoidNight`

```dart
static List<DateTime> timesFrom(DateTime now) => {
  for (final hours in [1, 6, 24])
    _avoidNight(now.add(Duration(hours: hours))),
}.toList();
```

```dart
if (time.hour >= 22) {
  return DateTime(time.year, time.month, time.day + 1, 10);
}
if (time.hour < 10) return DateTime(time.year, time.month, time.day, 10);
return time;
```

- Borçtan 1, 6 ve 24 saat sonrasına kurulur. 22:00–10:00 arasına düşen 10:00'a kayar.
- `{ }` bir `Set`'tir: ikisi de 10:00'a kayarsa tek bildirim kalır.

#### 26. Bildirimi kurma

`lib/services/reminder_service.dart`, `_update`

```dart
final prefs = await SharedPreferences.getInstance();
final key = '$_keyPrefix${group.id}';
if (debt == (prefs.getDouble(key) ?? 0)) return;

await _cancel(group.id);
if (debt == 0) {
  await prefs.remove(key);
  return;
}
```

- Son bilinen borç telefonda `SharedPreferences` içinde durur. Borç değişmediyse dokunulmaz, yoksa uygulama her açıldığında süre baştan başlardı.
- Borç değişince eskiler iptal edilip yenileri `zonedSchedule` ile kurulur. Borç sıfırsa kurulmaz.
- **Dikkat:** harcama eklenince arkadaşlara anında bildirim gitmez. Bildirimi borçlunun kendi telefonu zamanlar, bu yüzden borçlunun uygulamayı en az bir kez açması gerekir.

### Testler

#### 27. Firebase olmadan ekran testi

`test/screens_test.dart`

```dart
testWidgets('sunucu kapalıyken hesaplaşma cihazda yapılır', (tester) async {
  await tester.pumpWidget(fakeApp());
  await openGroup(tester);
  await tester.tap(find.text('Hesaplaş'));
  await tester.pumpAndSettle();
  expect(find.byType(SpendingChart), findsOneWidget);
```

- `fakeApp()` (`test/fakes.dart`) uygulamayı sahte servislerle açar. Servisler `SplitwayApp`'e dışarıdan verildiği için bu mümkündür.
- `pumpWidget` ekranı çizer, `tap` dokunur, `pumpAndSettle` animasyonların bitmesini bekler, `expect` sonucu kontrol eder.
- Toplam 68 test: 29 Flutter, 21 sunucu, 18 emülatör (güvenlik kuralları ve sunucu birlikte).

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

**Bildirimler nasıl çalışıyor, neden sunucudan gönderilmiyor?**
Borçlunun telefonu `flutter_local_notifications` ile kendisi zamanlar. Ücretsiz sunucu 15 dakikada uyuduğu için zamanında gönderemezdi. Böylece internet yokken de gelir. Eksisi: borçlu uygulamayı açmadan telefonu yeni borcu bilemez.

**Uygulama iOS'ta ve web'de çalışıyor mu?**
Flutter tek koddan üçüne de derlenebilir. Biz Android'i hedefledik. Web sürümü derleniyor ve giriş ekranı açılıyor, bildirimler web'de çalışmaz. iOS için Mac ve Xcode gerektiğinden orada denemedik.

**Gizli anahtar nerede, GitHub'da görünür mü?**
`serviceAccountKey.json` yönetici yetkisi verir, `.gitignore` içindedir ve depoda yoktur. Render'da `FIREBASE_SERVICE_ACCOUNT` ortam değişkeni olarak durur.

**`firebase_options.dart` içindeki `apiKey` neden herkese açık?**
O bir parola değildir, sadece hangi Firebase projesine bağlanılacağını söyler. Veriyi güvenlik kuralları ve oturum korur.

## Ders temelleri, projeden örneklerle

**`StatelessWidget` ile `StatefulWidget` farkı ne?**
Stateless kendi içinde değişen veri tutmaz: `LoadingButton` sadece verilen `isLoading`'i çizer. Stateful'un `State` nesnesi vardır ve `setState` ile kendini yeniden çizer: `ExpenseFormScreen` seçilen kategoriyi ve tarihi tutar.

**Ne zaman `setState`, ne zaman Provider?**
Veri tek ekranı ilgilendiriyorsa `setState` (formda seçilen tarih). Birden çok ekran kullanıyorsa Provider (oturum, gruplar).

**`final` ile `const` farkı ne?**
`final` bir kez atanır, değeri çalışırken belli olabilir (`final amount = parseAmount(...)`). `const` derleme anında bellidir (`const Text('Hesaplaş')`). Flutter `const` widget'ı yeniden oluşturmaz.

**`late` ve `?` ne işe yarar?**
`late` değeri ilk kullanımda hesaplar: `_title` böylece `widget.expense`'i okuyabilir. `String?` değerin `null` olabileceğini söyler. `??` null ise yerine geçecek değeri verir.

**`Future` ile `Stream` farkı ne?**
`Future` bir kez sonuç verir: `convertToTry`. `Stream` değer geldikçe verir: `watchExpenses`. İlkini `await`, ikincisini `StreamBuilder` veya `listen` ile kullanırız.

**Kalıtım ve soyut sınıf nerede var?**
`core/exceptions.dart`: `AppException` soyuttur, `AuthException`, `DataException` ve `ApiException` ondan türer. Ekranlar sadece `AppException` yakalar.

**Kapsülleme nerede var?**
Alt çizgiyle başlayan isimler dosyaya özeldir. `AuthProvider` içindeki `_error` dışarıdan değiştirilemez, sadece `error` ile okunur.

**`factory` constructor neden kullanıldı?**
Nesneyi oluşturmadan önce veriyi işlemek için. `Expense.fromMap` Firestore verisini çevirir, `AuthException.fromCode` hata kodundan Türkçe mesaj seçer.

**Firestore'un SQL'den farkı ne?**
Tablo ve satır yerine koleksiyon ve belge vardır, `JOIN` yoktur. Bu yüzden üye adları grubun içinde de tutulur (`memberNames`): bir okumayla hepsi gelir, karşılığında isim değişince iki yere yazmak gerekir. Yol: `groups/{grupId}/expenses/{harcamaId}`. SQL'de bu, `group_id` sütunu olan bir `expenses` tablosu olurdu.

**Hangi HTTP metotlarını kullandınız?**
`GET` okur (kur, hesaplaşma), `POST` işlem başlatır (gruba katılma), `DELETE` siler (üye, grup).

**Hangi durum kodları dönüyor?**

| Kod | Anlamı | Projede ne zaman? |
|---|---|---|
| 200 | Başarılı | Kur ve hesaplaşma cevabı |
| 204 | Başarılı, veri yok | Grup silindi, üye çıkarıldı |
| 400 | İstek hatalı | Davet kodu 6 karakter değil |
| 401 | Kimlik yok veya geçersiz | Token gelmedi |
| 403 | Kimlik var, yetki yok | Sahip olmayan biri grubu siliyor |
| 404 | Bulunamadı | Bu kodla grup yok |
| 409 | Çakışma | Zaten üye, grup dolu |
| 500 | Sunucuda beklenmeyen hata | Ayrıntısı sadece sunucu logunda |
| 502 | Dış servis cevap vermedi | Frankfurter çöktü |

## Hoca "şunu değiştir" derse

Önce telefonu veya emülatörü bağlayıp `flutter run` ile açın. Değişiklikten sonra terminalde `r` (hot reload), görünmezse `R` (hot restart) basın. Kurulu APK'da kod değiştirilemez.

| İstek | Nerede? |
|---|---|
| Turuncu rengi değiştir | `core/app_theme.dart`, `accent` |
| Ana maviyi değiştir | `core/app_theme.dart`, `primary` (üst çubuğun geçişi `sky` içinde) |
| Düğme yazısını değiştir | Yazıyı projede aratın, örneğin `'Hesaplaş'` |
| Şifre en az 10 karakter olsun | `utils/validators.dart`, `password` (sayı ve mesaj birlikte) |
| Para birimi ekle | `core/constants.dart`, `supportedCurrencies` (Frankfurter desteklemeli) |
| Bildirim saatlerini değiştir | `services/reminder_service.dart`, `timesFrom` içindeki `[1, 6, 24]` (sayısı 3 kalmalı) |
| Yeni kategori ekle | Aşağıdaki iki adım |

**Yeni kategori:**

1. `lib/models/expense_category.dart` listesine `other`'dan önce bir satır ekleyin. Formdaki seçenek kendiliğinden çıkar, çünkü form `ExpenseCategory.values` üzerinde döner:

   ```dart
   health('Sağlık', Icons.local_hospital, Color(0xFFB3261E)),
   ```

2. `firestore.rules` içindeki `data.category in [...]` listesine `'health'` ekleyip `firebase deploy --only firestore:rules` çalıştırın. Bu adım atlanırsa seçenek görünür ama kaydederken "Bu işlem için yetkiniz yok" hatası gelir.

Bunları sunumdan önce birer kez deneyip geri alın (`git checkout -- lib firestore.rules`, kaydedilmemiş başka değişiklik yokken). Kural yüklediyseniz eski hâlini de yeniden yükleyin.
