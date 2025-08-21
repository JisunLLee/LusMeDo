import '../models/media_info.dart';

/// 모든 미디어 파서가 구현해야 하는 추상 클래스(인터페이스).
abstract class MediaParserService {
  /// 이 서비스가 주어진 URL을 처리할 수 있는지 확인합니다.
  bool canParse(String url);

  /// URL을 파싱하여 [MediaInfo] 리스트를 반환합니다.
  Future<List<MediaInfo>> parse(String url);
}
