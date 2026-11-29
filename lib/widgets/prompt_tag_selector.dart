import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../models/prompt_options.dart';

class PromptTagSelector extends StatelessWidget {
  final String title;
  final String subTitle;
  final List<PromptOption> options;
  final Set<String> selectedIds;
  final ValueChanged<Set<String>> onSelectionChanged;

  const PromptTagSelector({
    super.key,
    required this.title,
    required this.subTitle,
    required this.options,
    required this.selectedIds,
    required this.onSelectionChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              title,
              style: Theme.of(
                context,
              ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(width: 8),
            Text(
              subTitle,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: Colors.grey),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8.0,
          runSpacing: 4.0,
          children: options.map((option) {
            return _OptionChip(
              option: option,
              isSelected: selectedIds.contains(option.id),
              onSelected: (bool selected) {
                final newSelectedIds = Set<String>.from(selectedIds);
                if (selected) {
                  newSelectedIds.add(option.id);
                } else {
                  newSelectedIds.remove(option.id);
                }
                onSelectionChanged(newSelectedIds);
              },
            );
          }).toList(),
        ),
      ],
    );
  }
}

// ── 内部组件：带悬浮/长按预览的 ChoiceChip ──
class _OptionChip extends StatefulWidget {
  final PromptOption option;
  final bool isSelected;
  final ValueChanged<bool> onSelected;

  const _OptionChip({
    required this.option,
    required this.isSelected,
    required this.onSelected,
  });

  @override
  State<_OptionChip> createState() => _OptionChipState();
}

class _OptionChipState extends State<_OptionChip> {
  OverlayEntry? _overlayEntry;
  Timer? _hoverTimer;
  final LayerLink _layerLink = LayerLink();

  // 显示悬浮大图
  void _showPreview() {
    if (widget.option.imageUrl == null) return;

    _overlayEntry = OverlayEntry(
      builder: (context) {
        return Positioned(
          // ✅ 必须指定 left 和 top，否则 Overlay 会按子组件原始大小布局
          left: 0,
          top: 0,
          child: CompositedTransformFollower(
            link: _layerLink,
            showWhenUnlinked: false,
            offset: const Offset(-80, -210),
            child: IgnorePointer(
              child: Container(
                // ✅ 使用 Container 强制定死大小，并强制裁剪溢出部分
                width: 200,
                height: 200,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: Colors.grey.shade200,
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.2),
                      blurRadius: 8,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: CachedNetworkImage(
                  imageUrl: widget.option.imageUrl!,
                  fit: BoxFit.cover,
                  // 🌟 核心修复：使用 imageBuilder 替代直接渲染
                  // 将图片作为 BoxDecoration 的底图绘制在 200x200 的区域内
                  imageBuilder: (context, imageProvider) => Container(
                    decoration: BoxDecoration(
                      image: DecorationImage(
                        image: imageProvider,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  placeholder: (context, url) => const Center(
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  errorWidget: (context, url, error) =>
                      const Icon(Icons.broken_image, color: Colors.grey),
                ),
              ),
            ),
          ),
        );
      },
    );
    Overlay.of(context).insert(_overlayEntry!);
  }

  // 隐藏悬浮大图
  void _hidePreview() {
    _overlayEntry?.remove();
    _overlayEntry = null;
  }

  @override
  void dispose() {
    _hoverTimer?.cancel();
    _hidePreview();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hasImage = widget.option.imageUrl != null;

    return CompositedTransformTarget(
      link: _layerLink,
      child: MouseRegion(
        // 电脑端：鼠标移入
        onEnter: (event) {
          if (!hasImage) return;
          // 延迟 300ms 触发，防止鼠标快速划过时疯狂弹图
          _hoverTimer = Timer(const Duration(milliseconds: 300), () {
            if (mounted && _overlayEntry == null) {
              _showPreview();
            }
          });
        },
        // 电脑端：鼠标移出
        onExit: (event) {
          if (!hasImage) return;
          _hoverTimer?.cancel();
          _hidePreview();
        },
        child: GestureDetector(
          // 手机端：长按弹出全屏大图
          onLongPress: hasImage
              ? () {
                  showDialog(
                    context: context,
                    builder: (context) => Dialog(
                      backgroundColor: Colors.transparent,
                      insetPadding: const EdgeInsets.all(16),
                      child: GestureDetector(
                        onTap: () => Navigator.of(context).pop(), // 点击任意处关闭
                        child: Hero(
                          tag: 'preview_${widget.option.id}',
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: CachedNetworkImage(
                              imageUrl: widget.option.imageUrl!,
                              fit: BoxFit.contain,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }
              : null,
          child: ChoiceChip(
            avatar: hasImage
                ? ClipOval(
                    child: Hero(
                      tag: 'preview_${widget.option.id}',
                      child: CachedNetworkImage(
                        imageUrl: widget.option.imageUrl!,
                        width: 24,
                        height: 24,
                        fit: BoxFit.cover,
                        errorWidget: (context, url, error) => Container(
                          width: 24,
                          height: 24,
                          color: Colors.grey.shade300,
                          child: const Icon(
                            Icons.broken_image,
                            size: 16,
                            color: Colors.grey,
                          ),
                        ),
                      ),
                    ),
                  )
                : null,
            label: Text(widget.option.labelZh),
            selected: widget.isSelected,
            onSelected: widget.onSelected,
          ),
        ),
      ),
    );
  }
}
