import 'package:cloud_firestore/cloud_firestore.dart';

/// Birlikte gezen arkadaş grubu (`groups/{id}`).
class Group {
  const Group({
    required this.id,
    required this.name,
    required this.ownerId,
    required this.inviteCode,
    required this.memberIds,
    required this.memberNames,
    this.memberAvatars = const {},
    this.createdAt,
  });

  final String id;
  final String name;
  final String ownerId;
  final String inviteCode;
  final List<String> memberIds;
  final Map<String, String> memberNames;

  /// Sadece avatar seçmiş üyeler bulunur, değer [Avatar] ismidir.
  final Map<String, String> memberAvatars;

  /// Sunucu saati henüz yazılmadıysa null olur.
  final DateTime? createdAt;

  bool isOwner(String uid) => uid == ownerId;

  String nameOf(String uid) => memberNames[uid] ?? 'Eski üye';

  factory Group.fromMap(String id, Map<String, dynamic> map) => Group(
    id: id,
    name: map['name'] as String? ?? '',
    ownerId: map['ownerId'] as String? ?? '',
    inviteCode: map['inviteCode'] as String? ?? '',
    memberIds: List<String>.from(map['memberIds'] as List? ?? const []),
    memberNames: Map<String, String>.from(
      map['memberNames'] as Map? ?? const {},
    ),
    memberAvatars: Map<String, String>.from(
      map['memberAvatars'] as Map? ?? const {},
    ),
    createdAt: (map['createdAt'] as Timestamp?)?.toDate(),
  );

  /// `createdAt` burada yok: onu Firestore sunucu saatiyle kendisi yazar.
  Map<String, dynamic> toMap() => {
    'name': name,
    'ownerId': ownerId,
    'inviteCode': inviteCode,
    'memberIds': memberIds,
    'memberNames': memberNames,
    if (memberAvatars.isNotEmpty) 'memberAvatars': memberAvatars,
  };

  Group copyWith({String? name}) => Group(
    id: id,
    name: name ?? this.name,
    ownerId: ownerId,
    inviteCode: inviteCode,
    memberIds: memberIds,
    memberNames: memberNames,
    memberAvatars: memberAvatars,
    createdAt: createdAt,
  );
}
