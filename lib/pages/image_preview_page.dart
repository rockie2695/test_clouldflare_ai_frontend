import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:photo_view/photo_view.dart';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:file_saver/file_saver.dart';
import 'package:share_plus/share_plus.dart';
import 'package:http/http.dart' as http;

import '../services/image_library_service.dart';

/// 全屏图片查看器
///
/// 用法：
///   Navigator.of(context, rootNavigator: true).push(
///     MaterialPageRoute(
///       builder: (_) => ImagePreviewPage(imageBytes: bytes),
///     ),
///   );
class ImagePreviewPage extends StatefulWidget {
  /// 要显示的图片原始字节
  final Uint8List? imageBytes;
  final SavedImage? savedImage; // 圖庫開啟時傳入
  final bool isOwner; // 是否為目前登入者自己的圖片

  const ImagePreviewPage({
    super.key,
    this.imageBytes,
    this.savedImage,
    this.isOwner = false,
  }) : assert(
         imageBytes != null || savedImage != null,
         'imageBytes 與 savedImage 至少需提供一個',
       );

  @override
  State<ImagePreviewPage> createState() => _ImagePreviewPageState();
}

class _ImagePreviewPageState extends State<ImagePreviewPage> {
  bool _isSaving = false;
  bool _isSaved = false;
  bool _isTogglingPublic = false;
  late bool _isPublic;

  @override
  void initState() {
    super.initState();
    _isPublic = widget.savedImage?.isPublic ?? false;
    // 如果從生成結果進入，已經算存過嗎？這裡由使用者按了才算
    _isSaved = widget.savedImage != null;
  }

  Future<Uint8List> _resolveBytes() async {
    if (widget.imageBytes != null) return widget.imageBytes!;
    final res = await http.get(Uri.parse(widget.savedImage!.imageUrl));
    if (res.statusCode != 200) {
      throw Exception('圖片下載失敗 (${res.statusCode})');
    }
    return res.bodyBytes;
  }

  Future<void> _saveToLibrary() async {
    if (_isSaving || _isSaved) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _isSaving = true);
    try {
      final bytes = await _resolveBytes();
      await uploadImageToLibrary(
        bytes,
        filename: 'saved_${DateTime.now().millisecondsSinceEpoch}.png',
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

  Future<void> _togglePublic() async {
    final saved = widget.savedImage;
    if (saved == null || !widget.isOwner || _isTogglingPublic) return;

    final messenger = ScaffoldMessenger.of(context);
    final newValue = !_isPublic;
    setState(() => _isTogglingPublic = true);
    try {
      await toggleImagePublic(saved.id, newValue);
      if (!mounted) return;
      setState(() {
        _isPublic = newValue;
        _isTogglingPublic = false;
      });
      // 首頁「我的圖庫」也需要刷新公開圖示
      imageLibraryVersion.value++;
      messenger.showSnackBar(
        SnackBar(content: Text(newValue ? '已設為公開' : '已設為私人')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isTogglingPublic = false);
      messenger.showSnackBar(SnackBar(content: Text('切換失敗: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final ImageProvider<Object> imageProvider = widget.imageBytes != null
        ? MemoryImage(widget.imageBytes!)
        : CachedNetworkImageProvider(widget.savedImage!.imageUrl);

    final showSaveButton =
        widget.imageBytes != null ||
        (widget.savedImage != null && !widget.isOwner);
    final showVisibilitySwitch = widget.savedImage != null && widget.isOwner;

    return Scaffold(
      // 透明 AppBar + 关闭按钮（点 X 或系统返回都能退出）
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.white,
        // 👇 禁止自动生成左侧返回箭头
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.of(context).pop(),
            tooltip: "Close",
          ),
        ],
      ),
      // extendBodyBehindAppBar 让图片可以延伸到状态栏下方
      extendBodyBehindAppBar: true,
      body: PhotoView(
        imageProvider: imageProvider,
        backgroundDecoration: const BoxDecoration(color: Colors.black),

        // 初始缩放：contained = 整张图完整显示在屏幕内
        initialScale: PhotoViewComputedScale.contained,

        // 最小 / 最大缩放范围
        minScale: PhotoViewComputedScale.contained,
        maxScale: PhotoViewComputedScale.covered * 2.5,

        // 双指缩放手势
        scaleStateChangedCallback: (state) {},
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child:
              // Row(
              //   mainAxisAlignment: MainAxisAlignment.center,
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 12,
                runSpacing: 8,
                children: [
                  FilledButton.tonalIcon(
                    onPressed: () async {
                      final messenger = ScaffoldMessenger.of(context);
                      try {
                        final bytes = await _resolveBytes();
                        await FileSaver.instance.saveFile(
                          name: 'ai_${DateTime.now().millisecondsSinceEpoch}',
                          bytes: bytes,
                          fileExtension: 'png',
                          mimeType: MimeType.png,
                        );
                        messenger.showSnackBar(
                          const SnackBar(content: Text('圖片已下載！')),
                        );
                      } catch (e) {
                        messenger.showSnackBar(
                          SnackBar(content: Text('下載失敗: $e')),
                        );
                      }
                    },
                    icon: const Icon(Icons.download),
                    label: const Text('下載'),
                  ),
                  // 分享
                  // const SizedBox(width: 16),
                  FilledButton.tonalIcon(
                    onPressed: () async {
                      final messenger = ScaffoldMessenger.of(context);
                      try {
                        final bytes = await _resolveBytes();
                        final shareFile = XFile.fromData(
                          bytes,
                          mimeType: 'image/png',
                          name:
                              'ai_${DateTime.now().millisecondsSinceEpoch}.png',
                        );
                        await SharePlus.instance.share(
                          ShareParams(
                            files: [shareFile],
                            text: '來看看我用 AI 生成的圖片！',
                          ),
                        );
                      } catch (e) {
                        messenger.showSnackBar(
                          SnackBar(content: Text('分享失敗: $e')),
                        );
                      }
                    },
                    icon: const Icon(Icons.share),
                    label: const Text('分享'),
                  ),

                  // 儲存到我的圖庫
                  if (showSaveButton)
                    FilledButton.tonalIcon(
                      onPressed: (_isSaving || _isSaved)
                          ? null
                          : _saveToLibrary,
                      icon: _isSaving
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Icon(
                              _isSaved ? Icons.favorite : Icons.favorite_border,
                            ),
                      label: Text(_isSaved ? '已儲存' : '喜歡並儲存'),
                    ),

                  // 公開 / 私人切換（只有自己的圖）
                  if (showVisibilitySwitch)
                    FilledButton.tonalIcon(
                      onPressed: _isTogglingPublic ? null : _togglePublic,
                      icon: _isTogglingPublic
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Icon(_isPublic ? Icons.public : Icons.lock_outline),
                      label: Text(_isPublic ? '公開中' : '私人'),
                    ),
                ],
              ),
        ),
      ),
    );
  }
}
