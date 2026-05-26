import '../utils/image_url_utils.dart';

class Subcategory {
  final String id;
  final String name;
  final String parentCategory;
  final String logoUrl;
  final int order;
  final bool enabled;

  const Subcategory({
    required this.id,
    required this.name,
    required this.parentCategory,
    required this.logoUrl,
    required this.order,
    required this.enabled,
  });

  factory Subcategory.fromFirestore(Map<String, dynamic> data, String id) {
    String readText(List<String> keys) {
      for (final key in keys) {
        final value = data[key];
        if (value == null) continue;
        final text = value.toString().trim();
        if (text.isNotEmpty) return text;
      }
      return '';
    }

    return Subcategory(
      id: id,
      name: readText(['name', 'title']),
      parentCategory: readText(['parentCategory', 'category']),
      logoUrl: normalizeImageUrl(readText(['logoUrl', 'imageUrl', 'image'])),
      order: (data['order'] is num) ? (data['order'] as num).toInt() : 0,
      enabled: data['enabled'] is bool ? data['enabled'] as bool : true,
    );
  }
}
