import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../core/exceptions.dart';
import '../core/validators.dart';
import '../models/pawwia_models.dart';
import '../services/pawwia_store.dart';
import '../widgets/common_widgets.dart';

class CommunityScreen extends StatefulWidget {
  const CommunityScreen({
    super.key,
    required this.store,
    required this.onOpenNotifications,
  });

  final PawwiaStore store;
  final VoidCallback onOpenNotifications;

  @override
  State<CommunityScreen> createState() => _CommunityScreenState();
}

class _CommunityScreenState extends State<CommunityScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = widget.store.currentUser?.isAdmin == true;
    final unread = widget.store.unreadNotificationCount;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Community Updates'),
        actions: [
          IconButton(
            tooltip: 'Notifications',
            onPressed: widget.onOpenNotifications,
            icon: Badge.count(
              isLabelVisible: unread > 0,
              count: unread,
              child: const Icon(Icons.notifications_outlined),
            ),
          ),
        ],
        bottom: TabBar(
          controller: _tabs,
          tabs: const [
            Tab(icon: Icon(Icons.campaign_outlined), text: 'Announcements'),
            Tab(icon: Icon(Icons.warning_amber_rounded), text: 'Missing Pets'),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('community_fab'),
        heroTag: 'community_action_fab',
        onPressed: () {
          if (_tabs.index == 0) {
            if (isAdmin) {
              showAnnouncementDialog(context, widget.store);
            } else {
              showMissingReportDialog(context, widget.store);
            }
          } else {
            showMissingReportDialog(context, widget.store);
          }
        },
        icon: const Icon(Icons.add),
        label: AnimatedBuilder(
          animation: _tabs,
          builder: (_, _) => Text(
            _tabs.index == 0 && isAdmin ? 'Announcement' : 'Report Missing',
          ),
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          _AnnouncementsTab(store: widget.store),
          _MissingReportsTab(store: widget.store),
        ],
      ),
    );
  }
}

class _AnnouncementsTab extends StatelessWidget {
  const _AnnouncementsTab({required this.store});

  final PawwiaStore store;

