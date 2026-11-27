import 'package:material_ui/material_ui.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../models/prompt_options.dart';

class PromptTagSelector extends StatelessWidget {
  final String title;
  final List<PromptOption> options;
  final Set<String> selectedIds;
  final ValueChanged<Set<String>> onSelectionChanged;

  const PromptTagSelector({
    super.key,
    required this.title,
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
              style: Theme.of(context)
                  .textTheme
                  .titleSmall
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(width: 8),
            Text(
              '(可選，支援多選)',
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: Colors.grey),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8.0,
          runSpacing: 4.0,
          children: options.map((option) {
            final isSelected = selectedIds.contains(option.id);
            
            return ChoiceChip(
              avatar: option.imageUrl != null
                  ? ClipOval(
                      child: CachedNetworkImage(
                        imageUrl: option.imageUrl!,
                        width: 24,
                        height: 24,
                        fit: BoxFit.cover,
                        placeholder: (context, url) => Container(
                          width: 24,
                          height: 24,
                          color: Colors.grey.shade300,
                          child: const Padding(
                            padding: EdgeInsets.all(6.0),
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        ),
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
                    )
                  : null,
              label: Text(option.labelZh),
              selected: isSelected,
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