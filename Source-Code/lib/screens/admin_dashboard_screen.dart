import 'package:material_ui/material_ui.dart';

import '../core/exceptions.dart';
import '../models/pawwia_models.dart';
import '../services/pawwia_store.dart';
import '../widgets/common_widgets.dart';
import 'community_screen.dart';

class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({
    super.key,
    required this.store,
    required this.onOpenPet,
  });

  final PawwiaStore store;
  final void Function(PetRecord pet) onOpenPet;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final current = store.currentUser;
        if (current == null || !current.isAdmin) {
          return Scaffold(
            appBar: AppBar(title: const Text('Admin Dashboard')),
            body: const EmptyStateView(
              icon: Icons.lock_outline,
              title: 'Access Denied',
              message: 'Admin privileges are required to view this dashboard.',
            ),
          );
        }

        final stats = store.stats;
        final users = store.users;
        final pets = store.pets;
        final announcements = store.announcements;
        final reports = store.missingReports;

        return DefaultTabController(
          length: 4,
          child: Scaffold(
            appBar: AppBar(
              title: const Text('Admin Dashboard'),
              bottom: const TabBar(
                isScrollable: true,
                tabs: [
                  Tab(text: 'Overview'),
                  Tab(text: 'Pets'),
                  Tab(text: 'Users'),
                  Tab(text: 'Updates & Reports'),
                ],
              ),
            ),
            body: TabBarView(
              children: [
                // Overview Tab
                ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: StatCard(
                            label: 'Total Pets',
                            value: '${stats.totalPets}',
                            icon: Icons.pets_rounded,
                            color: const Color(0xFF0F766E),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: StatCard(
                            label: 'Community Users',
                            value: '${stats.totalUsers}',
                            icon: Icons.people_outline,
                            color: const Color(0xFF1D4ED8),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: StatCard(
                            label: 'Open Reports',
                            value: '${stats.openReports}',
                            icon: Icons.warning_amber_rounded,
                            color: const Color(0xFFC2410C),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: StatCard(
                            label: 'Announcements',
                            value: '${stats.totalAnnouncements}',
                            icon: Icons.campaign_outlined,
                            color: const Color(0xFF7C3AED),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: () => showAnnouncementDialog(context, store),
                      icon: const Icon(Icons.add),
                      label: const Text('Post Announcement'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                      ),
                    ),
                  ],
                ),
                // Pets Tab
                ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: pets.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final pet = pets[index];
                    return Card(
                      child: ListTile(
                        leading: PhotoAvatar(
                          storage: store.storage,
                          photoId: pet.photoId,
                          fallbackIcon: Icons.pets_rounded,
                          size: 46,
                        ),
                        title: Text(
                          pet.name,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          '${pet.species} • Owner: ${pet.ownerName}',
                        ),
                        trailing: StatusBadge(status: pet.status, compact: true),
                        onTap: () => onOpenPet(pet),
                      ),
                    );
                  },
                ),
                // Users Tab
                ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: users.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final u = users[index];
                    final isSelf = u.id == current.id;
                    return Card(
                      child: ListTile(
                        leading: CircleAvatar(
                          child: Icon(
                            u.isAdmin
                                ? Icons.admin_panel_settings
                                : Icons.person_outline,
                          ),
                        ),
                        title: Text(
                          '${u.name}${isSelf ? ' (You)' : ''}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text('${u.email} • ${u.role.label}'),
                        trailing: isSelf
                            ? null
                            : PopupMenuButton<String>(
                                onSelected: (action) async {
                                  try {
                                    if (action == 'toggle_role') {
                                      final next = u.isAdmin
                                          ? UserRole.member
                                          : UserRole.admin;
                                      await store.updateUserRole(
                                        userId: u.id,
                                        role: next,
                                      );
                                      if (context.mounted) {
                                        showAppSnack(
                                          context,
                                          '${u.name} is now ${next.label}.',
                                        );
                                      }
                                    } else if (action == 'delete') {
                                      final ok = await showConfirmDialog(
                                        context,
                                        title: 'Delete User',
                                        message: 'Remove ${u.name}?',
                                        confirmLabel: 'Delete',
                                        destructive: true,
                                      );
                                      if (ok) {
                                        await store.deleteUser(u.id);
                                        if (context.mounted) {
                                          showAppSnack(
                                            context,
                                            'User removed.',
                                          );
                                        }
                                      }
                                    }
                                  } on PawwiaException catch (e) {
                                    if (context.mounted) {
                                      showAppSnack(
                                        context,
                                        e.message,
                                        isError: true,
                                      );
                                    }
                                  }
                                },
                                itemBuilder: (_) => [
                                  PopupMenuItem(
                                    value: 'toggle_role',
                                    child: Text(
                                      u.isAdmin
                                          ? 'Demote to Member'
                                          : 'Promote to Admin',
                                    ),
                                  ),
                                  const PopupMenuItem(
                                    value: 'delete',
                                    child: Text('Delete User'),
                                  ),
                                ],
                              ),
                      ),
                    );
                  },
                ),
                // Announcements & Reports Tab
                ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    SectionHeader(
                      title: 'Announcements (${announcements.length})',
                      actionLabel: 'Add',
                      onAction: () => showAnnouncementDialog(context, store),
                    ),
                    const SizedBox(height: 8),
                    for (final ann in announcements) ...[
                      Card(
                        child: ListTile(
                          title: Text(
                            ann.title,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            ann.body,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () async {
                              final ok = await showConfirmDialog(
                                context,
                                title: 'Delete Announcement',
                                message: 'Delete "${ann.title}"?',
                                confirmLabel: 'Delete',
                                destructive: true,
                              );
                              if (ok) {
                                await store.deleteAnnouncement(ann.id);
                              }
                            },
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                    const SizedBox(height: 12),
                    SectionHeader(
                      title: 'Missing Reports (${reports.length})',
                    ),
                    const SizedBox(height: 8),
                    for (final rep in reports) ...[
                      Card(
                        child: ListTile(
                          title: Text(
                            '${rep.petName} (${rep.species})',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(rep.lastSeenLocation),
                          trailing: StatusBadge(
                            status: rep.status,
                            compact: true,
                          ),
                          onTap: () => _showAdminReportActions(context, rep),
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showAdminReportActions(BuildContext context, MissingPetReport report) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetCtx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.search_rounded),
              title: const Text('Mark as Found'),
              onTap: () async {
                Navigator.pop(sheetCtx);
                await store.updateMissingReportStatus(
                  reportId: report.id,
                  status: PetStatus.found,
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.favorite_outline),
              title: const Text('Mark as Reunited'),
              onTap: () async {
                Navigator.pop(sheetCtx);
                await store.updateMissingReportStatus(
                  reportId: report.id,
                  status: PetStatus.reunited,
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline),
              title: const Text('Delete Report'),
              onTap: () async {
                Navigator.pop(sheetCtx);
                await store.deleteMissingReport(report.id);
              },
            ),
          ],
        ),
      ),
    );
  }
}
