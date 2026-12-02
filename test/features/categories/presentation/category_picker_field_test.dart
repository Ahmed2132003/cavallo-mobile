import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:social_commerce_app/features/categories/domain/category_entity.dart';
import 'package:social_commerce_app/features/categories/presentation/category_picker_field.dart';
import 'package:social_commerce_app/features/categories/presentation/category_tree_provider.dart';

const _tree = <CategoryNode>[
  CategoryNode(
    id: 1,
    name: 'Electronics',
    slug: 'electronics',
    children: [
      CategoryNode(id: 11, name: 'Mobile Phones', slug: 'mobile-phones'),
      CategoryNode(id: 12, name: 'Gaming', slug: 'gaming'),
    ],
  ),
  CategoryNode(id: 2, name: 'Other', slug: 'other'),
];

Widget _harness({
  required int? selectedId,
  required ValueChanged<int?> onChanged,
  bool failTree = false,
}) {
  return ProviderScope(
    overrides: [
      categoryTreeProvider.overrideWith((ref) async {
        if (failTree) throw Exception('boom');
        return _tree;
      }),
    ],
    child: MaterialApp(
      home: Scaffold(
        body: Center(
          child: CategoryPickerField(
            selectedId: selectedId,
            onChanged: onChanged,
          ),
        ),
      ),
    ),
  );
}

void main() {
  test('findCategoryName finds roots and children, null otherwise', () {
    expect(findCategoryName(_tree, 1), 'Electronics');
    expect(findCategoryName(_tree, 12), 'Gaming');
    expect(findCategoryName(_tree, 999), isNull);
    expect(findCategoryName(_tree, null), isNull);
  });

  testWidgets('shows the selected category name', (tester) async {
    await tester.pumpWidget(_harness(selectedId: 11, onChanged: (_) {}));
    await tester.pumpAndSettle();
    expect(find.text('Mobile Phones'), findsOneWidget);
  });

  testWidgets('two steps: root then child returns the child id', (
    tester,
  ) async {
    int? picked;
    await tester.pumpWidget(_harness(selectedId: null, onChanged: (v) => picked = v));
    await tester.tap(find.byKey(const Key('categoryPicker_field')));
    await tester.pumpAndSettle();

    expect(find.text('Electronics'), findsOneWidget);
    expect(find.text('Mobile Phones'), findsNothing);

    await tester.tap(find.byKey(const Key('categoryPicker_item_1')));
    await tester.pumpAndSettle();
    expect(find.text('Mobile Phones'), findsOneWidget);

    await tester.tap(find.byKey(const Key('categoryPicker_item_11')));
    await tester.pumpAndSettle();
    expect(picked, 11);
    expect(find.byKey(const Key('categoryPicker_sheet')), findsNothing);
  });

  testWidgets('a root without children is selected directly', (tester) async {
    int? picked;
    await tester.pumpWidget(_harness(selectedId: null, onChanged: (v) => picked = v));
    await tester.tap(find.byKey(const Key('categoryPicker_field')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('categoryPicker_item_2')));
    await tester.pumpAndSettle();
    expect(picked, 2);
  });

  testWidgets('the root of a branch can be chosen from the second step', (
    tester,
  ) async {
    int? picked;
    await tester.pumpWidget(_harness(selectedId: null, onChanged: (v) => picked = v));
    await tester.tap(find.byKey(const Key('categoryPicker_field')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('categoryPicker_item_1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('categoryPicker_item_1')));
    await tester.pumpAndSettle();
    expect(picked, 1);
  });

  testWidgets('back returns to the root list', (tester) async {
    await tester.pumpWidget(_harness(selectedId: null, onChanged: (_) {}));
    await tester.tap(find.byKey(const Key('categoryPicker_field')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('categoryPicker_item_1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('categoryPicker_back')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('categoryPicker_item_2')), findsOneWidget);
  });

  testWidgets('clear reports null; dismissing reports nothing', (tester) async {
    final calls = <int?>[];
    await tester.pumpWidget(_harness(selectedId: 11, onChanged: calls.add));
    await tester.pumpAndSettle();

    // Dismiss: tap outside the sheet.
    await tester.tap(find.byKey(const Key('categoryPicker_field')));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(calls, isEmpty);

    await tester.tap(find.byKey(const Key('categoryPicker_field')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('categoryPicker_clear')));
    await tester.pumpAndSettle();
    expect(calls, [null]);
  });

  testWidgets('a failed tree load shows a snackbar and opens no sheet', (
    tester,
  ) async {
    await tester.pumpWidget(
      _harness(selectedId: null, onChanged: (_) {}, failTree: true),
    );
    await tester.tap(find.byKey(const Key('categoryPicker_field')));
    await tester.pumpAndSettle();
    expect(find.text('Could not load categories.'), findsOneWidget);
    expect(find.byKey(const Key('categoryPicker_sheet')), findsNothing);
  });
}
