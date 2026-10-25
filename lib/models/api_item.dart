class ApiItem {
  final dynamic id;
  final String name;
  final String description;
  final String image;
  final String price;
  final String subtitle;
  final Map<String, dynamic> raw;

  const ApiItem({required this.id, required this.name, this.description = '', this.image = '', this.price = '', this.subtitle = '', this.raw = const {}});

  factory ApiItem.fromJson(Map<String, dynamic> json) {
    final service = json['service'] is Map ? Map<String, dynamic>.from(json['service']) : <String, dynamic>{};
    final staff = json['staff'] is Map ? Map<String, dynamic>.from(json['staff']) : <String, dynamic>{};
    final category = json['category'] is Map ? Map<String, dynamic>.from(json['category']) : <String, dynamic>{};
    String firstText(List<String> keys, {String fallback = ''}) {
      for (final source in [json, service, staff, category]) {
        for (final key in keys) {
          final value = source[key];
          if (value is Map) {
            final nested = value['url'] ?? value['original_url'] ?? value['src'] ?? value['path'];
            if (nested != null && '$nested'.trim().isNotEmpty) return '$nested';
          } else if (value != null && value.toString().trim().isNotEmpty) {
            return value.toString();
          }
        }
      }
      return fallback;
    }
    final rawImage = firstText(['image_url', 'cover_image_url', 'avatar_url', 'photo_url', 'image', 'cover_image', 'avatar', 'photo', 'thumbnail', 'logo_url']);
    final imageUrl = rawImage.isEmpty || rawImage.startsWith('http://') || rawImage.startsWith('https://')
        ? rawImage
        : rawImage.startsWith('//') ? 'https:$rawImage'
        : 'https://dori.toldpath.com/${rawImage.startsWith('/') ? rawImage.substring(1) : rawImage}';
    return ApiItem(
      id: json['id'] ?? json['uuid'] ?? json['slug'] ?? service['id'] ?? staff['id'],
      name: firstText(['name', 'name_ar', 'title', 'title_ar', 'label', 'full_name', 'service_name'], fallback: ''),
      description: firstText(['description', 'description_ar', 'bio', 'summary', 'excerpt', 'notes']),
      image: imageUrl,
      price: firstText(['formatted_price', 'price_label', 'price', 'starting_price', 'price_from', 'total']),
      subtitle: firstText(['specialty', 'category_name', 'duration_label', 'duration', 'subtitle', 'role', 'status_label']),
      raw: Map<String, dynamic>.from(json),
    );
  }
}
