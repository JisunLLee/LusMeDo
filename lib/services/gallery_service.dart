import 'package:flutter/services.dart';

/// MethodChannel을 사용하여 네이티브 갤러리 저장 기능을 호출하는 서비스
class GalleryService {
  // 채널 이름은 네이티브 코드와 반드시 일치해야 합니다.
  static const MethodChannel _channel = MethodChannel(
    'com.example.media_downloader/gallery',
  );

  /// 지정된 [path]의 파일을 기기 앨범에 저장하도록 네이티브 코드를 호출합니다.
  static Future<bool> saveToGallery(String path) async {
    try {
      // 'saveToGallery' 메서드를 호출하고 파일 경로를 인자로 전달합니다.
      final bool success = await _channel.invokeMethod('saveToGallery', {
        'path': path,
      });
      return success;
    } on PlatformException catch (e) {
      print("앨범 저장 실패 (네이티브 오류): ${e.message}");
      return false;
    }
  }
}
