import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../core/exceptions.dart';
import '../core/validators.dart';
import '../models/pawwia_models.dart';
import '../services/pawwia_store.dart';
import '../widgets/common_widgets.dart';

class PetFormScreen extends StatefulWidget {
  const PetFormScreen({
    super.key,
    required this.store,
    this.existingPet,
  });

  final PawwiaStore store;
  final PetRecord? existingPet;

  bool get isEditing => existingPet != null;

  @override
  State<PetFormScreen> createState() => _PetFormScreenState();
}

class _PetFormScreenState extends State<PetFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _species;
  late final TextEditingController _breed;
  late final TextEditingController _age;
  late final TextEditingController _ownerName;
  late final TextEditingController _contact;
  late final TextEditingController _address;
  late final TextEditingController _notes;

  late PetGender _gender;
  late PetStatus _status;
  String? _photoId;
  bool _saving = false;
  bool _uploadingPhoto = false;

  @override
  void initState() {
    super.initState();
    final pet = widget.existingPet;
    final user = widget.store.currentUser;
    _name = TextEditingController(text: pet?.name ?? '');
    _species = TextEditingController(text: pet?.species ?? 'Dog');
    _breed = TextEditingController(text: pet?.breed ?? '');
    _age = TextEditingController(text: pet?.age ?? '');
    _ownerName = TextEditingController(text: pet?.ownerName ?? user?.name ?? '');
    _contact = TextEditingController(text: pet?.contact ?? user?.phone ?? '');
    _address = TextEditingController(
      text: pet?.address ?? user?.location ?? '',
    );
    _notes = TextEditingController(text: pet?.notes ?? '');
    _gender = pet?.gender ?? PetGender.male;
    _status = pet?.status ?? PetStatus.active;
    _photoId = pet?.photoId;
  }

  @override
  void dispose() {
    _name.dispose();
    _species.dispose();
    _breed.dispose();
    _age.dispose();
    _ownerName.dispose();
    _contact.dispose();
    _address.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto(ImageSource source) async {
    setState(() => _uploadingPhoto = true);
    try {
      final id = await widget.store.storage.pickAndSaveImage(
        source: source,
        replacePhotoId: _photoId,
      );
      if (id != null && mounted) {
        setState(() => _photoId = id);
        showAppSnack(context, 'Pet photo updated.');
      }
    } on StorageException catch (e) {
      if (mounted) showAppSnack(context, e.message, isError: true);
    } finally {
      if (mounted) setState(() => _uploadingPhoto = false);
    }
  }

  Future<void> _removePhoto() async {
    final current = _photoId;
    if (current == null) return;
    await widget.store.storage.deleteImage(current);
    if (mounted) {
      setState(() => _photoId = null);
      showAppSnack(context, 'Pet photo removed.');
    }
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    try {
      if (widget.isEditing) {
        await widget.store.updatePet(
          widget.existingPet!.copyWith(
            name: _name.text.trim(),
            species: _species.text.trim(),
            breed: _breed.text.trim(),
            age: _age.text.trim(),
            gender: _gender,
            ownerName: _ownerName.text.trim(),
            contact: _contact.text.trim(),
            address: _address.text.trim(),
            status: _status,
            photoId: _photoId,
            notes: _notes.text.trim(),
          ),
        );
        if (mounted) {
          showAppSnack(context, 'Pet record updated.');
          Navigator.pop(context, true);
        }
      } else {
        await widget.store.createPet(
          name: _name.text.trim(),
          species: _species.text.trim(),
          breed: _breed.text.trim(),
          age: _age.text.trim(),
          gender: _gender,
          ownerName: _ownerName.text.trim(),
          contact: _contact.text.trim(),
          address: _address.text.trim(),
          status: _status,
          photoId: _photoId,
          notes: _notes.text.trim(),
        );
        if (mounted) {
          showAppSnack(context, 'Pet added to directory!');
          Navigator.pop(context, true);
        }
      }
    } on PawwiaException catch (e) {
      if (mounted) showAppSnack(context, e.message, isError: true);
    } catch (_) {
      if (mounted) {
        showAppSnack(context, 'Failed to save pet record.', isError: true);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bytes = widget.store.storage.getImageBytes(_photoId);
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEditing ? 'Edit Pet' : 'Add Pet'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Photo upload / preview / replace / delete
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        height: 170,
                        width: double.infinity,
                        color: colors.primaryContainer.withValues(alpha: 0.45),
                        child: _uploadingPhoto
                            ? const Center(child: CircularProgressIndicator())
                            : bytes != null
                                ? Image.memory(bytes, fit: BoxFit.cover)
                                : Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.add_a_photo_outlined,
                                        size: 40,
                                        color: colors.primary,
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        'Add a pet photo (optional)',
                                        style: TextStyle(color: colors.onSurfaceVariant),
                                      ),
                                    ],
                                  ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      alignment: WrapAlignment.center,
                      children: [
                        OutlinedButton.icon(
                          onPressed: _uploadingPhoto
                              ? null
                              : () => _pickPhoto(ImageSource.gallery),
                          icon: const Icon(Icons.photo_library_outlined, size: 18),
                          label: Text(_photoId == null ? 'Gallery' : 'Replace'),
                        ),
                        OutlinedButton.icon(
                          onPressed: _uploadingPhoto
                              ? null
                              : () => _pickPhoto(ImageSource.camera),
                          icon: const Icon(Icons.camera_alt_outlined, size: 18),
                          label: const Text('Camera'),
                        ),
                        if (_photoId != null)
                          TextButton.icon(
                            onPressed: _uploadingPhoto ? null : _removePhoto,
                            icon: Icon(Icons.delete_outline, color: colors.error),
                            label: Text(
                              'Remove',
                              style: TextStyle(color: colors.error),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              key: const Key('pet_name_field'),
              controller: _name,
              decoration: const InputDecoration(
                labelText: 'Pet Name *',
                prefixIcon: Icon(Icons.pets_outlined),
              ),
              validator: (v) => Validators.requiredText(v, label: 'Pet name'),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    key: const Key('pet_species_field'),
                    controller: _species,
                    decoration: const InputDecoration(labelText: 'Species *'),
                    validator: (v) => Validators.requiredText(v, label: 'Species'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    key: const Key('pet_breed_field'),
                    controller: _breed,
                    decoration: const InputDecoration(labelText: 'Breed'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    key: const Key('pet_age_field'),
                    controller: _age,
                    decoration: const InputDecoration(
                      labelText: 'Age *',
                      hintText: 'e.g. 2 years',
                    ),
                    validator: Validators.age,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<PetGender>(
                    initialValue: _gender,
                    decoration: const InputDecoration(labelText: 'Gender'),
                    items: [
                      for (final g in PetGender.values)
                        DropdownMenuItem(value: g, child: Text(g.label)),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => _gender = v);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<PetStatus>(
              key: const Key('pet_status_field'),
              initialValue: _status,
              decoration: const InputDecoration(labelText: 'Status'),
              items: [
                for (final s in PetStatus.values)
                  DropdownMenuItem(value: s, child: Text(s.label)),
              ],
              onChanged: (v) {
                if (v != null) setState(() => _status = v);
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const Key('pet_owner_field'),
              controller: _ownerName,
              decoration: const InputDecoration(
                labelText: 'Owner Name *',
                prefixIcon: Icon(Icons.person_outline),
              ),
              validator: (v) => Validators.requiredText(v, label: 'Owner name'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const Key('pet_contact_field'),
              controller: _contact,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Contact Number *',
                prefixIcon: Icon(Icons.phone_outlined),
              ),
              validator: Validators.phone,
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const Key('pet_address_field'),
              controller: _address,
              decoration: const InputDecoration(
                labelText: 'Address / Neighborhood *',
                prefixIcon: Icon(Icons.location_on_outlined),
              ),
              validator: (v) => Validators.requiredText(v, label: 'Address'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _notes,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Notes (markings, collar, temperament)',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 22),
            FilledButton(
              key: const Key('save_pet_button'),
              onPressed: _saving ? null : _save,
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
              ),
              child: _saving
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(widget.isEditing ? 'Save Changes' : 'Register Pet'),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
