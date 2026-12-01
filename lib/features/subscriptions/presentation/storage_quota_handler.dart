import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/l10n_context.dart';
import '../../../routing/route_names.dart';

enum StorageContentKind { products, content, stories }

abstract final class StorageQuotaKeys {
  static const Key dialog = Key('storage-quota-dialog');
  static const Key upgrade = Key('storage-quota-upgrade');
  static const Key manage = Key('storage-quota-manage');
}

enum _StorageQuotaChoice { upgrade, manage }

String _manageRouteName(StorageContentKind kind) => switch (kind) {
  StorageContentKind.products => RouteNames.productList,
  StorageContentKind.content => RouteNames.contentList,
  StorageContentKind.stories => RouteNames.storyList,
};

/// Shows the "storage is full" dialog. Upgrade opens the plans screen;
/// Manage content returns the user to the matching content list.
Future<void> showStorageQuotaDialog(
  BuildContext context, {
  required StorageContentKind kind,
}) async {
  final l10n = context.l10n;
  final _StorageQuotaChoice? choice = await showDialog<_StorageQuotaChoice>(
    context: context,
    builder:
        (BuildContext dialogContext) => AlertDialog(
          key: StorageQuotaKeys.dialog,
          title: Text(l10n.storageQuotaDialogTitle),
          content: Text(l10n.storageQuotaDialogBody),
          actions: <Widget>[
            TextButton(
              key: StorageQuotaKeys.manage,
              onPressed:
                  () => Navigator.of(
                    dialogContext,
                  ).pop(_StorageQuotaChoice.manage),
              child: Text(l10n.storageQuotaManageContent),
            ),
            FilledButton(
              key: StorageQuotaKeys.upgrade,
              onPressed:
                  () => Navigator.of(
                    dialogContext,
                  ).pop(_StorageQuotaChoice.upgrade),
              child: Text(l10n.storageQuotaUpgrade),
            ),
          ],
        ),
  );
  if (choice == null || !context.mounted) return;
  switch (choice) {
    case _StorageQuotaChoice.upgrade:
      GoRouter.maybeOf(context)?.pushNamed(RouteNames.subscriptionPlans);
    case _StorageQuotaChoice.manage:
      final NavigatorState navigator = Navigator.of(context);
      if (navigator.canPop()) {
        navigator.pop();
        return;
      }
      GoRouter.maybeOf(context)?.goNamed(_manageRouteName(kind));
  }
}
