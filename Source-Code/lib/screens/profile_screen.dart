import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../core/exceptions.dart';
import '../core/validators.dart';
import '../models/pawwia_models.dart';
import '../services/pawwia_store.dart';
import '../widgets/common_widgets.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({
    super.key,
    required this.store,
    required this.onOpenPet,
    required this.onAddPet,
  });

  final PawwiaStore store;
  final void Function(PetRecord pet) onOpenPet;
  final VoidCallback onAddPet;

  Future<void> _updatePhoto(BuildContext context, AppUser user) async {
    try {
      final newId = await store.storage.pickAndSaveImage(
        source: ImageSource.gallery,
        replacePhotoId: user.photoId,
      );
      if (newId == null) return;
      await store.updateProfile(
        name: user.name,
        phone: user.phone,
        location: user.location,
        photoId: newId,
      );
      if (context.mounted) showAppSnack(context, 'Profile photo updated.');
    } on PawwiaException catch (e) {
      if (context.mounted) showAppSnack(context, e.message, isError: true);
    }
  }

  Future<void> _showEditProfileDialog(BuildContext context, AppUser user) async {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController(text: user.name);
    final phoneCtrl = TextEditingController(text: user.phone);
    final locCtrl = TextEditingController(text: user.location);

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Edit Profile'),
        content: SingleChildScrollView(
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  key: const Key('edit_name'),
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Full Name *'),
                  validator: (v) => Validators.requiredText(v, label: 'Name'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const Key('edit_phone'),
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'Phone *'),
                  validator: Validators.phone,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const Key('edit_location'),
                  controller: locCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Community Location *',
                  ),
                  validator: (v) =>
                      Validators.requiredText(v, label: 'Location'),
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
            key: const Key('save_profile_button'),
            onPressed: () async {
              if (!(formKey.currentState?.validate() ?? false)) return;
              try {
                await store.updateProfile(
                  name: nameCtrl.text,
                  phone: phoneCtrl.text,
                  location: locCtrl.text,
                );
                if (dialogContext.mounted) Navigator.pop(dialogContext);
                if (context.mounted) showAppSnack(context, 'Profile saved.');
              } on PawwiaException catch (e) {
                if (context.mounted) {
                  showAppSnack(context, e.message, isError: true);
                }
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    nameCtrl.dispose();
    phoneCtrl.dispose();
    locCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = store.currentUser;
    if (user == null) {
      return const Scaffold(body: Center(child: Text('Not signed in')));
    }
    final myPets = store.petsForUser(user.id);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          IconButton(
            key: const Key('edit_profile_button'),
            tooltip: 'Edit Profile',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => _showEditProfileDialog(context, user),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Stack(
                    children: [
                      PhotoAvatar(
                        storage: store.storage,
                        photoId: user.photoId,
                        fallbackIcon: Icons.person_rounded,
                        size: 92,
                        borderRadius: 46,
                      ),
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: Material(
                          color: theme.colorScheme.primary,
                          shape: const CircleBorder(),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: () => _updatePhoto(context, user),
                            child: const Padding(
                              padding: EdgeInsets.all(7),
                              child: Icon(
                                Icons.camera_alt_outlined,
                                size: 16,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    user.name,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Chip(
                    avatar: Icon(
                      user.isAdmin
                          ? Icons.admin_panel_settings_outlined
                          : Icons.verified_user_outlined,
                      size: 16,
                    ),
                    label: Text(user.role.label),
                  ),
                  const SizedBox(height: 14),
                  const Divider(),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.email_outlined),
                    title: const Text('Email'),
                    subtitle: Text(user.email),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.phone_outlined),
                    title: const Text('Phone'),
                    subtitle: Text(user.phone),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.location_on_outlined),
                    title: const Text('Community Location'),
                    subtitle: Text(user.location),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          SectionHeader(
            title: 'My Pets (${myPets.length})',
            actionLabel: 'Add Pet',
            onAction: onAddPet,
          ),
          const SizedBox(height: 8),
          if (myPets.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(18),
                child: Text('You have not registered any pets yet.'),
              ),
            )
          else
            for (final pet in myPets) ...[
              Card(
                child: ListTile(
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
                  subtitle: Text('${pet.species} • ${pet.breed}'),
                  trailing: StatusBadge(status: pet.status, compact: true),
                  onTap: () => onOpenPet(pet),
                ),
              ),
              const SizedBox(height: 8),
            ],
        ],
      ),
    );
  }
}
