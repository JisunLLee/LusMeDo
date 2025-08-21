import '../models/media_info.dart';
import 'instagram_parser_service.dart';
import 'media_parser_service.dart';
import 'x_parser_service.dart';
import 'youtube_parser_service.dart';

class MediaFetchService {
  // 지원하는 모든 파서 서비스 목록
  final List<MediaParserService> _parsers = [
    XParserService(),
    YoutubeParserService(),
    InstagramParserService(),
  ];

  /// URL에 맞는 파서를 찾아 미디어 정보를 가져옵니다.
  Future<List<MediaInfo>> fetchMediaInfo(String url) async {
    final parser = _parsers.firstWhere(
      (p) => p.canParse(url),
      orElse: () => throw Exception("지원하지 않는 URL입니다."),
    );

    return parser.parse(url);
  }
}