  @override
  Widget build(BuildContext context) {
    final items = store.announcements;
    final isAdmin = store.currentUser?.isAdmin == true;
    final theme = Theme.of(context);

    if (items.isEmpty) {
      return EmptyStateView(
        icon: Icons.campaign_outlined,
        title: 'No announcements yet',
        message: isAdmin
            ? 'Share neighborhood pet updates, events, or safety reminders.'
            : 'Community updates from admins will appear here.',
        actionLabel: isAdmin ? 'Post Announcement' : null,
        onAction: isAdmin ? () => showAnnouncementDialog(context, store) : null,
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final item = items[index];
        return Card(
          key: Key('announcement_${item.id}'),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (item.isPinned)
                      Padding(
                        padding: const EdgeInsets.only(right: 6, top: 2),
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
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    if (isAdmin)
                      PopupMenuButton<String>(
                        onSelected: (value) async {
                          if (value == 'edit') {
                            showAnnouncementDialog(context, store, existing: item);
                          } else if (value == 'delete') {
                            final ok = await showConfirmDialog(
                              context,
                              title: 'Delete Announcement',
                              message: 'Remove "${item.title}"?',
                              confirmLabel: 'Delete',
                              destructive: true,
                            );
                            if (ok && context.mounted) {
                              try {
                                await store.deleteAnnouncement(item.id);
                                if (context.mounted) {
                                  showAppSnack(context, 'Announcement deleted.');
                                }
                              } on PawwiaException catch (e) {
                                if (context.mounted) {
                                  showAppSnack(context, e.message, isError: true);
                                }
                              }
                            }
                          }
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(value: 'edit', child: Text('Edit')),
                          PopupMenuItem(value: 'delete', child: Text('Delete')),
                        ],
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  item.body,
                  style: theme.textTheme.bodyMedium?.copyWith(height: 1.4),
                ),
                const SizedBox(height: 10),
                Text(
                  'Posted by ${item.authorName} • ${formatShortDate(item.createdAt)}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _MissingReportsTab extends StatelessWidget {
  const _MissingReportsTab({required this.store});

  final PawwiaStore store;

  Future<void> _updateStatus(
    BuildContext context,
    MissingPetReport report,
    PetStatus status,
  ) async {
    try {
      await store.updateMissingReportStatus(reportId: report.id, status: status);
      if (context.mounted) {
        showAppSnack(context, '${report.petName} marked as ${status.label}.');
      }
    } on PawwiaException catch (e) {
      if (context.mounted) showAppSnack(context, e.message, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final reports = store.missingReports;
    final theme = Theme.of(context);

    if (reports.isEmpty) {
      return EmptyStateView(
        icon: Icons.favorite_outline,
        title: 'No missing pet reports',
        message: 'Great news! No missing pets are currently reported.',
        actionLabel: 'Report Missing Pet',
        onAction: () => showMissingReportDialog(context, store),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
      itemCount: reports.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final report = reports[index];
        final canManage = store.canManageReport(report);
        return Card(
          key: Key('report_${report.id}'),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    PhotoAvatar(
                      storage: store.storage,
                      photoId: report.photoId,
                      fallbackIcon: Icons.warning_amber_rounded,
                      size: 56,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            report.petName,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                            ),
                          ),
                          Text(
                            '${report.species} • Last seen ${formatShortDate(report.lastSeenDate)}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    StatusBadge(status: report.status, compact: true),
                  ],
                ),
                const SizedBox(height: 10),
                if (report.description.isNotEmpty) ...[
                  Text(report.description),
                  const SizedBox(height: 8),
                ],
                Row(
                  children: [
                    Icon(
                      Icons.location_on_outlined,
                      size: 16,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        report.lastSeenLocation,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(
                      Icons.phone_outlined,
                      size: 16,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 4),
                    Text('${report.contact} (${report.reporterName})'),
                  ],
                ),
                if (canManage) ...[
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (report.status != PetStatus.found)
                        OutlinedButton.icon(
                          onPressed: () =>
                              _updateStatus(context, report, PetStatus.found),
                          icon: const Icon(Icons.search_rounded, size: 16),
                          label: const Text('Mark Found'),
                        ),
                      if (report.status != PetStatus.reunited)
                        FilledButton.icon(
                          onPressed: () =>
                              _updateStatus(context, report, PetStatus.reunited),
                          icon: const Icon(Icons.favorite_outline, size: 16),
                          label: const Text('Mark Reunited'),
                        ),
                      TextButton(
                        onPressed: () async {
                          final ok = await showConfirmDialog(
                            context,
                            title: 'Delete Report',
                            message: 'Remove report for ${report.petName}?',
                            confirmLabel: 'Delete',
                            destructive: true,
                          );
                          if (ok && context.mounted) {
                            try {
                              await store.deleteMissingReport(report.id);
                              if (context.mounted) {
                                showAppSnack(context, 'Report removed.');
                              }
                            } on PawwiaException catch (e) {
                              if (context.mounted) {
                                showAppSnack(context, e.message, isError: true);
                              }
                            }
                          }
                        },
                        child: Text(
                          'Delete',
                          style: TextStyle(color: theme.colorScheme.error),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

Future<void> showAnnouncementDialog(
  BuildContext context,
  PawwiaStore store, {
  Announcement? existing,
}) async {
  final formKey = GlobalKey<FormState>();
  final titleCtrl = TextEditingController(text: existing?.title ?? '');
  final bodyCtrl = TextEditingController(text: existing?.body ?? '');
  var isPinned = existing?.isPinned ?? false;

  await showDialog<void>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (context, setDialogState) => AlertDialog(
        title: Text(
          existing == null ? 'New Announcement' : 'Edit Announcement',
        ),
        content: SingleChildScrollView(
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: 'Title *'),
                  validator: (v) => Validators.requiredText(v, label: 'Title'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: bodyCtrl,
                  maxLines: 4,
                  decoration: const InputDecoration(labelText: 'Message *'),
                  validator: (v) => Validators.requiredText(v, label: 'Message'),
                ),
                const SizedBox(height: 8),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: isPinned,
                  title: const Text('Pin to top'),
                  onChanged: (v) => setDialogState(() => isPinned = v ?? false),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              if (!(formKey.currentState?.validate() ?? false)) return;
              try {
                if (existing == null) {
                  await store.createAnnouncement(
                    title: titleCtrl.text,
                    body: bodyCtrl.text,
                    isPinned: isPinned,
                  );
                } else {
                  await store.updateAnnouncement(
                    existing.copyWith(
                      title: titleCtrl.text.trim(),
                      body: bodyCtrl.text.trim(),
                      isPinned: isPinned,
                    ),
                  );
                }
                if (dialogContext.mounted) Navigator.pop(dialogContext);
                if (context.mounted) {
                  showAppSnack(
                    context,
                    existing == null
                        ? 'Announcement posted.'
                        : 'Announcement updated.',
                  );
                }
              } on PawwiaException catch (e) {
                if (context.mounted) {
                  showAppSnack(context, e.message, isError: true);
                }
              }
            },
            child: Text(existing == null ? 'Post' : 'Save'),
          ),
        ],
      ),
    ),
  );
  titleCtrl.dispose();
  bodyCtrl.dispose();
}

Future<void> showMissingReportDialog(
  BuildContext context,
  PawwiaStore store, {
  PetRecord? fromPet,
}) async {
  final user = store.currentUser;
  final formKey = GlobalKey<FormState>();
  final nameCtrl = TextEditingController(text: fromPet?.name ?? '');
  final speciesCtrl = TextEditingController(text: fromPet?.species ?? 'Dog');
  final locationCtrl = TextEditingController(text: fromPet?.address ?? '');
  final descCtrl = TextEditingController(text: fromPet?.notes ?? '');
  final contactCtrl = TextEditingController(
    text: fromPet?.contact ?? user?.phone ?? '',
  );
  DateTime selectedDate = DateTime.now();
  String? photoId = fromPet?.photoId;

  await showDialog<void>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (context, setDialogState) => AlertDialog(
        title: const Text('Report Missing Pet'),
        content: SingleChildScrollView(
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Pet Name *'),
                  validator: (v) =>
                      Validators.requiredText(v, label: 'Pet name'),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: speciesCtrl,
                  decoration: const InputDecoration(labelText: 'Species *'),
                  validator: (v) => Validators.requiredText(v, label: 'Species'),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: locationCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Last Seen Location *',
                  ),
                  validator: (v) =>
                      Validators.requiredText(v, label: 'Last seen location'),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: contactCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Contact Number *',
                  ),
                  validator: Validators.phone,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: descCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Description / Collar / Markings',
                  ),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: selectedDate,
                      firstDate: DateTime.now().subtract(
                        const Duration(days: 365),
                      ),
                      lastDate: DateTime.now(),
                    );
                    if (picked != null) {
                      setDialogState(() => selectedDate = picked);
                    }
                  },
                  icon: const Icon(Icons.calendar_today_outlined, size: 16),
                  label: Text('Date: ${formatShortDate(selectedDate)}'),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () async {
                    try {
                      final id = await store.storage.pickAndSaveImage(
                        source: ImageSource.gallery,
                      );
                      if (id != null) {
                        setDialogState(() => photoId = id);
                      }
                    } on StorageException catch (e) {
                      if (context.mounted) {
                        showAppSnack(context, e.message, isError: true);
                      }
                    }
                  },
                  icon: const Icon(Icons.photo_outlined, size: 16),
                  label: Text(
                    photoId == null ? 'Attach Photo' : 'Photo Attached',
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              if (!(formKey.currentState?.validate() ?? false)) return;
              try {
                await store.createMissingReport(
                  petId: fromPet?.id,
                  petName: nameCtrl.text,
                  species: speciesCtrl.text,
                  description: descCtrl.text,
                  lastSeenLocation: locationCtrl.text,
                  lastSeenDate: selectedDate,
                  contact: contactCtrl.text,
                  photoId: photoId,
                );
                if (dialogContext.mounted) Navigator.pop(dialogContext);
                if (context.mounted) {
                  showAppSnack(context, 'Missing pet report posted.');
                }
              } on PawwiaException catch (e) {
                if (context.mounted) {
                  showAppSnack(context, e.message, isError: true);
                }
              }
            },
            child: const Text('Submit Alert'),
          ),
        ],
      ),
    ),
  );
  nameCtrl.dispose();
  speciesCtrl.dispose();
  locationCtrl.dispose();
  descCtrl.dispose();
  contactCtrl.dispose();
}
