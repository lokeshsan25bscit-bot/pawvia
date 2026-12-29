import 'package:material_ui/material_ui.dart';

import '../services/pawwia_store.dart';
import '../widgets/common_widgets.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key, required this.store});

  final PawwiaStore store;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final items = store.notifications;
        final unread = store.unreadNotificationCount;
        final colors = Theme.of(context).colorScheme;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Notifications'),
            actions: [
              if (unread > 0)
                TextButton(
                  key: const Key('mark_all_read_button'),
                  onPressed: () async {
                    await store.markAllNotificationsRead();
                    if (context.mounted) {
                      showAppSnack(context, 'All notifications marked as read.');
                    }
                  },
                  child: const Text('Mark all read'),
                ),
            ],
          ),
          body: items.isEmpty
              ? const EmptyStateView(
                  icon: Icons.notifications_none_rounded,
                  title: 'All caught up',
                  message:
                      'Announcements, pet status changes, and missing alerts will appear here.',
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    return Card(
                      key: Key('notification_${item.id}'),
                      color: item.isRead
                          ? null
                          : colors.primaryContainer.withValues(alpha: 0.25),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: item.isRead
                              ? colors.surfaceContainerHighest
                              : colors.primaryContainer,
                          child: Icon(
                            item.type.icon,
                            color: item.isRead
                                ? colors.onSurfaceVariant
                                : colors.primary,
                          ),
                        ),
                        title: Text(
                          item.title,
                          style: TextStyle(
                            fontWeight: item.isRead
                                ? FontWeight.w500
                                : FontWeight.w800,
                          ),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 2),
                            Text(item.message),
                            const SizedBox(height: 4),
                            Text(
                              '${item.type.label} • ${formatShortDate(item.createdAt)}',
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(color: colors.onSurfaceVariant),
                            ),
                          ],
                        ),
                        trailing: item.isRead
                            ? null
                            : Icon(
                                Icons.circle,
                                size: 10,
                                color: colors.primary,
                              ),
                        onTap: item.isRead
                            ? null
                            : () => store.markNotificationRead(item.id),
                      ),
                    );
                  },
                ),
        );
      },
    );
  }
}
