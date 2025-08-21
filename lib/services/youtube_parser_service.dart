import 'package:youtube_explode_dart/youtube_explode_dart.dart';

import '../models/media_info.dart';
import 'media_parser_service.dart';

class YoutubeParserService implements MediaParserService {
  @override
  bool canParse(String url) {
    return url.contains('youtube.com') || url.contains('youtu.be');
  }

  @override
  Future<List<MediaInfo>> parse(String url) async {
    final yt = YoutubeExplode();
    try {
      // youtube_explode_dart는 다양한 URL 형식을 자동으로 처리합니다.
      // yt.videos.get()은 URL을 직접 받아 Video 객체를 가져올 수 있습니다.
      final video = await yt.videos.get(url);
      final manifest = await yt.videos.streamsClient.getManifest(video.id);
      final List<MediaInfo> mediaList = [];

      // 화질별로 가장 좋은 스트림을 저장하는 맵 (Muxed 스트림 우선)
      final Map<String, StreamInfo> bestStreamsByQuality = {};

      // 1. Muxed 스트림 (영상+음성, 최대 720p)을 먼저 처리합니다.
      for (final streamInfo in manifest.muxed) {
        final qualityLabel =
            '${streamInfo.videoQuality.name.replaceAll(RegExp(r'[^0-9]'), '')}p';
        // 동일 화질에서 더 높은 비트레이트의 스트림으로 교체하도록 개선
        final existing = bestStreamsByQuality[qualityLabel];
        if (existing == null ||
            streamInfo.bitrate.bitsPerSecond > existing.bitrate.bitsPerSecond) {
          bestStreamsByQuality[qualityLabel] = streamInfo;
        }
      }

      // 2. 병합을 위해 가장 음질이 좋은 오디오 스트림을 찾습니다.
      final audioStreams = manifest.audioOnly;
      AudioOnlyStreamInfo? bestAudio;
      if (audioStreams.isNotEmpty) {
        final sortedAudioStreams = List.of(audioStreams)
          ..sort((a, b) => b.bitrate.compareTo(a.bitrate));
        bestAudio = sortedAudioStreams.first;
      }

      // 3. Video-Only 스트림(주로 1080p 이상)을 처리합니다.
      //    Muxed 스트림이 없는 화질에 대해서만, 병합 옵션으로 추가합니다.
      if (bestAudio != null) {
        for (final videoStream in manifest.videoOnly) {
          final qualityLabel =
              '${videoStream.videoQuality.name.replaceAll(RegExp(r'[^0-9]'), '')}p';
          if (!bestStreamsByQuality.containsKey(qualityLabel)) {
            bestStreamsByQuality[qualityLabel] = videoStream;
          }
        }
      }

      // 4. 수집된 스트림들을 MediaInfo 리스트로 변환합니다.
      // for-in 루프를 사용하여 가독성을 높입니다.
      for (final entry in bestStreamsByQuality.entries) {
        final quality = entry.key;
        final streamInfo = entry.value;

        if (streamInfo is MuxedStreamInfo) {
          // 음성 포함된 Muxed 스트림
          mediaList.add(
            MediaInfo(
              id: '${video.id.value}_${quality}_muxed',
              platform: 'YouTube ($quality)',
              mediaType: streamInfo.container.name.toUpperCase(),
              thumbnailUrl: video.thumbnails.highResUrl,
              downloadUrl: streamInfo.url.toString(),
            ),
          );
        } else if (streamInfo is VideoOnlyStreamInfo && bestAudio != null) {
          // 음성 없는 Video-Only 스트림 (병합 대상)
          mediaList.add(
            MediaInfo(
              id: '${video.id.value}_${quality}_merged',
              platform: 'YouTube ($quality)',
              mediaType: 'MP4', // 병합 후 컨테이너는 MP4
              thumbnailUrl: video.thumbnails.highResUrl,
              downloadUrl: streamInfo.url.toString(),
              audioDownloadUrl: bestAudio.url.toString(),
            ),
          );
        }
      }

      // 다운로드 가능한 스트림이 없으면 예외 발생
      if (mediaList.isEmpty) {
        throw Exception('No downloadable streams found for this video.');
      }

      // 화질 높은 순으로 정렬
      mediaList.sort((a, b) {
        final aRes =
            int.tryParse(a.platform.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
        final bRes =
            int.tryParse(b.platform.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;

        return bRes.compareTo(aRes);
      });

      return mediaList;
    } finally {
      yt.close(); // 리소스 누수를 방지하기 위해 클라이언트를 닫아줍니다.
    }
  }
}
