import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../services/image_library_service.dart';
import 'image_preview_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<SavedImage> _images = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    imageLibraryVersion.addListener(_onLibraryChanged);
    _loadImages();
  }

  void _onLibraryChanged() {
    if (mounted) _loadImages();
  }

  Future<void> _loadImages() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final images = await fetchSavedImages();
      if (!mounted) return;
      setState(() {
        _images = images;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: RefreshIndicator(onRefresh: _loadImages, child: _buildBody()),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const SizedBox(height: 80),
          Center(
            child: Column(
              children: [
                Text('載入失敗: $_error', textAlign: TextAlign.center),
                const SizedBox(height: 12),
                FilledButton(onPressed: _loadImages, child: const Text('重試')),
              ],
            ),
          ),
        ],
      );
    }

    if (_images.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: const [
          SizedBox(height: 120),
          Center(
            child: Column(
              children: [
                Icon(
                  Icons.photo_library_outlined,
                  size: 64,
                  color: Colors.grey,
                ),
                SizedBox(height: 12),
                Text(
                  '尚未儲存任何圖片',
                  style: TextStyle(color: Colors.grey, fontSize: 16),
                ),
              ],
            ),
          ),
        ],
      );
    }

    return GridView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(12),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 220,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 1,
      ),
      itemCount: _images.length,
      itemBuilder: (context, index) {
        final item = _images[index];
        return GestureDetector(
          onTap: () {
            Navigator.of(context, rootNavigator: true).push(
              MaterialPageRoute(
                builder: (_) => ImagePreviewPage(imageUrl: item.imageUrl),
              ),
            );
          },
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: CachedNetworkImage(
              imageUrl: item.imageUrl,
              fit: BoxFit.cover,
              placeholder: (context, url) => Container(
                color: Colors.grey.shade200,
                child: const Center(
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
              errorWidget: (context, url, error) => Container(
                color: Colors.grey.shade200,
                child: const Icon(Icons.broken_image, color: Colors.grey),
              ),
            ),
          ),
        );
      },
    );
  }
}

// @override
// Widget build(BuildContext context) {
//   // 每個頁面自己包 Scaffold。
//   // 注意：HomeShell 也有 Scaffold，但那是「外殼」，
//   // 內層頁面的 AppBar / body 要自己的 Scaffold 才對。
//   // 兩層 Scaffold 是正常且推薦的做法。
//   return Scaffold(
//     // appBar: AppBar(title: const Text('首頁')),
//     body: Center(
//       child: Column(
//         mainAxisAlignment: MainAxisAlignment.center,
//         children: [
//           const Text('Home'),
//           // const SizedBox(height: 16),
//           // FilledButton(
//           //   // context.push：把新頁面「疊加」到當前 branch 的棧上。
//           //   // 因為 /home/detail/:id 沒有標 parentNavigatorKey，
//           //   // 所以它進入的是「首頁 branch 自己的 Navigator」，
//           //   // 底部導航欄會保留 → 這正是我們要的效果。
//           //   //
//           //   // 對比 context.go：go 是「替換」當前棧頂（常用於 tab 切換、deep link），
//           //   // push 才是「疊加」。
//           //   onPressed: () => context.push('/home/detail/42'),
//           //   child: const Text('打開商品 42'),
//           // ),
//           Padding(
//             padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
//             child: SizedBox(
//               width: double.infinity,
//               height: 50,
//               child: FilledButton(
//                 style: FilledButton.styleFrom(
//                   backgroundColor: Colors.blue,
//                   shape: RoundedRectangleBorder(
//                     borderRadius: BorderRadius.circular(8),
//                   ),
//                 ),
//                 onPressed: () => context.go('/text2img'),
//                 child: const Text('Txt2Img'),
//               ),
//             ),
//           ),

//           Padding(
//             padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
//             child: SizedBox(
//               width: double.infinity,
//               height: 50,
//               child: FilledButton(
//                 style: FilledButton.styleFrom(
//                   backgroundColor: Colors.blue,
//                   shape: RoundedRectangleBorder(
//                     borderRadius: BorderRadius.circular(8),
//                   ),
//                 ),
//                 onPressed: () => context.go('/img2img'),
//                 child: const Text('Img2Img'),
//               ),
//             ),
//           ),
//         ],
//       ),
//     ),
//   );
// }
// }
