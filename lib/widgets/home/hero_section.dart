import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../../models/promo_banner.dart';
import '../../services/promo_banner_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/firebase_media_resolver.dart';

/// Shown when Firestore has no banners or denies read — keeps the home layout usable.
const List<PromoBanner> _kFallbackPromoBanners = <PromoBanner>[
  PromoBanner(
    id: '_local_fb1',
    title: 'Man Fashion',
    subtitle: 'Release Now.',
    imageUrl:
        'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=1200&q=80&auto=format&fit=crop',
    mediaUrl:
        'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=1200&q=80&auto=format&fit=crop',
    mediaType: 'image',
    order: 1,
    enabled: true,
  ),
  PromoBanner(
    id: '_local_fb2',
    title: 'Just For You',
    subtitle: '30% OFF',
    imageUrl:
        'https://images.unsplash.com/photo-1445205170230-053b83016050?w=1200&q=80&auto=format&fit=crop',
    mediaUrl:
        'https://images.unsplash.com/photo-1445205170230-053b83016050?w=1200&q=80&auto=format&fit=crop',
    mediaType: 'image',
    order: 2,
    enabled: true,
  ),
  PromoBanner(
    id: '_local_fb3',
    title: 'High Fashion',
    subtitle: '20% OFF',
    imageUrl:
        'https://images.unsplash.com/photo-1529139574466-a303027c1d8b?w=1200&q=80&auto=format&fit=crop',
    mediaUrl:
        'https://images.unsplash.com/photo-1529139574466-a303027c1d8b?w=1200&q=80&auto=format&fit=crop',
    mediaType: 'image',
    order: 3,
    enabled: true,
  ),
];

/// Promo carousel with page dots — matches reference “Man Fashion / sale” banners.
class HeroSection extends StatefulWidget {
  final Animation<double> heroAnimation;

  const HeroSection({
    super.key,
    required this.heroAnimation,
  });

  @override
  State<HeroSection> createState() => _HeroSectionState();
}

class _HeroSectionState extends State<HeroSection> {
  final PageController _pageController = PageController();
  final PromoBannerService _promoBannerService = PromoBannerService();
  int _page = 0;
  Timer? _autoSlideTimer;
  int _lastBannerCount = 0;

  void _startAutoSlide(int bannerCount) {
    _autoSlideTimer?.cancel();
    if (bannerCount <= 1) return;

    _autoSlideTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted) return;
      final nextPage = (_page + 1) % bannerCount;
      _pageController.animateToPage(
        nextPage,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  void dispose() {
    _autoSlideTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.heroAnimation,
      builder: (context, child) {
        return Opacity(
          opacity: widget.heroAnimation.value,
          child: child,
        );
      },
      child: StreamBuilder<List<PromoBanner>>(
        stream: _promoBannerService.watchPromoBanners(),
        builder: (context, snapshot) {
          final waiting =
              snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData;
          if (waiting) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: SizedBox(
                  height: 188,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.12),
                    ),
                    child: const Center(
                      child: SizedBox(
                        width: 28,
                        height: 28,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                  ),
                ),
              ),
            );
          }

          final remote = snapshot.data ?? const <PromoBanner>[];
          final banners = (snapshot.hasError || remote.isEmpty)
              ? _kFallbackPromoBanners
              : remote;

