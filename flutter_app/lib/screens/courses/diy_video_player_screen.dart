import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:video_player/video_player.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../core/core.dart';
import '../../models/diy_kit_video_model.dart';
import '../../services/api_service.dart';
import '../store/models/store_models.dart';
import '../store/store_checkout_screen.dart';

class DiyVideoPlayerScreen extends StatefulWidget {
  final DiyKitVideoModel video;

  const DiyVideoPlayerScreen({
    super.key,
    required this.video,
  });

  @override
  State<DiyVideoPlayerScreen> createState() => _DiyVideoPlayerScreenState();
}

class _DiyVideoPlayerScreenState extends State<DiyVideoPlayerScreen> {
  VideoPlayerController? _videoController;
  bool _isVideoLoading = false;
  bool _hasVideoError = false;
  bool _isPlaying = false;
  bool _isSaved = false;
  List<StoreProduct> _diyKits = [];

  bool get _isYouTube {
    final url = widget.video.videoUrl?.toLowerCase() ?? '';
    return url.contains('youtu.be') || url.contains('youtube.com');
  }

  @override
  void initState() {
    super.initState();
    _initVideoPlayer();
    _loadDiyKits();
  }

  Future<void> _loadDiyKits() async {
    try {
      final kits = await ApiService().getProducts(productType: 'diy_kit');
      if (mounted && kits.isNotEmpty) {
        setState(() => _diyKits = kits);
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _videoController?.removeListener(_videoListener);
    _videoController?.dispose();
    super.dispose();
  }

  Future<void> _initVideoPlayer() async {
    final videoUrl = widget.video.videoUrl;
    if (videoUrl == null || videoUrl.trim().isEmpty) {
      if (mounted) {
        setState(() {
          _isVideoLoading = false;
          _hasVideoError = false;
          _videoController = null;
        });
      }
      return;
    }

    // YouTube URLs open via external launcher / YouTube app
    if (_isYouTube) {
      if (mounted) {
        setState(() {
          _isVideoLoading = false;
          _hasVideoError = false;
          _videoController = null;
        });
      }
      return;
    }

    if (mounted) {
      setState(() {
        _isVideoLoading = true;
        _hasVideoError = false;
      });
    }

    try {
      final uri = Uri.parse(videoUrl.trim());
      final controller = VideoPlayerController.networkUrl(uri);
      await controller.initialize();
      controller.addListener(_videoListener);

      if (mounted) {
        setState(() {
          _videoController = controller;
          _isVideoLoading = false;
          _hasVideoError = false;
        });
        controller.play();
      }
    } catch (e) {
      debugPrint('[DiyVideoPlayerScreen] Video init error: $e');
      if (mounted) {
        setState(() {
          _isVideoLoading = false;
          _hasVideoError = true;
        });
      }
    }
  }

  Future<void> _openExternalVideo() async {
    final urlStr = widget.video.videoUrl;
    if (urlStr == null || urlStr.trim().isEmpty) return;
    try {
      final uri = Uri.parse(urlStr.trim());
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        await launchUrl(uri);
      }
    } catch (e) {
      debugPrint('[DiyVideoPlayerScreen] Launch error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not open video URL: $urlStr')),
        );
      }
    }
  }

  void _videoListener() {
    if (_videoController == null || !mounted) return;
    final isPlaying = _videoController!.value.isPlaying;
    if (isPlaying != _isPlaying) {
      setState(() {
        _isPlaying = isPlaying;
      });
    }
  }

  void _togglePlayPause() {
    if (_videoController == null || !_videoController!.value.isInitialized) return;
    if (_videoController!.value.isPlaying) {
      _videoController!.pause();
    } else {
      _videoController!.play();
    }
  }

  @override
  Widget build(BuildContext context) {
    final video = widget.video;
    final isInitialized = _videoController != null && _videoController!.value.isInitialized;

    return Scaffold(
      backgroundColor: context.scaffoldBg,
      appBar: AppBar(
        backgroundColor: context.scaffoldBg,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: context.textPrimary, size: 20),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'DIY Kit Tutorial',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: context.textPrimary,
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(
              _isSaved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
              color: _isSaved ? const Color(0xFF4F46E5) : context.textSecondary,
              size: 22,
            ),
            onPressed: () {
              setState(() => _isSaved = !_isSaved);
              ScaffoldMessenger.of(context).clearSnackBars();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(_isSaved ? 'Saved to bookmarks' : 'Removed from bookmarks'),
                  duration: const Duration(seconds: 1),
                  backgroundColor: const Color(0xFF4F46E5),
                ),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. VIDEO PLAYER CANVAS
            Container(
              decoration: BoxDecoration(
                color: const Color(0xFF0F172A),
                borderRadius: BorderRadius.circular(20),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x1F000000),
                    blurRadius: 18,
                    offset: Offset(0, 8),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: AspectRatio(
                  aspectRatio: 16 / 9,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      // Video or Placeholder Canvas
                      if (_isYouTube) ...[
                        Stack(
                          fit: StackFit.expand,
                          children: [
                            if (video.thumbnailUrl != null && video.thumbnailUrl!.isNotEmpty)
                              CachedNetworkImage(
                                imageUrl: video.thumbnailUrl!,
                                fit: BoxFit.cover,
                                errorWidget: (ctx, url, err) => Container(color: const Color(0xFF0F172A)),
                              )
                            else
                              Container(color: const Color(0xFF0F172A)),
                            Container(
                              color: Colors.black.withValues(alpha: 0.35),
                            ),
                            Center(
                              child: InkWell(
                                onTap: _openExternalVideo,
                                borderRadius: BorderRadius.circular(30),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFF0000),
                                    borderRadius: BorderRadius.circular(30),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.red.withValues(alpha: 0.4),
                                        blurRadius: 16,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 26),
                                      const SizedBox(width: 8),
                                      Text(
                                        'Watch on YouTube',
                                        style: GoogleFonts.plusJakartaSans(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w800,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ] else if (_isVideoLoading) ...[
                        Container(
                          color: const Color(0xFF0F172A),
                          child: const Center(
                            child: CircularProgressIndicator(
                              strokeWidth: 3,
                              color: Color(0xFF4F46E5),
                            ),
                          ),
                        ),
                      ] else if (_hasVideoError) ...[
                        Container(
                          color: const Color(0xFF0F172A),
                          padding: const EdgeInsets.all(20),
                          child: Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.error_outline_rounded, color: Color(0xFFEF4444), size: 36),
                                const SizedBox(height: 8),
                                Text(
                                  'Unable to load video stream',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    ElevatedButton.icon(
                                      onPressed: _initVideoPlayer,
                                      icon: const Icon(Icons.refresh_rounded, size: 16),
                                      label: const Text('Retry'),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: const Color(0xFF4F46E5),
                                        foregroundColor: Colors.white,
                                      ),
                                    ),
                                    if (video.videoUrl != null && video.videoUrl!.isNotEmpty) ...[
                                      const SizedBox(width: 8),
                                      OutlinedButton.icon(
                                        onPressed: _openExternalVideo,
                                        icon: const Icon(Icons.open_in_new_rounded, size: 16),
                                        label: const Text('Open Link'),
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor: Colors.white,
                                          side: const BorderSide(color: Colors.white38),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ] else if (isInitialized) ...[
                        Center(
                          child: AspectRatio(
                            aspectRatio: _videoController!.value.aspectRatio > 0
                                ? _videoController!.value.aspectRatio
                                : 16 / 9,
                            child: VideoPlayer(_videoController!),
                          ),
                        ),
                      ] else ...[
                        // Video Uploading Soon Placeholder Card
                        Container(
                          color: const Color(0xFF0F172A),
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF4F46E5).withValues(alpha: 0.15),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: const Color(0xFF4F46E5).withValues(alpha: 0.3),
                                      width: 1.5,
                                    ),
                                  ),
                                  child: const Center(
                                    child: Icon(
                                      Icons.play_circle_outline_rounded,
                                      color: Color(0xFF818CF8),
                                      size: 28,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  'Video Lesson Coming Soon',
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'The video for "${video.title}" will be available here shortly.',
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w500,
                                    color: const Color(0xFF94A3B8),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],

                      // Top Badges
                      Positioned(
                        top: 12,
                        left: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFF10B981),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            'FREE VIDEO',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ),

                      // Center Play / Pause button if video initialized
                      if (isInitialized && !_isVideoLoading && !_hasVideoError)
                        Center(
                          child: InkWell(
                            onTap: _togglePlayPause,
                            customBorder: const CircleBorder(),
                            child: Container(
                              width: 54,
                              height: 54,
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.55),
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white70, width: 2),
                              ),
                              child: Icon(
                                _isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                                color: Colors.white,
                                size: 34,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: 20),

            // 2. VIDEO METADATA & TITLE
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
                  decoration: BoxDecoration(
                    color: const Color(0xFF10B981).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'FREE',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF059669),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
                  decoration: BoxDecoration(
                    color: context.cardBg,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: context.borderColor),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.schedule_rounded, size: 13, color: context.textSecondary),
                      const SizedBox(width: 4),
                      Text(
                        video.duration,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: context.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                Text(
                  'Order #${video.displayOrder}',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: context.textSecondary,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            Text(
              video.title,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: context.textPrimary,
                height: 1.3,
              ),
            ),

            const SizedBox(height: 12),

            Text(
              video.description.isNotEmpty
                  ? video.description
                  : 'Follow along with this hands-on DIY Kit video tutorial to build and test your hardware projects.',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13.5,
                fontWeight: FontWeight.w500,
                color: context.textSecondary,
                height: 1.5,
              ),
            ),

            const SizedBox(height: 24),

            // 3. Informational Free Banner
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF4F46E5).withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: const Color(0xFF4F46E5).withValues(alpha: 0.2),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: const Color(0xFF4F46E5).withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.play_lesson_rounded,
                      color: Color(0xFF4F46E5),
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Free DIY Learning',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: context.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'No enrolment or kit purchase required to watch this video.',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                            color: context.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            if (_diyKits.isNotEmpty) ...[
              const SizedBox(height: 18),
              Text(
                'Get the Physical DIY Kit',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: context.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              ..._diyKits.map((kit) => Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: context.cardBg,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: context.borderColor),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                kit.name,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: context.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '₹${kit.price.toInt()} • Doorstep Courier Delivery',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: const Color(0xFF10B981),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        ElevatedButton.icon(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => StoreCheckoutScreen(directBuyProduct: kit),
                              ),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF4F46E5),
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          icon: const Icon(Icons.shopping_bag_outlined, size: 16),
                          label: Text(
                            'Buy Kit',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )),
            ],
          ],
        ),
      ),
    );
  }
}
