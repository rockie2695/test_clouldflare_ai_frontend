import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

const String kBackendBaseUrl =
    'https://test-cloudflare-ai-backend.rockie2695.workers.dev';

/// 有新圖片上傳到圖庫時遞增，通知首頁刷新
final ValueNotifier<int> imageLibraryVersion = ValueNotifier<int>(0);

/// 公開狀態被切換時遞增，通知公開分頁刷新
final ValueNotifier<int> publicFeedVersion = ValueNotifier<int>(0);

class SavedImage {
  final String id;
  final String userId;
  final String fileKey;
  final String uploadedAt;
  final bool isPublic;

  SavedImage({
    required this.id,
    required this.userId,
    required this.fileKey,
    required this.uploadedAt,
    required this.isPublic,
  });

  factory SavedImage.fromJson(Map<String, dynamic> json) {
    final rawPublic = json['is_public'];
    return SavedImage(
      id: json['id'] as String,
      userId: (json['user_id'] ?? '') as String,
      fileKey: json['file_key'] as String,
      uploadedAt: (json['uploaded_at'] ?? '') as String,
      isPublic: rawPublic == 1 || rawPublic == true || rawPublic == '1',
    );
  }

  SavedImage copyWith({bool? isPublic}) {
    return SavedImage(
      id: id,
      userId: userId,
      fileKey: fileKey,
      uploadedAt: uploadedAt,
      isPublic: isPublic ?? this.isPublic,
    );
  }

  /// 拼接出可直接給 CachedNetworkImage / PhotoView 使用的 URL
  String get imageUrl => Uri.https(
    'test-cloudflare-ai-backend.rockie2695.workers.dev',
    '/api/file/$fileKey',
  ).toString();
}

class ImagePageResult {
  final List<SavedImage> items;
  final bool hasMore;

  ImagePageResult({required this.items, required this.hasMore});
}

Future<String> _requireIdToken() async {
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) {
    throw Exception('用戶未登入，請重新登入。');
  }
  final token = await user.getIdToken();
  if (token == null || token.isEmpty) {
    throw Exception('無法取得身分驗證 Token。');
  }
  return token;
}

/// 上傳圖片到雲端圖庫（KV + D1）
Future<void> uploadImageToLibrary(
  Uint8List bytes, {
  String? filename,
  bool isPublic = false,
}) async {
  final token = await _requireIdToken();
  final url = Uri.parse('$kBackendBaseUrl/api/upload');
  final request = http.MultipartRequest('POST', url);

  request.headers['Authorization'] = 'Bearer $token';
  request.fields['isPublic'] = isPublic.toString();

  request.files.add(
    http.MultipartFile.fromBytes(
      'image',
      bytes,
      filename:
          filename ?? 'image_${DateTime.now().millisecondsSinceEpoch}.png',
    ),
  );

  final streamed = await request.send();
  final response = await http.Response.fromStream(streamed);

  if (response.statusCode != 200) {
    throw Exception('上傳失敗 (${response.statusCode}): ${response.body}');
  }

  // 通知首頁刷新
  imageLibraryVersion.value++;
  if (isPublic) publicFeedVersion.value++;
}

/// 取得分頁圖庫
Future<ImagePageResult> fetchSavedImages({
  bool publicOnly = false,
  int limit = 20,
  int offset = 0,
}) async {
  final token = await _requireIdToken();
  final uri = Uri.parse('$kBackendBaseUrl/api/images').replace(
    queryParameters: {
      'scope': publicOnly ? 'public' : 'self',
      'limit': '$limit',
      'offset': '$offset',
    },
  );

  final response = await http.get(
    uri,
    headers: {'Authorization': 'Bearer $token'},
  );

  if (response.statusCode != 200) {
    throw Exception('讀取圖庫失敗 (${response.statusCode}): ${response.body}');
  }

  final Map<String, dynamic> data =
      jsonDecode(response.body) as Map<String, dynamic>;
  final List<dynamic> rawItems = (data['items'] as List<dynamic>?) ?? [];
  final items = rawItems
      .map((e) => SavedImage.fromJson(e as Map<String, dynamic>))
      .toList();

  return ImagePageResult(items: items, hasMore: data['hasMore'] == true);
}

/// 切換圖片是否公開
Future<bool> toggleImagePublic(String id, bool isPublic) async {
  final token = await _requireIdToken();
  final uri = Uri.parse('$kBackendBaseUrl/api/images/$id/visibility');

  final response = await http.patch(
    uri,
    headers: {
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
    },
    body: jsonEncode({'isPublic': isPublic}),
  );

  if (response.statusCode != 200) {
    throw Exception('更新公開狀態失敗 (${response.statusCode}): ${response.body}');
  }

  publicFeedVersion.value++;
  return isPublic;
}
