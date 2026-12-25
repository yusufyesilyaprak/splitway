/// Gidilecek yer (`groups/{groupId}/places/{id}`).
class Place {
  const Place({
    this.id = '',
    required this.name,
    required this.country,
    this.countryCode = '',
    this.currency = '',
    this.flagUrl = '',
    this.note = '',
    this.priority = 2,
    this.visited = false,
    required this.createdBy,
  });

  /// Henüz kaydedilmemiş yerlerde boştur.
  final String id;
  final String name;
  final String country;
  final String countryCode;
  final String currency;
  final String flagUrl;
  final String note;

  /// 1 düşük, 2 orta, 3 yüksek.
  final int priority;
  final bool visited;
  final String createdBy;

  factory Place.fromMap(String id, Map<String, dynamic> map) => Place(
    id: id,
    name: map['name'] as String? ?? '',
    country: map['country'] as String? ?? '',
    countryCode: map['countryCode'] as String? ?? '',
    currency: map['currency'] as String? ?? '',
    flagUrl: map['flagUrl'] as String? ?? '',
    note: map['note'] as String? ?? '',
    priority: (map['priority'] as num?)?.toInt() ?? 2,
    visited: map['visited'] as bool? ?? false,
    createdBy: map['createdBy'] as String? ?? '',
  );

  Map<String, dynamic> toMap() => {
    'name': name,
    'country': country,
    'countryCode': countryCode,
    'currency': currency,
    'flagUrl': flagUrl,
    'note': note,
    'priority': priority,
    'visited': visited,
    'createdBy': createdBy,
  };

  Place copyWith({
    String? name,
    String? country,
    String? countryCode,
    String? currency,
    String? flagUrl,
    String? note,
    int? priority,
    bool? visited,
  }) => Place(
    id: id,
    name: name ?? this.name,
    country: country ?? this.country,
    countryCode: countryCode ?? this.countryCode,
    currency: currency ?? this.currency,
    flagUrl: flagUrl ?? this.flagUrl,
    note: note ?? this.note,
    priority: priority ?? this.priority,
    visited: visited ?? this.visited,
    createdBy: createdBy,
  );
}
