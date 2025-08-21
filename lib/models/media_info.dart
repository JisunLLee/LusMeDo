// 1. 미디어 정보를 담을 데이터 모델을 정의합니다.
class MediaInfo {
  final String id; // 각 항목을 식별하기 위한 고유 ID
  final String platform; // 미디어가 어느 플랫폼에서 왔는지 (예: X, YouTube)
  final String mediaType; // 미디어 종류 (예: JPG, MP4)
  final String thumbnailUrl; // 썸네일 이미지 URL
  final String downloadUrl; // 실제 다운로드할 원본 미디어 URL
  final String? audioDownloadUrl; // 유튜브 병합을 위한 오디오 스트림 URL

  MediaInfo({
    required this.id,
    required this.platform,
    required this.mediaType,
    required this.thumbnailUrl,
    required this.downloadUrl,
    this.audioDownloadUrl,
  });
}
