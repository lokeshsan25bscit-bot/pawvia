import 'package:material_ui/material_ui.dart';

import '../models/pawwia_models.dart';
import '../services/pawwia_store.dart';
import '../widgets/common_widgets.dart';

class PetDirectoryScreen extends StatefulWidget {
  const PetDirectoryScreen({
    super.key,
    required this.store,
    required this.onOpenPet,
    required this.onAddPet,
  });

  final PawwiaStore store;
  final void Function(PetRecord pet) onOpenPet;
  final VoidCallback onAddPet;

  @override
  State<PetDirectoryScreen> createState() => _PetDirectoryScreenState();
}

class _PetDirectoryScreenState extends State<PetDirectoryScreen> {
  final _search = TextEditingController();
  String _query = '';
  String? _species;
  String? _breed;
  PetGender? _gender;
  PetStatus? _status;
  PetSortOption _sort = PetSortOption.newest;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool get _hasFilters =>
      _species != null || _breed != null || _gender != null || _status != null;

  void _clearFilters() {
    setState(() {
      _species = null;
      _breed = null;
      _gender = null;
      _status = null;
    });
  }

  void _openFilterSheet() {
    String? tempSpecies = _species;
    String? tempBreed = _breed;
    PetGender? tempGender = _gender;
    PetStatus? tempStatus = _status;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) {
          final speciesList = widget.store.availableSpecies;
          final breedList = widget.store.availableBreeds;
          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Filter Pets',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String?>(
                    initialValue: tempSpecies,
                    decoration: const InputDecoration(labelText: 'Species'),
                    items: [
                      const DropdownMenuItem(value: null, child: Text('All Species')),
                      for (final s in speciesList)
                        DropdownMenuItem(value: s, child: Text(s)),
                    ],
                    onChanged: (v) => setSheetState(() => tempSpecies = v),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String?>(
                    initialValue: tempBreed,
                    decoration: const InputDecoration(labelText: 'Breed'),
                    items: [
                      const DropdownMenuItem(value: null, child: Text('All Breeds')),
                      for (final b in breedList)
                        DropdownMenuItem(value: b, child: Text(b)),
                    ],
                    onChanged: (v) => setSheetState(() => tempBreed = v),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<PetGender?>(
                    initialValue: tempGender,
                    decoration: const InputDecoration(labelText: 'Gender'),
                    items: [
                      const DropdownMenuItem(value: null, child: Text('All Genders')),
                      for (final g in PetGender.values)
                        DropdownMenuItem(value: g, child: Text(g.label)),
                    ],
                    onChanged: (v) => setSheetState(() => tempGender = v),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<PetStatus?>(
                    initialValue: tempStatus,
                    decoration: const InputDecoration(labelText: 'Status'),
                    items: [
                      const DropdownMenuItem(value: null, child: Text('All Statuses')),
                      for (final st in PetStatus.values)
                        DropdownMenuItem(value: st, child: Text(st.label)),
                    ],
                    onChanged: (v) => setSheetState(() => tempStatus = v),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {
                            setSheetState(() {
                              tempSpecies = null;
                              tempBreed = null;
                              tempGender = null;
                              tempStatus = null;
                            });
                          },
                          child: const Text('Reset'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton(
                          onPressed: () {
                            setState(() {
                              _species = tempSpecies;
                              _breed = tempBreed;
                              _gender = tempGender;
                              _status = tempStatus;
                            });
                            Navigator.pop(sheetContext);
                          },
                          child: const Text('Apply'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final results = widget.store.queryPets(
      search: _query,
      species: _species,
      breed: _breed,
      gender: _gender,
      status: _status,
      sort: _sort,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pet Directory'),
        actions: [
          PopupMenuButton<PetSortOption>(
            tooltip: 'Sort',
            icon: const Icon(Icons.sort_rounded),
            initialValue: _sort,
            onSelected: (v) => setState(() => _sort = v),
            itemBuilder: (_) => [
              for (final opt in PetSortOption.values)
                PopupMenuItem(
                  value: opt,
                  child: Row(
                    children: [
                      if (_sort == opt)
                        const Icon(Icons.check, size: 18)
                      else
                        const SizedBox(width: 18),
                      const SizedBox(width: 8),
                      Text(opt.label),
                    ],
                  ),
                ),
            ],
          ),
          IconButton(
            key: const Key('filter_pets_button'),
            tooltip: 'Filter',
            onPressed: _openFilterSheet,
            icon: Badge(
              isLabelVisible: _hasFilters,
              child: const Icon(Icons.filter_list_rounded),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('add_pet_fab'),
        heroTag: 'directory_add_pet_fab',
        onPressed: widget.onAddPet,
        icon: const Icon(Icons.add),
        label: const Text('Add Pet'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              key: const Key('directory_search_field'),
              controller: _search,
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: 'Search by pet or owner name...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _search.clear();
                          setState(() => _query = '');
                        },
                      )
                    : null,
              ),
            ),
          ),
          if (_hasFilters)
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  if (_species != null)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: InputChip(
                        label: Text('Species: $_species'),
                        onDeleted: () => setState(() => _species = null),
                      ),
                    ),
                  if (_breed != null)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: InputChip(
                        label: Text('Breed: $_breed'),
                        onDeleted: () => setState(() => _breed = null),
                      ),
                    ),
                  if (_gender != null)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: InputChip(
                        label: Text(_gender!.label),
                        onDeleted: () => setState(() => _gender = null),
                      ),
                    ),
                  if (_status != null)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: InputChip(
                        label: Text(_status!.label),
                        onDeleted: () => setState(() => _status = null),
                      ),
                    ),
                  TextButton(
                    onPressed: _clearFilters,
                    child: const Text('Clear all'),
                  ),
                ],
              ),
            ),
          Expanded(
            child: results.isEmpty
                ? EmptyStateView(
                    icon: Icons.pets_outlined,
                    title: 'No pets found',
                    message: _hasFilters || _query.isNotEmpty
                        ? 'Try adjusting your search or filter criteria.'
                        : 'Add your first pet to start the directory.',
                    actionLabel: _hasFilters || _query.isNotEmpty
                        ? 'Clear Filters'
                        : 'Add Pet',
                    onAction: _hasFilters || _query.isNotEmpty
                        ? () {
                            _search.clear();
                            setState(() {
                              _query = '';
                              _clearFilters();
                            });
                          }
                        : widget.onAddPet,
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                    itemCount: results.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final pet = results[index];
                      return Card(
                        key: Key('pet_card_${pet.id}'),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () => widget.onOpenPet(pet),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Row(
                              children: [
                                PhotoAvatar(
                                  storage: widget.store.storage,
                                  photoId: pet.photoId,
                                  fallbackIcon: Icons.pets_rounded,
                                  size: 68,
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              pet.name,
                                              style: const TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.w800,
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          StatusBadge(
                                            status: pet.status,
                                            compact: true,
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${pet.species} • ${pet.breed}',
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodyMedium
                                            ?.copyWith(
                                              fontWeight: FontWeight.w500,
                                            ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${pet.age} • ${pet.gender.label} • Owner: ${pet.ownerName}',
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall
                                            ?.copyWith(
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .onSurfaceVariant,
                                            ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
