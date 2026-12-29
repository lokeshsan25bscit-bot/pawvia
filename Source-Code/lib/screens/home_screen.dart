import 'package:material_ui/material_ui.dart';

import '../models/pawwia_models.dart';
import '../services/pawwia_store.dart';
import '../widgets/common_widgets.dart';
import '../widgets/pawwia_logo.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.store,
    required this.onOpenPet,
    required this.onAddPet,
    required this.onOpenDirectory,
    required this.onOpenCommunity,
    required this.onReportMissing,
    required this.onOpenNotifications,
    this.onOpenAdmin,
  });

  final PawwiaStore store;
  final void Function(PetRecord pet) onOpenPet;
  final VoidCallback onAddPet;
  final VoidCallback onOpenDirectory;
  final VoidCallback onOpenCommunity;
  final VoidCallback onReportMissing;
  final VoidCallback onOpenNotifications;
  final VoidCallback? onOpenAdmin;

  @override
  Widget build(BuildContext context) {
    final user = store.currentUser;
    final stats = store.stats;
    final recentPets = store.recentPets;
    final announcements = store.announcements.take(2).toList();
    final unread = store.unreadNotificationCount;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            PawwiaLogo(size: 32),
            SizedBox(width: 10),
            Text('Pawwia'),
          ],
        ),
        actions: [
          IconButton(
            key: const Key('notifications_button'),
            tooltip: 'Notifications',
            onPressed: onOpenNotifications,
            icon: Badge.count(
              isLabelVisible: unread > 0,
              count: unread,
              child: const Icon(Icons.notifications_outlined),
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {},
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            Text(
              'Hello, ${user?.name ?? 'Neighbor'}',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              user?.location ?? 'Your Local Pet Community',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            // Dashboard metrics grid
            Row(
              children: [
                Expanded(
                  child: StatCard(
                    label: 'Total Pets',
                    value: '${stats.totalPets}',
                    icon: Icons.pets_rounded,
                    color: const Color(0xFF0F766E),
                    onTap: onOpenDirectory,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: StatCard(
                    label: 'Active Records',
                    value: '${stats.activePets}',
                    icon: Icons.check_circle_outline,
                    color: const Color(0xFF15803D),
                    onTap: onOpenDirectory,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: StatCard(
                    label: 'Missing Alerts',
                    value: '${stats.missingPets}',
                    icon: Icons.warning_amber_rounded,
                    color: const Color(0xFFC2410C),
                    onTap: onOpenCommunity,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: StatCard(
                    label: 'Reunited',
                    value: '${stats.reunitedPets}',
                    icon: Icons.favorite_outline,
                    color: const Color(0xFF1D4ED8),
                    onTap: onOpenCommunity,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            const SectionHeader(title: 'Quick Actions'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                _QuickActionChip(
                  key: const Key('quick_add_pet'),
                  icon: Icons.add_circle_outline,
                  label: 'Add Pet',
                  onTap: onAddPet,
                ),
                _QuickActionChip(
                  key: const Key('quick_report_missing'),
                  icon: Icons.campaign_outlined,
                  label: 'Report Missing',
                  onTap: onReportMissing,
                ),
                _QuickActionChip(
                  key: const Key('quick_browse_directory'),
                  icon: Icons.search_rounded,
                  label: 'Browse Pets',
                  onTap: onOpenDirectory,
                ),
                if (user?.isAdmin == true && onOpenAdmin != null)
                  _QuickActionChip(
                    key: const Key('quick_admin_dashboard'),
                    icon: Icons.admin_panel_settings_outlined,
                    label: 'Admin Panel',
                    onTap: onOpenAdmin!,
                  ),
              ],
            ),
            const SizedBox(height: 20),
            SectionHeader(
              title: 'Recent Pets',
              actionLabel: 'View all',
              onAction: onOpenDirectory,
            ),
            const SizedBox(height: 6),
            if (recentPets.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('No pets registered yet. Tap Add Pet to get started.'),
                ),
              )
            else
              for (final pet in recentPets) ...[
                Card(
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    leading: PhotoAvatar(
                      storage: store.storage,
                      photoId: pet.photoId,
                      fallbackIcon: Icons.pets_rounded,
                      size: 48,
                    ),
                    title: Text(
                      pet.name,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text('${pet.species} • ${pet.breed} • ${pet.ownerName}'),
                    trailing: StatusBadge(status: pet.status, compact: true),
                    onTap: () => onOpenPet(pet),
                  ),
                ),
                const SizedBox(height: 8),
              ],
            const SizedBox(height: 12),
            SectionHeader(
              title: 'Community Announcements',
              actionLabel: 'See updates',
              onAction: onOpenCommunity,
            ),
            const SizedBox(height: 6),
            if (announcements.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('No announcements posted yet.'),
                ),
              )
            else
              for (final item in announcements) ...[
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            if (item.isPinned)
                              Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: Icon(
                                  Icons.push_pin,
                                  size: 16,
                                  color: theme.colorScheme.secondary,
                                ),
                              ),
                            Expanded(
                              child: Text(
                                item.title,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          item.body,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${item.authorName} • ${formatShortDate(item.createdAt)}',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
              ],
          ],
        ),
      ),
    );
  }
}

class _QuickActionChip extends StatelessWidget {
  const _QuickActionChip({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ActionChip(
      avatar: Icon(icon, size: 18, color: colors.primary),
      label: Text(label),
      onPressed: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
    );
  }
}