          if (_lastBannerCount != banners.length) {
            _lastBannerCount = banners.length;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted) return;
              setState(() => _page = 0);
              _startAutoSlide(banners.length);
            });
          }

          return Column(
            children: [
              SizedBox(
                height: 188,
                child: PageView.builder(
                  controller: _pageController,
                  onPageChanged: (i) => setState(() => _page = i),
                  itemCount: banners.length,
                  itemBuilder: (context, index) {
                    return Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                      child: _BannerCard(banner: banners[index]),
                    );
                  },
                ),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  banners.length,
                  (i) => _PageDot(active: i == _page),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _BannerCard extends StatelessWidget {
  final PromoBanner banner;

  const _BannerCard({required this.banner});

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(24);
    final mediaType = banner.mediaType.toLowerCase();
    final mediaUrl = () {
      if (mediaType == 'video' || mediaType == 'mp4') {
        if (banner.mediaUrl.trim().isNotEmpty) return banner.mediaUrl;
        return banner.imageUrl;
      }
      if (mediaType == 'image') {
        if (banner.imageUrl.trim().isNotEmpty) return banner.imageUrl;
        return banner.mediaUrl;
      }
      return banner.mediaUrl.trim().isNotEmpty
          ? banner.mediaUrl
          : banner.imageUrl;
    }();
    final isVideo =
        mediaType == 'video' ||
        mediaType == 'mp4' ||
        mediaUrl.toLowerCase().contains('.mp4') ||
        mediaUrl.toLowerCase().contains('.webm') ||
        mediaUrl.toLowerCase().contains('.mov');

    if (mediaUrl.trim().isNotEmpty) {
      return ClipRRect(
        borderRadius: radius,
        child: Stack(
          fit: StackFit.expand,
          children: [
            FutureBuilder<String>(
              future: FirebaseMediaResolver.resolve(mediaUrl),
              builder: (context, snapshot) {
                final resolvedUrl = snapshot.data ?? '';
                if (resolvedUrl.isEmpty) {
                  return Container(
                    color: const Color(0xFFE8E8E8),
                    child: const Icon(Icons.image_not_supported_outlined),
                  );
                }
                if (isVideo) {
                  return _BannerVideo(url: resolvedUrl);
                }
                return CachedNetworkImage(
                  imageUrl: resolvedUrl,
                  fit: BoxFit.cover,
                  placeholder: (context, _) => Container(
                    color: const Color(0xFFE8E8E8),
                    child: const Center(
                      child: SizedBox(
                        width: 32,
                        height: 32,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                  ),
                  errorWidget: (context, url, err) => Container(
                    color: const Color(0xFFE8E8E8),
                    child: const Icon(Icons.image_not_supported_outlined),
                  ),
                );
              },
            ),
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [
                    Colors.black.withValues(alpha: 0.55),
                    Colors.black.withValues(alpha: 0.1),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 22,
              top: 28,
              right: 80,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    banner.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      height: 1.05,
                      letterSpacing: -0.8,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    banner.subtitle,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.92),
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return ClipRRect(
      borderRadius: radius,
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF111827), Color(0xFF1F2937)],
          ),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
        alignment: Alignment.centerLeft,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              banner.title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              banner.subtitle,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.9),
                fontSize: 28,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BannerVideo extends StatefulWidget {
  final String url;

  const _BannerVideo({required this.url});

  @override
  State<_BannerVideo> createState() => _BannerVideoState();
}

class _BannerVideoState extends State<_BannerVideo> {
  VideoPlayerController? _controller;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    try {
      final c = VideoPlayerController.networkUrl(Uri.parse(widget.url));
      _controller = c;
      await c.initialize();
      await c.setLooping(true);
      await c.setVolume(0);
      await c.play();
      if (mounted) setState(() {});
    } catch (_) {
      if (mounted) setState(() => _failed = true);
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
      return Container(
        color: const Color(0xFFE8E8E8),
        child: const Icon(Icons.image_not_supported_outlined),
      );
    }
    return SizedBox.expand(
      child: FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          width: _controller!.value.size.width,
          height: _controller!.value.size.height,
          child: VideoPlayer(_controller!),
        ),
      ),
    );
  }
}

class _PageDot extends StatelessWidget {
  final bool active;

  const _PageDot({required this.active});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOutCubic,
      margin: const EdgeInsets.symmetric(horizontal: 4),
      width: active ? 22 : 8,
      height: 8,
      decoration: BoxDecoration(
        color: active ? AppColors.accentBlue : const Color(0xFFD1D5DB),
        borderRadius: BorderRadius.circular(4),
      ),
    );
  }
}
