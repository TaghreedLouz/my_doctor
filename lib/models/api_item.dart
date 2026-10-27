import '../api/api_settings.dart';

class ApiItem {
  final dynamic id;
  final String name;
  final String description;
  final String image;
  final String price;
  final String subtitle;
  final Map<String, dynamic> raw;

  const ApiItem({
    required this.id,
    required this.name,
    this.description = '',
    this.image = '',
    this.price = '',
    this.subtitle = '',
    this.raw = const {},
  });

  factory ApiItem.fromJson(Map<String, dynamic> json) {
    final service = _asMap(json['service']);
    final staff = _asMap(json['staff']);
    final category = _asMap(json['category']);

    String firstText(List<String> keys, {String fallback = ''}) {
      for (final source in [json, service, staff, category]) {
        for (final key in keys) {
          final value = source[key];
          if (value == null) continue;
          if (value is Map) {
            final nested = _findImageValue(value);
            if (nested.isNotEmpty) return nested;
          } else if (value is List) {
            for (final entry in value) {
              final nested = entry is Map ? _findImageValue(entry) : _clean(entry);
              if (nested.isNotEmpty) return nested;
            }
          } else {
            final text = _clean(value);
            if (text.isNotEmpty) return text;
          }
        }
      }
      return fallback;
    }

    // APIs sometimes return the image as a URL, a storage path, an object,
    // or an item in a media/images collection. Handle those shapes here so
    // the UI can keep using item.image without changing the API/backend.
    var rawImage = firstText([
      'image_url',
      'original_image_url',
      'cover_image_url',
      'thumbnail_url',
      'avatar_url',
      'profile_photo_url',
      'photo_url',
      'image_path',
      'cover_image',
      'image',
      'avatar',
      'photo',
      'thumbnail',
      'logo_url',
      'logo',
      'media',
      'images',
      'photos',
      'gallery',
    ]);
    rawImage = _normalizeImageUrl(rawImage);

    return ApiItem(
      id: json['id'] ?? json['category_id'] ?? json['uuid'] ?? json['slug'] ?? category['id'] ?? service['id'] ?? staff['id'],
      name: firstText(
        ['name', 'name_ar', 'title', 'title_ar', 'label', 'full_name', 'service_name'],
        fallback: '',
      ),
      description: firstText([
        'description',
        'description_ar',
        'bio',
        'summary',
        'excerpt',
        'notes',
      ]),
      image: rawImage,
      price: firstText([
        'formatted_price',
        'price_label',
        'price',
        'starting_price',
        'price_from',
        'total',
      ]),
      subtitle: firstText([
        'specialty',
        'category_name',
        'duration_label',
        'duration',
        'subtitle',
        'role',
        'status_label',
      ]),
      raw: Map<String, dynamic>.from(json),
    );
  }

  static Map<String, dynamic> _asMap(dynamic value) =>
      value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};

  static String _clean(dynamic value) {
    if (value == null) return '';
    final text = value.toString().trim();
    if (text.isEmpty || text.toLowerCase() == 'null') return '';
    return text;
  }

  static String _findImageValue(Map value, [int depth = 0]) {
    if (depth > 4) return '';

    const preferredKeys = [
      'url',
      'original_url',
      'original',
      'src',
      'path',
      'image_url',
      'thumbnail_url',
      'full_url',
      'download_url',
    ];

    for (final key in preferredKeys) {
      final candidate = value[key];
      if (candidate is String && _clean(candidate).isNotEmpty) {
        return _clean(candidate);
      }
    }

    for (final key in const ['data', 'attributes', 'image', 'media', 'file', 'original', 'thumbnail']) {
      final nested = value[key];
      if (nested is Map) {
        final found = _findImageValue(nested, depth + 1);
        if (found.isNotEmpty) return found;
      } else if (nested is List) {
        for (final entry in nested) {
          if (entry is Map) {
            final found = _findImageValue(entry, depth + 1);
            if (found.isNotEmpty) return found;
          } else {
            final found = _clean(entry);
            if (found.isNotEmpty) return found;
          }
        }
      }
    }

    // Some API resources use a named field not listed above.
    for (final entry in value.entries) {
      final key = entry.key.toString().toLowerCase();
      if ((key.contains('image') || key.contains('photo') || key.contains('avatar') || key.contains('thumbnail')) && entry.value != null) {
        final candidate = entry.value;
        if (candidate is String && _clean(candidate).isNotEmpty) return _clean(candidate);
        if (candidate is Map) {
          final found = _findImageValue(candidate, depth + 1);
          if (found.isNotEmpty) return found;
        }
      }
    }

    return '';
  }

  static String _normalizeImageUrl(String raw) {
    final value = raw.trim();
    if (value.isEmpty) return '';

    if (value.startsWith('data:image/')) return value;

    // Correct protocol-relative URLs and avoid Android cleartext HTTP failures.
    if (value.startsWith('//')) return 'https:$value';

    final parsed = Uri.tryParse(value);
    if (parsed != null && parsed.hasScheme && (parsed.scheme == 'http' || parsed.scheme == 'https')) {
      if (parsed.scheme == 'http') {
        return parsed.replace(scheme: 'https').toString();
      }
      return parsed.toString();
    }

    // Relative storage paths should resolve against the API host, not against
    // the /api/v1 endpoint path.
    final origin = Uri.parse(ApiSettings.baseUrl).origin;
    final path = value.startsWith('/') ? value : '/$value';
    final resolved = Uri.tryParse('$origin$path');
    if (resolved == null) return '';

    // Escape spaces and other characters that are not valid in URL paths.
    return resolved.toString().replaceAll(' ', '%20');
  }
}
