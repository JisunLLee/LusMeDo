import '../models/media_info.dart';
import 'media_parser_service.dart';

class InstagramParserService implements MediaParserService {
  @override
  bool canParse(String url) {
    return url.contains('instagram.com');
  }

  @override
  Future<List<MediaInfo>> parse(String url) async {
    // Instagram Mock 데이터
    return [
      MediaInfo(
        id: 'ig-1',
        platform: 'Instagram',
        mediaType: 'MP4',
        thumbnailUrl:
            'https://via.placeholder.com/150/0000FF/808080?Text=Instagram+Video',
        downloadUrl: url,
      ),
    ];
  }
}
