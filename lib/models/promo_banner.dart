import '../utils/image_url_utils.dart';

class PromoBanner {
  final String id;
  final String title;
  final String subtitle;
  final String imageUrl;
  final String mediaUrl;
  final String mediaType;
  final int order;
  final bool enabled;

  const PromoBanner({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.imageUrl,
    required this.mediaUrl,
    required this.mediaType,
    required this.order,
    required this.enabled,
  });

  factory PromoBanner.fromFirestore(Map<String, dynamic> data, String id) {
    String pickString(List<String> keys) {
      for (final key in keys) {
        final value = data[key];
        if (value != null) {
          final text = value.toString().trim();
          if (text.isNotEmpty) return text;
        }
      }
      return '';
    }

    final mediaTypeValue = pickString(['mediaType', 'type']).toLowerCase().trim();
    final mediaUrlValue = normalizeImageUrl(pickString([
      'mediaUrl',
      'media',
      'videoUrl',
      'assetUrl',
    ]));
    final imageUrlValue = normalizeImageUrl(pickString([
      'imageUrl',
      'image',
      'image_url',
      'bannerImage',
      'banner_image',
    ]));
    final candidateUrl = mediaUrlValue.isNotEmpty ? mediaUrlValue : imageUrlValue;
    final inferredType = candidateUrl.toLowerCase().contains('.mp4')
        ? 'video'
        : 'image';

    return PromoBanner(
      id: id,
      title: pickString(['title', 'name', 'heading']),
      subtitle: pickString(['subtitle', 'subTitle', 'description']),
      imageUrl: imageUrlValue,
      mediaUrl: mediaUrlValue,
      mediaType: mediaTypeValue.isEmpty ? inferredType : mediaTypeValue,
      order: (data['order'] is num) ? (data['order'] as num).toInt() : 0,
      enabled: data['enabled'] is bool ? data['enabled'] as bool : true,
    );
  }
}

