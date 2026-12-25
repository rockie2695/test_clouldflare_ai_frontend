import 'dart:typed_data';
import 'dart:ui' as ui;
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_saver/file_saver.dart';
import 'package:http/http.dart' as http;
import 'package:share_plus/share_plus.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'image_preview_page.dart';
import '../models/prompt_options.dart';
import '../widgets/prompt_tag_selector.dart';
import '../widgets/slider_row.dart';

import '../services/generative_service.dart';
import '../services/image_library_service.dart';

class Img2ImgPage extends StatefulWidget {
  const Img2ImgPage({super.key});

  @override
  State<Img2ImgPage> createState() => _Img2ImgPageState();
}

class _Img2ImgPageState extends State<Img2ImgPage> {
  int _currentStep = 0;

  // ── Step 1 data ─────────────────────────────────
  Uint8List? _imageBytes; // 原圖 bytes
  String? _imageName; // 檔名
  int? _originalWidth;
  int? _originalHeight;

  // ── Step 2 data ─────────────────────────────────
  double _width = 512; // 輸出寬度（預設 = 原圖寬度，選圖後更新）
  double _height = 512; // 輸出高度
  final _promptController = TextEditingController();
  // bool _isPromptEnglish = true;

  // ── Step 3 data ─────────────────────────────────
  bool _isGenerating = false;
  String? _errorMessage;
  Uint8List? _resultBytes;

  bool _isSaving = false;
  bool _isSaved = false;

  final _picker = ImagePicker();

  // 風格與畫家 ID與常用詞語
  Set<String> _selectedStyles = {};
  Set<String> _selectedArtists = {};
  Set<String> _selectedCommonWords = {};

  @override
  void dispose() {
    _promptController.dispose();
    super.dispose();
  }

