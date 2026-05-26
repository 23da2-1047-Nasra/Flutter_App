import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:video_player/video_player.dart';

import '../../theme/app_theme.dart';
import '../../utils/firebase_media_resolver.dart';

/// Horizontal “Popular Categories” with black circles and white icons (reference UI).
class CategoriesSection extends StatelessWidget {
  final Animation<double> fadeAnimation;
  final List<Map<String, dynamic>> categories;
  final String selectedCategory;
  final Function(String) onCategorySelected;

  const CategoriesSection({
    super.key,
    required this.fadeAnimation,
    required this.categories,
    required this.selectedCategory,
    required this.onCategorySelected,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final titleColor = isDark ? Colors.white : const Color(0xFF111827);
    final labelColor =
        isDark ? AppColors.darkSecondaryText : const Color(0xFF6B7280);

    return AnimatedBuilder(
      animation: fadeAnimation,
      builder: (context, child) {
        return Opacity(
          opacity: fadeAnimation.value,
          child: child,
        );
      },
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 20, 0, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Popular Categories',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: titleColor,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 96,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: categories.length,
                itemBuilder: (context, index) {
                  final category = categories[index];
                  final isSelected = category['name'] == selectedCategory;
                  final circleBg =
                      isDark ? Colors.white : const Color(0xFF111827);
                  final iconColor =
                      isDark ? const Color(0xFF111827) : Colors.white;
                  final imageUrl = (category['imageUrl'] ?? '').toString();
                  final mediaUrl = (category['mediaUrl'] ?? '').toString();
                  final mediaType = (category['mediaType'] ?? 'image')
                      .toString()
                      .toLowerCase();
                  final icon =
                      (category['icon'] is IconData) ? category['icon'] as IconData : Icons.category_outlined;

                  return GestureDetector(
                    onTap: () => onCategorySelected(category['name']),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 76,
                      margin: const EdgeInsets.only(right: 12),
                      child: Column(
                        children: [
                          Container(
                            width: 62,
                            height: 62,
                            decoration: BoxDecoration(
                              color: circleBg,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: isSelected
                                    ? AppColors.accentBlue
                                    : Colors.transparent,
                                width: 2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(
                                    alpha: isDark ? 0.22 : 0.08,
                                  ),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: (mediaUrl.trim().isNotEmpty || imageUrl.trim().isNotEmpty)
                                ? ClipOval(
                                    child: Container(
                                      color: Colors.white,
                                      padding: const EdgeInsets.all(8),
                                      alignment: Alignment.center,
                                      child: _CategoryMedia(
                                        mediaType: mediaType,
                                        mediaUrl: mediaUrl,
                                        imageUrl: imageUrl,
                                        fallbackIcon: icon,
                                        fallbackIconColor: iconColor,
                                      ),
                                    ),
                                  )
                                : Icon(
                                    icon,
                                    color: iconColor,
                                    size: 32,
                                  ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            category['name'] as String,
                            style: TextStyle(
                              color: labelColor,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryMedia extends StatelessWidget {
  final String mediaType;
  final String mediaUrl;
  final String imageUrl;
  final IconData fallbackIcon;
  final Color fallbackIconColor;

  const _CategoryMedia({
    required this.mediaType,
    required this.mediaUrl,
    required this.imageUrl,
    required this.fallbackIcon,
    required this.fallbackIconColor,
  });

  String get _primaryByType {
    final type = mediaType.trim().toLowerCase();
    if (type == 'video' || type == 'mp4') {
      if (mediaUrl.trim().isNotEmpty) return mediaUrl;
      return imageUrl;
    }
    if (type == 'image') {
      if (imageUrl.trim().isNotEmpty) return imageUrl;
      return mediaUrl;
    }
    // Auto mode when type is missing/unknown.
    return mediaUrl.trim().isNotEmpty ? mediaUrl : imageUrl;
  }

  bool get _isVideoType {
    final typeVideo = mediaType == 'mp4' || mediaType == 'video';
    final url = _primaryByType.toLowerCase();
    final urlVideo = url.contains('.mp4') || url.contains('.webm') || url.contains('.mov');
    return typeVideo || urlVideo;
  }

  @override
  Widget build(BuildContext context) {
    final raw = _primaryByType;
    if (raw.trim().isEmpty) {
      return Icon(fallbackIcon, color: fallbackIconColor, size: 30);
    }

    return FutureBuilder<String>(
      future: FirebaseMediaResolver.resolve(raw),
      builder: (context, snapshot) {
        final resolvedUrl = snapshot.data ?? '';
        if (resolvedUrl.isEmpty) {
          return Icon(fallbackIcon, color: fallbackIconColor, size: 30);
        }
        if (_isVideoType) {
          return _CategoryVideo(
            videoUrl: resolvedUrl,
            fallbackIcon: fallbackIcon,
            fallbackIconColor: fallbackIconColor,
          );
        }
        return CachedNetworkImage(
          imageUrl: resolvedUrl,
          fit: BoxFit.contain,
          placeholder: (context, url) =>
              Icon(fallbackIcon, color: fallbackIconColor, size: 28),
          errorWidget: (context, url, error) =>
              Icon(fallbackIcon, color: fallbackIconColor, size: 28),
        );
      },
    );
  }
}

class _CategoryVideo extends StatefulWidget {
  final String videoUrl;
  final IconData fallbackIcon;
  final Color fallbackIconColor;

  const _CategoryVideo({
    required this.videoUrl,
    required this.fallbackIcon,
    required this.fallbackIconColor,
  });

  @override
  State<_CategoryVideo> createState() => _CategoryVideoState();
}

class _CategoryVideoState extends State<_CategoryVideo> {
  VideoPlayerController? _controller;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    try {
      final c = VideoPlayerController.networkUrl(Uri.parse(widget.videoUrl));
      _controller = c;
      await c.initialize();
      await c.setLooping(true);
      await c.setVolume(0);
      await c.play();
      if (mounted) setState(() {});
    } catch (_) {
      if (mounted) {
        setState(() {
          _failed = true;
        });
      }
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_failed || _controller == null || !_controller!.value.isInitialized) {
      return Icon(
        widget.fallbackIcon,
        color: widget.fallbackIconColor,
        size: 28,
      );
    }

    return FittedBox(
      fit: BoxFit.contain,
      child: SizedBox(
        width: _controller!.value.size.width,
        height: _controller!.value.size.height,
        child: VideoPlayer(_controller!),
      ),
    );
  }
}
