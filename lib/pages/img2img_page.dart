import 'package:material_ui/material_ui.dart';

import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:image_picker/image_picker.dart';
import 'image_preview_page.dart';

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
  bool _isPromptEnglish = true;

  // ── Step 3 data ─────────────────────────────────
  bool _isGenerating = false;
  String? _errorMessage;
  Uint8List? _resultBytes; // TODO: 由 API 回應填入

  final _picker = ImagePicker();

  @override
  void dispose() {
    _promptController.dispose();
    super.dispose();
  }

  // 滑桿最大範圍：至少 2048，原圖更大就用原圖
  double get _maxWidth =>
      (_originalWidth ?? 2048).toDouble().clamp(512, 8192).toDouble();
  double get _maxHeight =>
      (_originalHeight ?? 2048).toDouble().clamp(512, 8192).toDouble();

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
    });

    try {
      // ════════════════════════════════════════════════════
      // TODO: POST → http://localhost:8787/api/img2img
      // ════════════════════════════════════════════════════
      // 之後接 API 時，用 http / dio 的 multipart 上傳：
      //
      // final req = http.MultipartRequest(
      //   'POST', Uri.parse('http://localhost:8787/api/img2img'));
      // req.fields['width']  = _width.round().toString();
      // req.fields['height'] = _height.round().toString();
      // req.fields['prompt'] = _promptController.text;
      // req.fields['isPromptEnglish'] = _isPromptEnglish.toString();
      // req.files.add(http.MultipartFile.fromBytes(
      //   'image', _imageBytes!, filename: _imageName ?? 'image.png'));
      //
      // final res = await http.Response.fromStream(await req.send());
      // _resultBytes = res.bodyBytes;   // 假設 API 直接回圖片
      // ════════════════════════════════════════════════════

      // 目前先模擬 1 秒延遲
      await Future<void>.delayed(const Duration(seconds: 1));

      setState(() {
        _currentStep = 2;
        _isGenerating = false;
        // _resultBytes = ...;  // TODO
      });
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
      appBar: AppBar(title: const Text('Img2Img')),
      body: Stepper(
        type: StepperType.horizontal,
        currentStep: _currentStep,
        onStepContinue: null, // 用自訂按鈕（每步按鈕不同）
        onStepCancel: null,
        controlsBuilder: _buildControls,
        steps: [_step1(), _step2(), _step3()],
      ),
    );
  }

  // ── 每步自訂按鈕列 ─────────────────────────────
  Widget _buildControls(BuildContext context, ControlsDetails details) {
    switch (_currentStep) {
      // Step 1：選擇圖片 → 下一步
      case 0:
        return Padding(
          padding: const EdgeInsets.only(top: 16),
          child: Row(
            children: [
              FilledButton(
                onPressed: _imageBytes == null
                    ? null
                    : () => setState(() => _currentStep = 1),
                child: const Text('下一步'),
              ),
            ],
          ),
        );

      // Step 2：上一步 / 生成
      case 1:
        return Padding(
          padding: const EdgeInsets.only(top: 16),
          child: Row(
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
                builder: (context, value, _) {
                  final canGenerate =
                      !_isGenerating && value.text.trim().isNotEmpty;

                  return FilledButton(
                    onPressed: canGenerate ? _generate : null,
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
          padding: const EdgeInsets.only(top: 16),
          child: Row(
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
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 寬度滑桿
          _SliderRow(
            label: '寬度',
            value: _width.clamp(64.0, _maxWidth).toDouble(),
            max: _maxWidth,
            onChanged: (v) => setState(() => _width = v),
          ),
          // 高度滑桿
          _SliderRow(
            label: '高度',
            value: _height.clamp(64.0, _maxHeight).toDouble(),
            max: _maxHeight,
            onChanged: (v) => setState(() => _height = v),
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
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Prompt 是英文'),
            value: _isPromptEnglish,
            onChanged: (v) => setState(() => _isPromptEnglish = v),
          ),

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
          if (_resultBytes != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.memory(_resultBytes!),
            )
          else
            Container(
              height: 200,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(8),
              ),
              alignment: Alignment.center,
              child: const Text('// TODO: 顯示生成結果'),
            ),
        ],
      ),
    );
  }
}

// 內部小元件：左右帶標籤和數值的滑桿
class _SliderRow extends StatelessWidget {
  final String label;
  final double value;
  final double max;
  final ValueChanged<double> onChanged;

  const _SliderRow({
    required this.label,
    required this.value,
    required this.max,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        SizedBox(
          width: 48,
          child: Text(label, style: theme.textTheme.bodyMedium),
        ),
        Expanded(
          child: Slider(
            value: value,
            min: 64,
            max: max,
            divisions: ((max - 64) / 8).ceil().clamp(1, 1024),
            label: value.round().toString(),
            onChanged: onChanged,
          ),
        ),
        SizedBox(
          width: 64,
          child: Text(
            '${value.round()} px',
            textAlign: TextAlign.right,
            style: theme.textTheme.bodyMedium,
          ),
        ),
      ],
    );
  }
}
