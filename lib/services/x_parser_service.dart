import 'dart:convert';

import '../models/media_info.dart';
import 'media_parser_service.dart';
import 'package:http/http.dart' as http;

class XParserService implements MediaParserService {
  @override
  bool canParse(String url) {
    return url.contains('twitter.com') ||
        url.contains('x.com') ||
        url.contains('pbs.twimg.com/');
  }

  @override
  Future<List<MediaInfo>> parse(String url) async {
    if (url.contains('pbs.twimg.com/media/')) {
      // 이미지 직접 링크 처리
      return _parseDirectMediaLink(url);
    } else if (url.contains('pbs.twimg.com/tweet_video_thumb/')) {
      // GIF 썸네일 직접 링크 처리
      return _parseGifThumbnailLink(url);
    } else {
      // 게시글 링크 또는 그 외 링크 처리 (vxtwitter.com API 활용)
      return _parseTweetPost(url);
    }
  }

  /// X(트위터)의 이미지 CDN 링크를 파싱합니다.
  List<MediaInfo> _parseDirectMediaLink(String url) {
    final uri = Uri.parse(url);
    final format = uri.queryParameters['format']?.toUpperCase() ?? 'JPG';

    final newQueryParameters = Map<String, String>.from(uri.queryParameters);
    newQueryParameters['name'] = 'orig';
    final downloadUrl = uri
        .replace(queryParameters: newQueryParameters)
        .toString();

    // ID에서 확장자를 제거하여 일관성을 유지합니다.
    final id = uri.pathSegments.last.split('.').first;

    return [
      MediaInfo(
        id: id,
        platform: 'X (Twitter)',
        mediaType: format,
        thumbnailUrl: url,
        downloadUrl: downloadUrl,
      ),
    ];
  }

  /// X(트위터)의 GIF 썸네일 링크에서 원본 MP4 링크를 생성합니다.
  List<MediaInfo> _parseGifThumbnailLink(String url) {
    final uri = Uri.parse(url);
    // 예: /tweet_video_thumb/Gy47RIXboAAkeca.jpg -> Gy47RIXboAAkeca
    final id = uri.pathSegments.last.split('.').first;
    final downloadUrl = 'https://video.twimg.com/tweet_video/$id.mp4';

    return [
      MediaInfo(
        id: id,
        platform: 'X (Twitter)',
        mediaType: 'GIF', // 사용자가 .gif로 저장하길 원하므로 타입을 GIF로 지정
        thumbnailUrl: url,
        downloadUrl: downloadUrl,
      ),
    ];
  }

  /// 트윗 게시글 URL을 vxtwitter API를 통해 파싱합니다.
  Future<List<MediaInfo>> _parseTweetPost(String url) async {
    final uri = Uri.parse(url);

    // URL에서 /photo/N, /video/N 같은 부분을 제거하고 순수 트윗 경로만 추출합니다.
    // 예: /username/status/12345/photo/1 -> /username/status/12345
    final RegExp tweetPathRegex = RegExp(r'(/[^/]+/status/\d+)');
    final match = tweetPathRegex.firstMatch(uri.path);
    if (match == null) {
      throw Exception('유효한 트윗 URL 형식이 아닙니다.');
    }
    final String tweetPath = match.group(0)!;

    // 더 안정적인 vxtwitter API를 사용합니다.
    final scraperUri = Uri.https('api.vxtwitter.com', tweetPath);

    // 봇으로 의심되는 요청을 차단하는 것을 우회하기 위해 User-Agent 헤더를 추가합니다.
    final response = await http.get(
      scraperUri,
      headers: {
        'User-Agent':
            'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/123.0.0.0 Safari/537.36',
      },
    );

    if (response.statusCode != 200) {
      throw Exception(
        '트윗 정보를 불러오는데 실패했습니다 (Status code: ${response.statusCode})',
      );
    }

    final Map<String, dynamic> jsonResponse;
    try {
      jsonResponse = jsonDecode(response.body);
    } on FormatException catch (e) {
      print('--- JSON 파싱 오류 ---');
      print('요청 URL: $scraperUri');
      print('오류: $e');
      print('--------------------');
      throw Exception('서버로부터 예상치 못한 응답을 받았습니다. API가 변경되었을 수 있습니다.');
    }

    final List<dynamic>? allMedia = jsonResponse['media_extended'];
    if (allMedia == null || allMedia.isEmpty) {
      throw Exception('트윗에서 미디어를 찾을 수 없습니다.');
    }

    final List<MediaInfo> mediaList = [];

    for (final mediaData in allMedia) {
      final String mediaType = mediaData['type']; // "photo", "video", "gif"
      final String mediaUrl = mediaData['url'];

      if (mediaType == 'image') {
        mediaList.addAll(_parseDirectMediaLink(mediaUrl));
      } else if (mediaType == 'video' || mediaType == 'gif') {
        mediaList.add(
          MediaInfo(
            id: Uri.parse(mediaUrl).pathSegments.last.split('.').first,
            platform: 'X (Twitter)',
            mediaType: mediaType == 'gif' ? 'GIF' : 'MP4',
            thumbnailUrl: mediaData['thumbnail_url'] ?? mediaUrl,
            downloadUrl: mediaUrl,
          ),
        );
      }
    }

    if (mediaList.isEmpty) {
      throw Exception('트윗에서 미디어를 찾을 수 없습니다.');
    }

    return mediaList;
  }
}
