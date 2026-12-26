import 'package:cached_network_image/cached_network_image.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../services/image_library_service.dart';
import 'image_preview_page.dart';

import 'package:firebase_auth/firebase_auth.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _tabIndex = 0; // 0 = 我的圖庫, 1 = 公開圖庫

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: _QuickEntrySquare(
                    title: 'Text2Img',
                    subtitle: '文字生成圖片',
                    icon: Icons.text_fields,
                    color: Theme.of(context).colorScheme.primaryContainer,
                    onTap: () => context.go('/text2img'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _QuickEntrySquare(
                    title: 'Img2Img',
                    subtitle: '以圖生成圖片',
                    icon: Icons.image,
                    color: Theme.of(context).colorScheme.secondaryContainer,
                    onTap: () => context.go('/img2img'),
                  ),
                ),
              ],
            ),
          ),

          // 分頁切換
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: SegmentedButton<int>(
              segments: const [
                ButtonSegment<int>(
                  value: 0,
                  icon: Icon(Icons.photo_library_outlined),
                  label: Text('我的圖庫', softWrap: false, maxLines: 1),
                ),
                ButtonSegment<int>(
                  value: 1,
                  icon: Icon(Icons.public),
                  label: Text('公開圖庫', softWrap: false, maxLines: 1),
                ),
              ],
              selected: {_tabIndex},
              onSelectionChanged: (set) {
                setState(() => _tabIndex = set.first);
              },
            ),
          ),
          Expanded(
            // 用 IndexedStack 保留兩個分頁的滾動位置與已載入資料
            child: IndexedStack(
              index: _tabIndex,
              children: const [
                _ImageGridTab(publicOnly: false),
                _ImageGridTab(publicOnly: true),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ✅ 方形快捷按鈕元件
class _QuickEntrySquare extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _QuickEntrySquare({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1, // 正方形
      child: Material(
        color: color,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 36),
                const SizedBox(height: 8),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ImageGridTab extends StatefulWidget {
  final bool publicOnly;

  const _ImageGridTab({required this.publicOnly});

  @override
  State<_ImageGridTab> createState() => _ImageGridTabState();
}

class _ImageGridTabState extends State<_ImageGridTab> {
  static const int _pageSize = 20;

  final ScrollController _scrollController = ScrollController();
  final List<SavedImage> _items = [];
  final Set<String> _togglingIds = {};

  bool _initialLoading = true;
  bool _loadingMore = false;
  bool _hasMore = true;
  String? _error;
  int _offset = 0;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    imageLibraryVersion.addListener(_onDataChanged);
    publicFeedVersion.addListener(_onDataChanged);
    _loadFirstPage();
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    imageLibraryVersion.removeListener(_onDataChanged);
    publicFeedVersion.removeListener(_onDataChanged);
    super.dispose();
  }

  void _onDataChanged() {
    // 如果在公開分頁，且被切換公開狀態，重新載入；我的分頁則由本地上傳事件刷新
    if (!mounted) return;
    if (widget.publicOnly) {
      _loadFirstPage();
    } else {
      // 我的分頁收到上傳通知時刷新第一頁
      // 若要保留滾動位置可改成只插入新項，但簡單起見重新載入
      _loadFirstPage();
    }
  }

  void _onScroll() {
    if (_initialLoading || _loadingMore || !_hasMore) return;
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 240) {
      _loadMore();
    }
  }

  Future<void> _loadFirstPage() async {
    setState(() {
      _initialLoading = true;
      _error = null;
    });
    try {
      final result = await fetchSavedImages(
        publicOnly: widget.publicOnly,
        limit: _pageSize,
        offset: 0,
      );
      if (!mounted) return;
      setState(() {
        _items
          ..clear()
          ..addAll(result.items);
        _offset = result.items.length;
        _hasMore = result.hasMore;
        _initialLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _initialLoading = false;
      });
    }
  }

  Future<void> _loadMore() async {
    if (_loadingMore || !_hasMore) return;
    setState(() => _loadingMore = true);
    try {
      final result = await fetchSavedImages(
        publicOnly: widget.publicOnly,
        limit: _pageSize,
        offset: _offset,
      );
      if (!mounted) return;
      setState(() {
        _items.addAll(result.items);
        _offset += result.items.length;
        _hasMore = result.hasMore;
        _loadingMore = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loadingMore = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('載入更多失敗: $e')));
    }
  }

  Future<void> _togglePublic(SavedImage item) async {
    if (_togglingIds.contains(item.id)) return;
    final messenger = ScaffoldMessenger.of(context);
    final newValue = !item.isPublic;

    setState(() => _togglingIds.add(item.id));
    try {
      await toggleImagePublic(item.id, newValue);
      if (!mounted) return;

      final index = _items.indexWhere((e) => e.id == item.id);
      if (index != -1) {
        setState(() {
          _items[index] = _items[index].copyWith(isPublic: newValue);
        });
      }
      // 公開分頁需移除/加入，透過 publicFeedVersion 已通知它重載
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('切換失敗: $e')));
    } finally {
      if (mounted) {
        setState(() => _togglingIds.remove(item.id));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_initialLoading) {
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
                FilledButton(
                  onPressed: _loadFirstPage,
                  child: const Text('重試'),
                ),
              ],
            ),
          ),
        ],
      );
    }

    if (_items.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const SizedBox(height: 120),
          Center(
            child: Column(
              children: [
                const Icon(
                  Icons.photo_library_outlined,
                  size: 64,
                  color: Colors.grey,
                ),
                const SizedBox(height: 12),
                Text(
                  widget.publicOnly ? '尚無公開圖片' : '尚未儲存任何圖片',
                  style: const TextStyle(color: Colors.grey, fontSize: 16),
                ),
              ],
            ),
          ),
        ],
      );
    }

    return RefreshIndicator(
      onRefresh: _loadFirstPage,
      child: GridView.builder(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3, // ✅ 每行固定 3 張 (3 列 × N 行)
          mainAxisSpacing: 6,
          crossAxisSpacing: 6,
          childAspectRatio: 1,
        ),
        itemCount: _items.length + (_loadingMore ? 3 : 0),
        itemBuilder: (context, index) {
          if (index >= _items.length) {
            // 底部載入中的佔位
            return Container(
              decoration: BoxDecoration(
                color: Colors.grey.shade200,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Center(
                child: SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            );
          }

          final item = _items[index];
          final toggling = _togglingIds.contains(item.id);

          return GestureDetector(
            onTap: () {
              final isOwner =
                  item.userId == FirebaseAuth.instance.currentUser?.uid;

              Navigator.of(context, rootNavigator: true).push(
                MaterialPageRoute(
                  builder: (_) =>
                      ImagePreviewPage(savedImage: item, isOwner: isOwner),
                ),
              );
            },
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CachedNetworkImage(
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

                  // 只有「我的圖庫」顯示公開狀態切換開關
                  if (!widget.publicOnly)
                    Positioned(
                      top: 4,
                      right: 4,
                      child: Material(
                        color: Colors.black54,
                        shape: const CircleBorder(),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: toggling ? null : () => _togglePublic(item),
                          child: Padding(
                            padding: const EdgeInsets.all(6),
                            child: toggling
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : Icon(
                                    item.isPublic
                                        ? Icons.public
                                        : Icons.lock_outline,
                                    size: 16,
                                    color: Colors.white,
                                  ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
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
