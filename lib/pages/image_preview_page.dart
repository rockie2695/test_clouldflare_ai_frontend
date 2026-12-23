import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:photo_view/photo_view.dart';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:file_saver/file_saver.dart';
import 'package:share_plus/share_plus.dart';
import 'package:http/http.dart' as http;

/// 全屏图片查看器
///
/// 用法：
///   Navigator.of(context, rootNavigator: true).push(
///     MaterialPageRoute(
///       builder: (_) => ImagePreviewPage(imageBytes: bytes),
///     ),
///   );
class ImagePreviewPage extends StatelessWidget {
  /// 要显示的图片原始字节
  final Uint8List? imageBytes;
  final String? imageUrl;

  const ImagePreviewPage({super.key, this.imageBytes, this.imageUrl})
    : assert(
        imageBytes != null || imageUrl != null,
        'imageBytes 與 imageUrl 至少需提供一個',
      );

  Future<Uint8List> _resolveBytes() async {
    if (imageBytes != null) return imageBytes!;
    final res = await http.get(Uri.parse(imageUrl!));
    if (res.statusCode != 200) {
      throw Exception('圖片下載失敗 (${res.statusCode})');
    }
    return res.bodyBytes;
  }

  @override
  Widget build(BuildContext context) {
    final ImageProvider imageProvider = imageBytes != null
        ? MemoryImage(imageBytes!)
        : CachedNetworkImageProvider(imageUrl!);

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
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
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
                    messenger.showSnackBar(SnackBar(content: Text('下載失敗: $e')));
                  }
                },
                icon: const Icon(Icons.download),
                label: const Text('下載'),
              ),
              const SizedBox(width: 16),
              FilledButton.tonalIcon(
                onPressed: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  try {
                    final bytes = await _resolveBytes();
                    final shareFile = XFile.fromData(
                      bytes,
                      mimeType: 'image/png',
                      name: 'ai_${DateTime.now().millisecondsSinceEpoch}.png',
                    );
                    await SharePlus.instance.share(
                      ShareParams(files: [shareFile], text: '來看看我用 AI 生成的圖片！'),
                    );
                  } catch (e) {
                    messenger.showSnackBar(SnackBar(content: Text('分享失敗: $e')));
                  }
                },
                icon: const Icon(Icons.share),
                label: const Text('分享'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
