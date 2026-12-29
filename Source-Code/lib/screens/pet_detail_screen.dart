import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/exceptions.dart';
import '../models/pawwia_models.dart';
import '../services/pawwia_store.dart';
import '../widgets/common_widgets.dart';

class PetDetailScreen extends StatelessWidget {
  const PetDetailScreen({
    super.key,
    required this.store,
    required this.petId,
    required this.onEdit,
    required this.onReportMissing,
  });

  final PawwiaStore store;
  final String petId;
  final void Function(PetRecord pet) onEdit;
  final void Function(PetRecord pet) onReportMissing;

  Future<void> _callOwner(BuildContext context, String phone) async {
    final uri = Uri(scheme: 'tel', path: phone.replaceAll(RegExp(r'\s+'), ''));
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else if (context.mounted) {
      showAppSnack(context, 'Unable to open phone dialer on this device.', isError: true);
    }
  }

  Future<void> _changeStatus(
    BuildContext context,
    PetRecord pet,
    PetStatus newStatus,
  ) async {
    try {
      await store.updatePetStatus(petId: pet.id, status: newStatus);
      if (context.mounted) {
        showAppSnack(context, '${pet.name} marked as ${newStatus.label}.');
      }
    } on PawwiaException catch (e) {
      if (context.mounted) showAppSnack(context, e.message, isError: true);
    }
  }

  Future<void> _deletePet(BuildContext context, PetRecord pet) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete Pet Record',
      message:
          'Are you sure you want to permanently remove ${pet.name} from the directory?',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    try {
      await store.deletePet(pet.id);
      if (context.mounted) {
        showAppSnack(context, '${pet.name} was deleted.');
        Navigator.pop(context);
      }
    } on PawwiaException catch (e) {
      if (context.mounted) showAppSnack(context, e.message, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        PetRecord? pet;
        for (final item in store.pets) {
          if (item.id == petId) {
            pet = item;
            break;
          }
        }
        if (pet == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Pet Details')),
            body: const EmptyStateView(
              icon: Icons.pets_outlined,
              title: 'Pet record not found',
              message: 'This record may have been removed.',
            ),
          );
        }

        final canManage = store.canManagePet(pet);
        final bytes = store.storage.getImageBytes(pet.photoId);
        final theme = Theme.of(context);

        return Scaffold(
          appBar: AppBar(
            title: Text(pet.name),
            actions: [
              if (canManage) ...[
                IconButton(
                  key: const Key('edit_pet_button'),
                  tooltip: 'Edit',
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () => onEdit(pet!),
                ),
                IconButton(
                  key: const Key('delete_pet_button'),
                  tooltip: 'Delete',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => _deletePet(context, pet!),
                ),
              ],
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  height: 240,
                  color: theme.colorScheme.primaryContainer.withValues(alpha: 0.5),
                  child: bytes != null
                      ? Image.memory(bytes, fit: BoxFit.cover, width: double.infinity)
                      : Center(
                          child: Icon(
                            Icons.pets_rounded,
                            size: 84,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          pet.name,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${pet.species} • ${pet.breed}',
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  StatusBadge(status: pet.status),
                ],
              ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      _DetailRow(
                        icon: Icons.cake_outlined,
                        label: 'Age',
                        value: pet.age,
                      ),
                      const Divider(height: 20),
                      _DetailRow(
                        icon: Icons.wc_outlined,
                        label: 'Gender',
                        value: pet.gender.label,
                      ),
                      const Divider(height: 20),
                      _DetailRow(
                        icon: Icons.calendar_today_outlined,
                        label: 'Registered',
                        value: formatShortDate(pet.createdAt),
                      ),
                      if (pet.notes.isNotEmpty) ...[
                        const Divider(height: 20),
                        _DetailRow(
                          icon: Icons.notes_outlined,
                          label: 'Notes',
                          value: pet.notes,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Owner Information',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 10),
                      _DetailRow(
                        icon: Icons.person_outline,
                        label: 'Owner',
                        value: pet.ownerName,
                      ),
                      const SizedBox(height: 10),
                      _DetailRow(
                        icon: Icons.phone_outlined,
                        label: 'Contact',
                        value: pet.contact,
                      ),
                      const SizedBox(height: 10),
                      _DetailRow(
                        icon: Icons.location_on_outlined,
                        label: 'Address',
                        value: pet.address,
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () => _callOwner(context, pet!.contact),
                          icon: const Icon(Icons.call_outlined),
                          label: const Text('Call Owner'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (canManage) ...[
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Update Status',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final status in PetStatus.values)
                              ChoiceChip(
                                key: Key('status_chip_${status.name}'),
                                label: Text(status.label),
                                selected: pet.status == status,
                                onSelected: (selected) {
                                  if (selected && pet!.status != status) {
                                    _changeStatus(context, pet, status);
                                  }
                                },
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                if (pet.status != PetStatus.missing)
                  FilledButton.icon(
                    key: const Key('report_this_pet_missing'),
                    onPressed: () => onReportMissing(pet!),
                    icon: const Icon(Icons.warning_amber_rounded),
                    label: const Text('Report as Missing'),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFC2410C),
                      minimumSize: const Size.fromHeight(48),
                    ),
                  ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: colors.primary),
        const SizedBox(width: 10),
        SizedBox(
          width: 82,
          child: Text(
            label,
            style: TextStyle(
              color: colors.onSurfaceVariant,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}
