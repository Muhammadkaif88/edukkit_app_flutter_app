import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/course_video.dart';
import '../models/lesson_model.dart';

/// Stream format type for playback
enum VideoStreamType {
  hls,
  mp4,
}

/// Resolved playback information ready for consumption by any video player widget.
@immutable
class VideoPlaybackInfo {
  final String playbackUrl;
  final String? fallbackUrl;
  final String? thumbnailUrl;
  final VideoStreamType streamType;
  final Map<String, String> httpHeaders;
  final String title;
  final String? duration;
  final VideoProviderType provider;
  final String videoId;

  const VideoPlaybackInfo({
    required this.playbackUrl,
    this.fallbackUrl,
    this.thumbnailUrl,
    this.streamType = VideoStreamType.hls,
    this.httpHeaders = const {},
    required this.title,
    this.duration,
    required this.provider,
    required this.videoId,
  });

  bool get isHls => streamType == VideoStreamType.hls;
  bool get isMp4 => streamType == VideoStreamType.mp4;

  @override
  String toString() =>
      'VideoPlaybackInfo(provider: ${provider.name}, url: $playbackUrl, streamType: ${streamType.name})';
}

/// Abstract provider strategy allowing interchangeable video backends.
abstract class VideoProviderStrategy {
  VideoProviderType get providerType;
  Future<VideoPlaybackInfo> resolvePlayback(CourseVideo video);
}

/// Bunny Stream Video Provider Implementation.
///
/// Secure client-side playback resolution for Bunny Stream.
/// Note: NEVER includes secret API keys. Uses only client-safe CDN hostname,
/// Library ID, and Video ID to construct standardized HLS / MP4 playback endpoints.
///
/// Bunny Stream URL structure:
///   HLS:       https://{cdn_hostname}/{video_guid}/playlist.m3u8
///   MP4 720p:  https://{cdn_hostname}/{video_guid}/play_720p.mp4
///   Thumbnail: https://{cdn_hostname}/{video_guid}/thumbnail.jpg
///
/// The cdn_hostname is the Pull Zone hostname linked to the library,
/// visible in Bunny Stream Dashboard → Library → CDN Hostname.
class BunnyVideoProvider implements VideoProviderStrategy {
  @override
  VideoProviderType get providerType => VideoProviderType.bunny;

  @override
  Future<VideoPlaybackInfo> resolvePlayback(CourseVideo video) async {
    final videoId = video.providerVideoId.trim();
    final cdn = (video.cdnHostname != null && video.cdnHostname!.isNotEmpty)
        ? video.cdnHostname!.trim()
        : null;

    // Build standard Bunny Stream CDN URLs using the pull zone hostname
    if (cdn != null && cdn.isNotEmpty) {
      final String hlsUrl    = 'https://$cdn/$videoId/playlist.m3u8';
      final String mp4Url    = 'https://$cdn/$videoId/play_720p.mp4';
      final String thumbUrl  = video.thumbnailUrl ?? 'https://$cdn/$videoId/thumbnail.jpg';

      return VideoPlaybackInfo(
        playbackUrl:   hlsUrl,
        fallbackUrl:   mp4Url,
        thumbnailUrl:  thumbUrl,
        streamType:    VideoStreamType.hls,
        httpHeaders: const {
          'User-Agent': 'Edukkit-Flutter-App/1.0',
        },
        title:    video.title,
        duration: video.duration,
        provider: VideoProviderType.bunny,
        videoId:  videoId,
      );
    }

    // If no CDN hostname configured: try the library-based direct MP4 fallback
    // Bunny Stream also exposes: https://video.bunnycdn.com/{libraryId}/{videoId}/play_720p.mp4
    // This is used only as an emergency fallback and requires open/token-less access.
    final String libraryFallbackMp4 =
        'https://video.bunnycdn.com/${video.libraryId ?? ""}/$videoId/play_720p.mp4';

    if (kDebugMode) {
      debugPrint(
          '[BunnyVideoProvider] ⚠️ No CDN hostname configured for video $videoId. '
          'Trying library-based fallback URL: $libraryFallbackMp4');
    }

    return VideoPlaybackInfo(
      playbackUrl:  libraryFallbackMp4,
      fallbackUrl:  null,
      thumbnailUrl: video.thumbnailUrl,
      streamType:   VideoStreamType.mp4,
      httpHeaders: const {
        'User-Agent': 'Edukkit-Flutter-App/1.0',
      },
      title:    video.title,
      duration: video.duration,
      provider: VideoProviderType.bunny,
      videoId:  videoId,
    );
  }
}


/// Direct URL Video Provider (handles direct MP4 / HLS URLs)
class DirectUrlVideoProvider implements VideoProviderStrategy {
  @override
  VideoProviderType get providerType => VideoProviderType.direct;

