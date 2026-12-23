import 'dart:convert';
import 'dart:typed_data';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

const String kBackendBaseUrl =
    'https://test-cloudflare-ai-backend.rockie2695.workers.dev';

/// 任何地方成功儲存圖片後，遞增此值即可通知首頁刷新
final ValueNotifier<int> imageLibraryVersion = ValueNotifier<int>(0);

class SavedImage {
  final String id;
  final String fileKey;
  final String uploadedAt;

  SavedImage({
    required this.id,
    required this.fileKey,
    required this.uploadedAt,
  });

  factory SavedImage.fromJson(Map<String, dynamic> json) {
    return SavedImage(
      id: json['id'] as String,
      fileKey: json['file_key'] as String,
      uploadedAt: (json['uploaded_at'] ?? '') as String,
    );
  }

  /// 拼接出可直接給 CachedNetworkImage / PhotoView 使用的 URL
  String get imageUrl => Uri.https(
    'test-cloudflare-ai-backend.rockie2695.workers.dev',
    '/api/file/$fileKey',
  ).toString();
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
Future<void> uploadImageToLibrary(Uint8List bytes, {String? filename}) async {
  final token = await _requireIdToken();
  final url = Uri.parse('$kBackendBaseUrl/api/upload');
  final request = http.MultipartRequest('POST', url);

  request.headers['Authorization'] = 'Bearer $token';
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
}

/// 取得目前使用者的圖庫列表
Future<List<SavedImage>> fetchSavedImages() async {
  final token = await _requireIdToken();
  final url = Uri.parse('$kBackendBaseUrl/api/images');
  final response = await http.get(
    url,
    headers: {'Authorization': 'Bearer $token'},
  );

  if (response.statusCode != 200) {
    throw Exception('讀取圖庫失敗 (${response.statusCode}): ${response.body}');
  }

  final List<dynamic> data = jsonDecode(response.body) as List<dynamic>;
  return data
      .map((e) => SavedImage.fromJson(e as Map<String, dynamic>))
      .toList();
}
