/// A school as returned by the public school-search API, plus the branding
/// fields (falling back to null) used to theme the app once selected.
class School {
  final String id;
  final String name;
  final String slug;
  final String? logoUrl;
  final String? primaryColor;
  final String? secondaryColor;
  final String? appBackgroundColor;

  /// True for the locally hardcoded, decorative-only demo entries — never
  /// backed by a real tenant. Selecting one shows an explanatory dialog
  /// instead of proceeding.
  final bool isDemo;

  const School({
    required this.id,
    required this.name,
    required this.slug,
    this.logoUrl,
    this.primaryColor,
    this.secondaryColor,
    this.appBackgroundColor,
    this.isDemo = false,
  });

  factory School.fromJson(Map<String, dynamic> json) {
    return School(
      id: json['id'] as String,
      name: json['name'] as String,
      slug: json['slug'] as String,
      logoUrl: json['logoUrl'] as String?,
      primaryColor: json['primaryColor'] as String?,
      secondaryColor: json['secondaryColor'] as String?,
      appBackgroundColor: json['appBackgroundColor'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'slug': slug,
      'logoUrl': logoUrl,
      'primaryColor': primaryColor,
      'secondaryColor': secondaryColor,
      'appBackgroundColor': appBackgroundColor,
    };
  }
}
