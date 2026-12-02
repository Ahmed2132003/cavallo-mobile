import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/l10n_context.dart';
import '../domain/category_entity.dart';
import 'category_tree_provider.dart';

/// Result of the picker sheet: [id] is the chosen category, or `null` when
/// the user cleared the selection. A dismissed sheet returns no result at
/// all (a plain `null` from `showModalBottomSheet`), so "clear" and
/// "dismiss" can be told apart.
class CategoryPick {
  const CategoryPick(this.id);

  final int? id;
}

/// Name of the category with [id] anywhere in [tree], or `null`.
String? findCategoryName(List<CategoryNode> tree, int? id) {
  if (id == null) return null;
  for (final node in tree) {
    if (node.id == id) return node.name;
    final inChild = findCategoryName(node.children, id);
    if (inChild != null) return inChild;
  }
  return null;
}

/// Two-step category picker (root, then child) shown in a bottom sheet.
///
/// Data comes from the existing [categoryTreeProvider]; nothing is
/// hardcoded. The tree is only requested when the field is tapped, or when
/// [selectedId] is set and its name has to be shown, so screens that start
/// with no selection do not touch the network until the user opens it.
///
/// A root that has children can itself be chosen (first row of the second
/// step), because the backend accepts any category id on a business.
class CategoryPickerField extends ConsumerWidget {
  const CategoryPickerField({
    super.key,
    required this.selectedId,
    required this.onChanged,
    this.errorText,
    this.enabled = true,
  });

  final int? selectedId;
  final ValueChanged<int?> onChanged;
  final String? errorText;
  final bool enabled;

  Future<void> _open(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    final List<CategoryNode> tree;
    try {
      tree = await ref.read(categoryTreeProvider.future);
    } catch (_) {
      ref.invalidate(categoryTreeProvider);
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.searchFilterCategoriesFailed)),
      );
      return;
    }
    if (!context.mounted) return;
    final result = await showModalBottomSheet<CategoryPick>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder:
          (_) => _CategorySheet(
            key: const Key('categoryPicker_sheet'),
            tree: tree,
            selectedId: selectedId,
          ),
    );
    if (result != null) onChanged(result.id);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    String? selectedName;
    if (selectedId != null) {
      final tree = ref.watch(categoryTreeProvider);
      if (tree case AsyncData(:final value)) {
        selectedName = findCategoryName(value, selectedId);
      }
    }
    return InkWell(
      key: const Key('categoryPicker_field'),
      onTap: enabled ? () => _open(context, ref) : null,
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: context.l10n.searchFilterCategory,
          border: const OutlineInputBorder(),
          errorText: errorText,
          suffixIcon: const Icon(Icons.arrow_drop_down),
        ),
        child: Text(
          selectedName ?? '',
          key: const Key('categoryPicker_value'),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }
}

class _CategorySheet extends StatefulWidget {
  const _CategorySheet({super.key, required this.tree, this.selectedId});

  final List<CategoryNode> tree;
  final int? selectedId;

  @override
  State<_CategorySheet> createState() => _CategorySheetState();
}

class _CategorySheetState extends State<_CategorySheet> {
  CategoryNode? _root;

  @override
  void initState() {
    super.initState();
    // Re-opening with a child selected goes straight to its root's list.
    final id = widget.selectedId;
    if (id != null) {
      for (final root in widget.tree) {
        if (root.children.any((c) => c.id == id)) {
          _root = root;
          break;
        }
      }
    }
  }

  Widget _tile(CategoryNode node, {bool hasChildren = false}) {
    final isSelected = node.id == widget.selectedId;
    return ListTile(
      key: Key('categoryPicker_item_${node.id}'),
      title: Text(node.name),
      selected: isSelected,
      trailing:
          isSelected
              ? const Icon(Icons.check)
              : (hasChildren ? const Icon(Icons.chevron_right) : null),
      onTap: () {
        if (hasChildren) {
          setState(() => _root = node);
        } else {
          Navigator.of(context).pop(CategoryPick(node.id));
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final root = _root;
    final title = root?.name ?? context.l10n.searchFilterCategory;
    final rows = <Widget>[
      if (root == null)
        for (final node in widget.tree)
          _tile(node, hasChildren: node.children.isNotEmpty)
      else ...[
        // The root itself is selectable too.
        _tile(root),
        for (final child in root.children) _tile(child),
      ],
    ];
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.75,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading:
                  root == null
                      ? null
                      : IconButton(
                        key: const Key('categoryPicker_back'),
                        icon: const Icon(Icons.arrow_back),
                        onPressed: () => setState(() => _root = null),
                      ),
              title: Text(
                title,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              trailing:
                  widget.selectedId == null
                      ? null
                      : IconButton(
                        key: const Key('categoryPicker_clear'),
                        icon: const Icon(Icons.clear),
                        onPressed:
                            () => Navigator.of(
                              context,
                            ).pop(const CategoryPick(null)),
                      ),
            ),
            const Divider(height: 1),
            Flexible(child: ListView(shrinkWrap: true, children: rows)),
          ],
        ),
      ),
    );
  }
}
