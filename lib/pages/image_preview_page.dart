import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:photo_view/photo_view.dart';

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
  final Uint8List imageBytes;

  const ImagePreviewPage({super.key, required this.imageBytes});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      // 透明 AppBar + 关闭按钮（点 X 或系统返回都能退出）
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
        imageProvider: MemoryImage(imageBytes),
        backgroundDecoration: const BoxDecoration(color: Colors.black),

        // 初始缩放：contained = 整张图完整显示在屏幕内
        initialScale: PhotoViewComputedScale.contained,

        // 最小 / 最大缩放范围
        minScale: PhotoViewComputedScale.contained,
        maxScale: PhotoViewComputedScale.covered * 2.5,

        // 双指缩放手势
        scaleStateChangedCallback: (state) {},
      ),
    );
  }
}
