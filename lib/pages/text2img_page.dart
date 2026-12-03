import 'dart:typed_data';
import 'dart:ui' as ui;
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:file_saver/file_saver.dart';
import 'package:http/http.dart' as http;
import 'package:share_plus/share_plus.dart';

import 'image_preview_page.dart';
import '../models/prompt_options.dart';
import '../widgets/prompt_tag_selector.dart';
import '../widgets/slider_row.dart';

class Text2ImgPage extends StatefulWidget {
  const Text2ImgPage({super.key});

  @override
  State<Text2ImgPage> createState() => _Text2ImgPageState();
}

class _Text2ImgPageState extends State<Text2ImgPage> {
  int _currentStep = 0;

  // ── Step 1 data ─────────────────────────────────
  double _width = 512; // 輸出寬度（預設 = 原圖寬度，選圖後更新）
  double _height = 512; // 輸出高度
  final _promptController = TextEditingController();
  // bool _isPromptEnglish = true;

  // ── Step 2 data ─────────────────────────────────
  bool _isGenerating = false;
  String? _errorMessage;
  Uint8List? _resultBytes;

  // 風格與畫家 ID與常用詞語
  Set<String> _selectedStyles = {};
  Set<String> _selectedArtists = {};
  Set<String> _selectedCommonWords = {};

  @override
  void dispose() {
    _promptController.dispose();
    super.dispose();
  }

  // 呼叫 API（目前 mock）
  Future<void> _generate() async {
    setState(() {
      _isGenerating = true;
      _errorMessage = null;
    });

    try {
      // 1. 組合最終的 Prompt（包含風格與畫家的英文）
      final basePrompt = _promptController.text.trim();
      final stylePrompts = imageStyles
          .where((s) => _selectedStyles.contains(s.id))
          .map((s) => s.promptEn);
      final artistPrompts = artists
          .where((a) => _selectedArtists.contains(a.id))
          .map((a) => a.promptEn);
      final commonWordPrompts = commonWords
          .where((w) => _selectedCommonWords.contains(w.id))
          .map((w) => w.promptEn);

      final finalPrompt = [
        basePrompt,
        ...stylePrompts,
        ...artistPrompts,
        ...commonWordPrompts,
      ].where((s) => s.isNotEmpty).join(', ');

      // 2. 建立 API 請求
      // ⚠️ 注意：Cloudflare Workers 預設是 https
      final url = Uri.parse(
        'https://test-cloudflare-ai-backend.rockie2695.workers.dev/api/text2img',
      );
      final request = http.MultipartRequest('POST', url);
      final hasChinese = RegExp(r'[\u4e00-\u9fa5]').hasMatch(finalPrompt);
      final language = hasChinese ? 'chinese' : 'english';

      // 3. 添加表單欄位 (對應 Hono 後端的接收變數)
      request.fields['prompt'] = finalPrompt;
      // 如果開啟了英文開關，告訴後端是英文；否則後端會用 Gemma 自動翻譯成英文
      request.fields['language'] = language;
      request.fields['width'] = _width.round().toString();
      request.fields['height'] = _height.round().toString();

      // 4. 添加圖片檔案
      if (_imageBytes == null) throw Exception('圖片未載入');
      request.files.add(
        http.MultipartFile.fromBytes(
          'image',
          _imageBytes!,
          filename: _imageName ?? 'image.png',
        ),
      );

      // 5. 發送請求
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      // 6. 處理回應
      if (response.statusCode == 200) {
        // 成功：將回傳的二進位資料轉成圖片 bytes
        setState(() {
          _resultBytes = response.bodyBytes;
          _currentStep = 2; // 跳到步驟 3
          _isGenerating = false;
        });
      } else {
        // 失敗：嘗試解析後端回傳的 JSON 錯誤訊息
        String errorMsg = '生成失敗 (HTTP ${response.statusCode})';
        try {
          final Map<String, dynamic> json = jsonDecode(response.body);
          if (json.containsKey('error')) {
            errorMsg = json['error'];
          }
        } catch (_) {
          // 如果無法解析 JSON，顯示原始文字
          if (response.body.isNotEmpty) {
            errorMsg += '\n${response.body}';
          }
        }
        throw Exception(errorMsg);
      }
    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
        _isGenerating = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Text2Img')),
      body: const Center(child: Text('Text2Img Content')),
    );
  }
}
