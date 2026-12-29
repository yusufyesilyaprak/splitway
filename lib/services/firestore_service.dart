import 'dart:async';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/exceptions.dart';
import '../models/expense.dart';
import '../models/group.dart';
import '../models/place.dart';

/// Firestore'a doğrudan giden bütün okuma ve yazmalar.
/// Yetki kontrolü `firestore.rules` dosyasındadır.
class FirestoreService {
  FirestoreService({FirebaseFirestore? db})
    : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _groups =>
      _db.collection('groups');
  CollectionReference<Map<String, dynamic>> _places(String groupId) =>
      _groups.doc(groupId).collection('places');
  CollectionReference<Map<String, dynamic>> _expenses(String groupId) =>
      _groups.doc(groupId).collection('expenses');

  // ---------- Kullanıcı ----------

  /// `users/{uid}` belgesi yoksa oluşturur.
  Future<void> ensureUser(String uid, String name, String email) =>
      _guard(() async {
        final ref = _db.collection('users').doc(uid);
        if ((await ref.get()).exists) return;
        await ref.set({
          'name': name,
          'email': email,
          'createdAt': FieldValue.serverTimestamp(),
        });
      });

  /// Seçilen avatarın ismini canlı dinler, seçim yapılmadıysa null gelir.
  Stream<String?> watchAvatar(String uid) => _db
      .collection('users')
      .doc(uid)
      .snapshots()
      .map((doc) => doc.data()?['avatar'] as String?);

  Future<void> updateUserName(String uid, String name) =>
      _updateUser(uid, 'name', 'memberNames', name);

  Future<void> updateUserAvatar(String uid, String avatar) =>
      _updateUser(uid, 'avatar', 'memberAvatars', avatar);

  /// Değeri hem profilde hem de üye olunan bütün gruplarda günceller.
  Future<void> _updateUser(
    String uid,
    String field,
    String groupField,
    String value,
  ) => _guard(() async {
    final groups = await _groups.where('memberIds', arrayContains: uid).get();
    final batch = _db.batch()
      ..update(_db.collection('users').doc(uid), {field: value});
    for (final doc in groups.docs) {
      batch.update(doc.reference, {'$groupField.$uid': value});
    }
    await batch.commit();
  });

  // ---------- Gruplar ----------

  Stream<List<Group>> watchMyGroups(String uid) => _watch(
    _groups.where('memberIds', arrayContains: uid),
    Group.fromMap,
    // Yeni grup üstte. createdAt henüz gelmediyse grup az önce oluşturulmuştur.
    (a, b) => (b.createdAt ?? DateTime.now()).compareTo(
      a.createdAt ?? DateTime.now(),
    ),
  );

  Future<void> createGroup(
    String name,
    String uid,
    String userName, {
    String? avatar,
  }) {
    final group = Group(
      id: '',
      name: name,
      ownerId: uid,
      inviteCode: generateInviteCode(),
      memberIds: [uid],
      memberNames: {uid: userName},
      memberAvatars: {uid: ?avatar},
    );
    return _guard(() => _groups.add(_withCreatedAt(group.toMap())));
  }

  Future<void> renameGroup(String groupId, String name) =>
      _guard(() => _groups.doc(groupId).update({'name': name}));

  /// 0/O ve 1/I gibi karışan karakterler kullanılmaz.
  static String generateInviteCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final random = Random.secure();
    return List.generate(6, (_) => chars[random.nextInt(chars.length)]).join();
  }

  // ---------- Yerler ----------

  Stream<List<Place>> watchPlaces(String groupId) => _watch(
    _places(groupId),
    Place.fromMap,
    // Gidilecekler önce, kendi içinde önceliği yüksek olan üstte.
    (a, b) {
      if (a.visited != b.visited) return a.visited ? 1 : -1;
      if (a.priority != b.priority) return b.priority.compareTo(a.priority);
      return a.name.compareTo(b.name);
    },
  );

  /// Yeni yeri ekler, id'si olanı günceller.
  Future<void> savePlace(String groupId, Place place) =>
      _save(_places(groupId), place.id, place.toMap());

  Future<void> deletePlace(String groupId, String placeId) =>
      _guard(() => _places(groupId).doc(placeId).delete());

  // ---------- Harcamalar ----------

  Stream<List<Expense>> watchExpenses(String groupId) => _watch(
    _expenses(groupId),
    Expense.fromMap,
    (a, b) => b.date.compareTo(a.date),
  );

  Future<List<Expense>> getExpenses(String groupId) => _guard(() async {
    final snapshot = await _expenses(groupId).get();
    return [
      for (final doc in snapshot.docs) Expense.fromMap(doc.id, doc.data()),
    ];
  });

  Future<void> saveExpense(String groupId, Expense expense) =>
      _save(_expenses(groupId), expense.id, expense.toMap());

  Future<void> deleteExpense(String groupId, String expenseId) =>
      _guard(() => _expenses(groupId).doc(expenseId).delete());

  // ---------- Ortak yardımcılar ----------

  Map<String, dynamic> _withCreatedAt(Map<String, dynamic> map) => {
    ...map,
    'createdAt': FieldValue.serverTimestamp(),
  };

  Future<void> _save(
    CollectionReference<Map<String, dynamic>> collection,
    String id,
    Map<String, dynamic> map,
  ) => _guard(
    () => id.isEmpty
        ? collection.add(_withCreatedAt(map))
        : collection.doc(id).update(map),
  );

  /// Sorguyu canlı dinler, belgeleri modele çevirip sıralar.
  Stream<List<T>> _watch<T>(
    Query<Map<String, dynamic>> query,
    T Function(String id, Map<String, dynamic> map) fromMap,
    int Function(T a, T b) compare,
  ) => query
      .snapshots()
      .map(
        (snapshot) =>
            [for (final doc in snapshot.docs) fromMap(doc.id, doc.data())]
              ..sort(compare),
      )
      .handleError(
        (Object e) =>
            throw DataException.fromCode((e as FirebaseException).code),
        test: (e) => e is FirebaseException,
      );

  /// Firestore internet yokken yazmayı sıraya alır ve sonsuza kadar bekler.
  /// Ekran kilitlenmesin diye 10 saniye sonra kullanıcıya haber veririz.
  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action().timeout(const Duration(seconds: 10));
    } on FirebaseException catch (e) {
      throw DataException.fromCode(e.code);
    } on TimeoutException {
      throw const DataException(
        'Bağlantı kurulamadı. Değişiklik internet gelince kaydedilecek',
      );
    }
  }
}