  @override
  Future<VideoPlaybackInfo> resolvePlayback(CourseVideo video) async {
    final url = (video.directUrl != null && video.directUrl!.isNotEmpty)
        ? video.directUrl!
        : video.providerVideoId;

    final isHls = url.contains('.m3u8');

    return VideoPlaybackInfo(
      playbackUrl: url,
      fallbackUrl: null,
      thumbnailUrl: video.thumbnailUrl,
      streamType: isHls ? VideoStreamType.hls : VideoStreamType.mp4,
      title: video.title,
      duration: video.duration,
      provider: VideoProviderType.direct,
      videoId: video.id,
    );
  }
}

/// Vimeo Video Provider (Future placeholder for DRM/Protected streaming)
class VimeoVideoProvider implements VideoProviderStrategy {
  @override
  VideoProviderType get providerType => VideoProviderType.vimeo;

  @override
  Future<VideoPlaybackInfo> resolvePlayback(CourseVideo video) async {
    // Placeholder resolution
    return VideoPlaybackInfo(
      playbackUrl: video.directUrl ?? 'https://player.vimeo.com/video/${video.providerVideoId}',
      streamType: VideoStreamType.hls,
      title: video.title,
      duration: video.duration,
      provider: VideoProviderType.vimeo,
      videoId: video.providerVideoId,
    );
  }
}

/// VdoCipher Video Provider (Future placeholder for DRM/Protected streaming)
class VdoCipherVideoProvider implements VideoProviderStrategy {
  @override
  VideoProviderType get providerType => VideoProviderType.vdocipher;

  @override
  Future<VideoPlaybackInfo> resolvePlayback(CourseVideo video) async {
    // Placeholder resolution
    return VideoPlaybackInfo(
      playbackUrl: video.directUrl ?? 'https://player.vdocipher.com/v2/?otp=${video.providerVideoId}',
      streamType: VideoStreamType.hls,
      title: video.title,
      duration: video.duration,
      provider: VideoProviderType.vdocipher,
      videoId: video.providerVideoId,
    );
  }
}

/// Mux Video Provider (Future placeholder)
class MuxVideoProvider implements VideoProviderStrategy {
  @override
  VideoProviderType get providerType => VideoProviderType.mux;

  @override
  Future<VideoPlaybackInfo> resolvePlayback(CourseVideo video) async {
    return VideoPlaybackInfo(
      playbackUrl: 'https://stream.mux.com/${video.providerVideoId}.m3u8',
      streamType: VideoStreamType.hls,
      title: video.title,
      duration: video.duration,
      provider: VideoProviderType.mux,
      videoId: video.providerVideoId,
    );
  }
}

/// Central Video Playback Service.
///
/// Encapsulates video resolution logic, provider routing, error handling,
/// and future auth / signed token injection.
class VideoPlaybackService {
  static final VideoPlaybackService _instance = VideoPlaybackService._internal();
  factory VideoPlaybackService() => _instance;

  final Map<VideoProviderType, VideoProviderStrategy> _strategies = {};

  VideoPlaybackService._internal() {
    _registerDefaultProviders();
  }

  void _registerDefaultProviders() {
    registerProvider(BunnyVideoProvider());
    registerProvider(DirectUrlVideoProvider());
    registerProvider(VimeoVideoProvider());
    registerProvider(VdoCipherVideoProvider());
    registerProvider(MuxVideoProvider());
  }

  /// Register or override a provider strategy
  void registerProvider(VideoProviderStrategy strategy) {
    _strategies[strategy.providerType] = strategy;
  }

  /// Resolve playback information for any given CourseVideo.
  Future<VideoPlaybackInfo> getPlaybackInfo(CourseVideo video) async {
    final strategy = _strategies[video.provider] ?? _strategies[VideoProviderType.direct]!;
    try {
      return await strategy.resolvePlayback(video);
    } catch (e) {
      if (kDebugMode) {
        print('[VideoPlaybackService] Error resolving video ${video.id}: $e');
      }
      // Fallback to direct resolution if available
      if (video.directUrl != null && video.directUrl!.isNotEmpty) {
        return _strategies[VideoProviderType.direct]!.resolvePlayback(video);
      }
      rethrow;
    }
  }

  /// Convenience method to resolve playback for a [LessonModel]
  Future<VideoPlaybackInfo> getPlaybackInfoForLesson(LessonModel lesson) async {
    if (lesson.video != null) {
      return getPlaybackInfo(lesson.video!);
    }

    // Fallback: Construct synthetic CourseVideo from lesson properties
    final syntheticVideo = CourseVideo(
      id: lesson.id ?? 'lesson_vid_${lesson.number}',
      courseId: lesson.courseId,
      lessonId: 'lesson_${lesson.number}',
      title: lesson.title,
      provider: lesson.videoUrl.isNotEmpty
          ? VideoProviderType.direct
          : VideoProviderType.bunny,
      providerVideoId: lesson.videoUrl.isNotEmpty ? lesson.videoUrl : 'edukkit-test-lesson-${lesson.number}',
      directUrl: lesson.videoUrl.isNotEmpty ? lesson.videoUrl : null,
      thumbnailUrl: lesson.thumbnailUrl.isNotEmpty ? lesson.thumbnailUrl : null,
      duration: lesson.duration,
      isPreview: lesson.isFreePreview,
    );

    return getPlaybackInfo(syntheticVideo);
  }
}
