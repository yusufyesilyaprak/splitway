/// Sunucudaki ülke aramasından dönen sonuç.
class Country {
  const Country({
    required this.name,
    required this.code,
    required this.currency,
    required this.flagUrl,
  });

  final String name;
  final String code;
  final String currency;
  final String flagUrl;

  factory Country.fromMap(Map<String, dynamic> map) => Country(
    name: map['name'] as String,
    code: map['code'] as String,
    currency: map['currency'] as String,
    flagUrl: map['flagUrl'] as String,
  );
}