  Future<void> _saveToLibrary() async {
    if (_resultBytes == null || _isSaving || _isSaved) return;
    final messenger = ScaffoldMessenger.of(context);

    setState(() => _isSaving = true);
    try {
      await uploadImageToLibrary(
        _resultBytes!,
        filename: 'img2img_${DateTime.now().millisecondsSinceEpoch}.png',
      );
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _isSaved = true;
      });
      messenger.showSnackBar(const SnackBar(content: Text('已儲存到「我的圖庫」！')));
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      messenger.showSnackBar(SnackBar(content: Text('儲存失敗: $e')));
    }
  }

  // 選圖 + 讀原始尺寸
  Future<void> _pickImage() async {
    final XFile? file = await _picker.pickImage(source: ImageSource.gallery);
    if (file == null) return;

    final bytes = await file.readAsBytes();

    // 讀取原始圖片寬高（避免用已棄用的 decodeImageFromList）
    final codec = await ui.instantiateImageCodec(bytes);
    final frame = await codec.getNextFrame();
    final image = frame.image;
    final w = image.width;
    final h = image.height;
    image.dispose();

    if (w < 128 || w > 2048 || h < 128 || h > 2048) {
      if (!mounted) return; // 异步操作后使用 context 必须先检查 mounted
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('圖片尺寸不符'),
          content: Text('當前圖片尺寸為 ${w}x$h。\n\n請選擇寬高均在 128px 到 2048px 之間的圖片。'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('確定'),
            ),
          ],
        ),
      );
      return; // 尺寸不合格，直接中断，不保存图片
    }

    setState(() {
      _imageBytes = bytes;
      _imageName = file.name;
      _originalWidth = w;
      _originalHeight = h;
      // 預設輸出尺寸 = 原圖尺寸
      _width = w.toDouble();
      _height = h.toDouble();
      _resultBytes = null;
    });
  }

  // 呼叫 API（目前 mock）
  Future<void> _generate() async {
    setState(() {
      _isGenerating = true;
      _errorMessage = null;
      _isSaved = false;
      _isSaving = false;
    });

    try {
      // 1. 組合最終的 Prompt（包含風格與畫家的英文）
      final finalPrompt = generateFinalPrompt(
        prompt: _promptController.text,
        styles: imageStyles,
        artists: artists,
        commonWords: commonWords,
        selectedStyles: _selectedStyles,
        selectedArtists: _selectedArtists,
        selectedCommonWords: _selectedCommonWords,
      );

      // 2. 建立 API 請求
      // ⚠️ 注意：Cloudflare Workers 預設是 https
      final url = Uri.parse(
        'https://test-cloudflare-ai-backend.rockie2695.workers.dev/api/img2img',
      );
      final request = http.MultipartRequest('POST', url);
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw Exception('用戶未登入，請重新登入。');
      }
      final idToken = await user.getIdToken();
      request.headers['Authorization'] = 'Bearer $idToken';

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
      // appBar: AppBar(title: const Text('Img2Img')),
      body:
          // Stepper(
          //   type: StepperType.horizontal,
          //   currentStep: _currentStep,
          //   onStepContinue: null, // 用自訂按鈕（每步按鈕不同）
          //   onStepCancel: null,
          //   controlsBuilder: _buildControls,
          //   steps: [_step1(), _step2(), _step3()],
          // ),
          Column(
            children: [
              // ① 纯手写顶部步骤条，零报错，完美适配
              _buildHeader(),
              const Divider(height: 1),

              // ② 内容区：直接取你原本 Step 的 content
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16.0),
                  child: _currentStep == 0
                      ? _step1().content
                      : _currentStep == 1
                      ? _step2().content
                      : _step3().content,
                ),
              ),

              // ③ 底部按钮区
              _buildControls(
                context,
                ControlsDetails(
                  currentStep: _currentStep,
                  stepIndex: _currentStep,
                ),
              ),
            ],
          ),
    );
  }

  // 顶部横向步骤指示器
  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16.0, horizontal: 16.0),
      child: Row(
        children: [
          _buildStepIcon(0, '選擇圖片'),
          _buildStepLine(0),
          _buildStepIcon(1, '設定參數'),
          _buildStepLine(1),
          _buildStepIcon(2, '結果'),
        ],
      ),
    );
  }

  // 单个步骤圆圈与文字
  Widget _buildStepIcon(int step, String label) {
    final isActive = _currentStep >= step;
    final isDone = _currentStep > step;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isActive
                ? Theme.of(context).colorScheme.primary
                : Colors.grey.shade300,
          ),
          alignment: Alignment.center,
          child: isDone
              ? const Icon(Icons.check, color: Colors.white, size: 18)
              : Text(
                  '${step + 1}',
                  style: TextStyle(
                    color: isActive ? Colors.white : Colors.grey.shade600,
                    fontSize: 14,
                  ),
                ),
        ),
        const SizedBox(height: 6),
        // 文字强制在下方居中
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: isActive ? Colors.black : Colors.grey,
            fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ],
    );
  }

  // 步骤间的连接线
  Widget _buildStepLine(int step) {
    final isActive = _currentStep > step;
    return Expanded(
      child: Container(
        // 向上对齐圆圈中心
        margin: const EdgeInsets.only(bottom: 20, left: 8, right: 8),
        height: 2,
        color: isActive
            ? Theme.of(context).colorScheme.primary
            : Colors.grey.shade300,
      ),
    );
  }

  // ── 每步自訂按鈕列 ─────────────────────────────
  Widget _buildControls(BuildContext context, ControlsDetails details) {
    switch (_currentStep) {
      // Step 1：選擇圖片 → 下一步
      case 0:
        return Padding(
          padding: const EdgeInsets.only(
            top: 16,
            left: 16,
            right: 16,
            bottom: 16,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              FilledButton(
                onPressed: _imageBytes == null
                    ? null
                    : () => setState(() => _currentStep = 1),
                style: FilledButton.styleFrom(
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text('下一步'),
              ),
            ],
          ),
        );

      // Step 2：上一步 / 生成
      case 1:
        return Padding(
          padding: const EdgeInsets.only(
            top: 16,
            left: 16,
            right: 16,
            bottom: 16,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              OutlinedButton(
                onPressed: _isGenerating
                    ? null
                    : () => setState(() => _currentStep = 0),
                child: const Text('上一步'),
              ),
              const SizedBox(width: 8),
              // FilledButton(
              //   onPressed: _isGenerating ? null : _generate,
              //   child: _isGenerating
              //       ? const SizedBox(
              //           width: 16,
              //           height: 16,
              //           child: CircularProgressIndicator(strokeWidth: 2),
              //         )
              //       : const Text('生成'),
              // ),
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: _promptController,
                builder: (context, _, _) {
                  final canGenerate =
                      !_isGenerating &&
                      generateFinalPrompt(
                        prompt: _promptController.text,
                        styles: imageStyles,
                        artists: artists,
                        commonWords: commonWords,
                        selectedStyles: _selectedStyles,
                        selectedArtists: _selectedArtists,
                        selectedCommonWords: _selectedCommonWords,
                      ).isNotEmpty;

                  return FilledButton(
                    onPressed: canGenerate ? _generate : null,
                    style: FilledButton.styleFrom(
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: _isGenerating
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('生成'),
                  );
                },
              ),
            ],
          ),
        );

      // Step 3：重新開始
      default:
        return Padding(
          padding: const EdgeInsets.only(
            top: 16,
            left: 16,
            right: 16,
            bottom: 16,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              OutlinedButton(
                onPressed: () => setState(() {
                  _currentStep = 0;
                  _imageBytes = null;
                  _imageName = null;
                  _originalWidth = null;
                  _originalHeight = null;
                  _resultBytes = null;
                  _promptController.clear();
                  _isSaved = false;
                  _isSaving = false;
                }),
                child: const Text('重新開始'),
              ),
            ],
          ),
        );
    }
  }

  // ── Step 1：選圖 ───────────────────────────────
  Step _step1() {
    return Step(
      title: const Text('選擇圖片'),
      isActive: _currentStep >= 0,
      state: _imageBytes != null ? StepState.complete : StepState.indexed,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '請選擇圖片（寬高需在 128px ~ 2048px 之間）',
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: Colors.grey.shade700),
          ),
          const SizedBox(height: 12),
          if (_imageBytes != null) ...[
            // ClipRRect(
            //   borderRadius: BorderRadius.circular(8),
            //   child: Image.memory(
            //     _imageBytes!,
            //     height: 200,
            //     fit: BoxFit.contain,
            //   ),
            // ),
            GestureDetector(
              onTap: () {
                // ⭐ 用 rootNavigator: true 让预览页盖住底部导航栏
                Navigator.of(context, rootNavigator: true).push(
                  MaterialPageRoute(
                    builder: (_) => ImagePreviewPage(imageBytes: _imageBytes!),
                  ),
                );
              },
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Hero(
                    tag: 'img2img_preview', // ← 唯一 tag
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Stack(
                        children: [
                          Image.memory(
                            _imageBytes!,
                            height: 200,
                            width: double.infinity,
                            fit: BoxFit.contain,
                          ),
                          // 右下角小图标提示「可点开放大」
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      margin: const EdgeInsets.all(0),
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Icon(
                        Icons.fullscreen,
                        color: Colors.white,
                        size: 18,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '$_originalWidth × $_originalHeight  ·  ${_imageName ?? ''}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
          ],
          OutlinedButton.icon(
            onPressed: _pickImage,
            icon: const Icon(Icons.image),
            label: Text(_imageBytes == null ? '選擇圖片' : '重新選擇'),
          ),
        ],
      ),
    );
  }

  // ── Step 2：尺寸 + prompt + 英文開關 ─────────────
  Step _step2() {
    final theme = Theme.of(context);
    return Step(
      title: const Text('設定參數'),
      isActive: _currentStep >= 1,
      content: AbsorbPointer(
        absorbing: _isGenerating,
        child: Opacity(
          opacity: _isGenerating ? 0.6 : 1.0,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 寬度滑桿
              SliderRow(
                label: '寬度',
                value: _width.clamp(128.0, 2048.0).toDouble(),
                max: 2048,
                onChanged: (v) => setState(() => _width = v),
              ),
              // 高度滑桿
              SliderRow(
                label: '高度',
                value: _height.clamp(128.0, 2048.0).toDouble(),
                max: 2048,
                onChanged: (v) => setState(() => _height = v),
              ),
              const SizedBox(height: 8),
              // ✅ 插入：圖片風格組件
              PromptTagSelector(
                title: '圖片風格',
                subTitle: "(可選，支援多選)",
                options: imageStyles,
                selectedIds: _selectedStyles,
                onSelectionChanged: (newSelection) {
                  setState(() => _selectedStyles = newSelection);
                },
              ),
              const SizedBox(height: 8),

              // ✅ 插入：畫家組件
              PromptTagSelector(
                title: '畫家',
                subTitle: "(可選，支援多選，長按以預覽)",
                options: artists,
                selectedIds: _selectedArtists,
                onSelectionChanged: (newSelection) {
                  setState(() => _selectedArtists = newSelection);
                },
              ),
              const SizedBox(height: 8),
              // ✅ 插入：常見詞語組件
              PromptTagSelector(
                title: '常見詞語',
                subTitle: "(可選，支援多選)",
                options: commonWords,
                selectedIds: _selectedCommonWords,
                onSelectionChanged: (newSelection) {
                  setState(() => _selectedCommonWords = newSelection);
                },
              ),
              const SizedBox(height: 8),
              // Prompt
              TextField(
                controller: _promptController,
                maxLines: 4,
                minLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Prompt',
                  hintText: '描述你想要的圖像…',
                  border: OutlineInputBorder(),
                ),
              ),

              // 英文開關
              // SwitchListTile(
              //   contentPadding: EdgeInsets.zero,
              //   title: const Text('Prompt 是英文'),
              //   value: _isPromptEnglish,
              //   onChanged: (v) => setState(() => _isPromptEnglish = v),
              // ),

              // 錯誤訊息
              if (_errorMessage != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    _errorMessage!,
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Step 3：結果 ───────────────────────────────
  Step _step3() {
    return Step(
      title: const Text('結果'),
      isActive: _currentStep >= 2,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_resultBytes != null) ...[
            // ClipRRect(
            //   borderRadius: BorderRadius.circular(8),
            //   child: Image.memory(_resultBytes!),
            // )
            GestureDetector(
              onTap: () {
                // ⭐ 用 rootNavigator: true 让预览页盖住底部导航栏
                Navigator.of(context, rootNavigator: true).push(
                  MaterialPageRoute(
                    builder: (_) => ImagePreviewPage(imageBytes: _resultBytes!),
                  ),
                );
              },
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Hero(
                    tag: 'img2img_preview', // ← 唯一 tag
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Stack(
                        children: [
                          Image.memory(
                            _resultBytes!,
                            height: 200,
                            width: double.infinity,
                            fit: BoxFit.contain,
                          ),
                          // 右下角小图标提示「可点开放大」
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      margin: const EdgeInsets.all(0),
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Icon(
                        Icons.fullscreen,
                        color: Colors.white,
                        size: 18,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                FilledButton.tonalIcon(
                  onPressed: () async {
                    if (_resultBytes == null) return;
                    final messenger = ScaffoldMessenger.of(context);
                    try {
                      await FileSaver.instance.saveFile(
                        name:
                            'img2img_${DateTime.now().millisecondsSinceEpoch}',
                        bytes: _resultBytes!,
                        fileExtension: 'png',
                        mimeType: MimeType.png,
                      );
                      if (!context.mounted) return;
                      messenger.showSnackBar(
                        const SnackBar(content: Text('圖片已下載！')),
                      );
                    } catch (e) {
                      if (!context.mounted) return;
                      messenger.showSnackBar(
                        SnackBar(content: Text('下載失敗: $e')),
                      );
                    }
                  },
                  style: FilledButton.styleFrom(
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  icon: const Icon(Icons.download),
                  label: const Text('下載圖片'),
                ),
                const SizedBox(height: 16),
                // ✅ 新增：分享按鈕
                FilledButton.tonalIcon(
                  onPressed: () async {
                    if (_resultBytes == null) return;
                    final messenger = ScaffoldMessenger.of(context);
                    try {
                      // 直接用內存中的 bytes 構造 XFile，無需寫入本地
                      final shareFile = XFile.fromData(
                        _resultBytes!,
                        mimeType: 'image/png',
                        name:
                            'img2img_${DateTime.now().millisecondsSinceEpoch}.png',
                      );
                      final params = ShareParams(
                        files: [shareFile],
                        text: '來看看我用 AI 生成的圖片！',
                      );
                      // 調用系統分享面板
                      final result = await SharePlus.instance.share(params);

                      // ✅ 處理分享結果（可選）
                      if (result.status == ShareResultStatus.success) {
                        debugPrint('分享成功');
                      }
                    } catch (e) {
                      if (!context.mounted) return;
                      messenger.showSnackBar(
                        SnackBar(content: Text('分享失敗: $e')),
                      );
                    }
                  },
                  style: FilledButton.styleFrom(
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  icon: const Icon(Icons.share),
                  label: const Text('分享圖片'),
                ),
                const SizedBox(height: 16),
                FilledButton.tonalIcon(
                  onPressed: (_isSaving || _isSaved) ? null : _saveToLibrary,
                  icon: _isSaving
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(_isSaved ? Icons.favorite : Icons.favorite_border),
                  label: Text(_isSaved ? '已儲存到圖庫' : '喜歡並儲存'),
                ),
              ],
            ),
          ] else
            Container(
              height: 200,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(8),
              ),
              alignment: Alignment.center,
              child: const Text('生成中或未生成'),
            ),
        ],
      ),
    );
  }
}
