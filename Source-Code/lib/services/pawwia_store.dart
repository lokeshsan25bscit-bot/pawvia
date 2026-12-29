import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/exceptions.dart';
import '../models/pawwia_models.dart';
import 'pawwia_repository.dart';
import 'storage_service.dart';

/// Persistent community database and authorization layer for Pawwia.
/// Enforces authentication and role-based access control (Member vs Admin)
/// inside the service itself rather than relying only on UI hiding.
class PawwiaStore extends ChangeNotifier implements PawwiaRepository {
  PawwiaStore({StorageService? storage}) : storage = storage ?? StorageService();

  static const _kInitialized = 'pawwia_db_initialized_v1';
  static const _kUsers = 'pawwia_users_v1';
  static const _kPets = 'pawwia_pets_v1';
  static const _kAnnouncements = 'pawwia_announcements_v1';
  static const _kReports = 'pawwia_missing_reports_v1';
  static const _kNotifications = 'pawwia_notifications_v1';
  static const _kSettings = 'pawwia_settings_v1';
  static const _kSessionUserId = 'pawwia_session_user_id_v1';

  final StorageService storage;
  SharedPreferences? _prefs;

  final List<AppUser> _users = [];
  final List<PetRecord> _pets = [];
  final List<Announcement> _announcements = [];
  final List<MissingPetReport> _reports = [];
  final List<AppNotification> _notifications = [];
  AppSettings _settings = const AppSettings();
  String? _currentUserId;
  bool _initialized = false;
  int _idCounter = 0;

  bool get isInitialized => _initialized;
  bool get isAuthenticated => currentUser != null;

  AppUser? get currentUser {
    final id = _currentUserId;
    if (id == null) return null;
    for (final user in _users) {
      if (user.id == id) return user;
    }
    return null;
  }

  AppSettings get settings => _settings;

  List<AppUser> get users {
    _requireAdmin();
    return List.unmodifiable(_users);
  }

  /// Safe list of pets visible to community members and admins.
  List<PetRecord> get pets => List.unmodifiable(_pets);

  List<PetRecord> get recentPets {
    final copy = [..._pets]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return copy.take(5).toList(growable: false);
  }

  List<PetRecord> petsForUser(String userId) {
    return _pets.where((p) => p.ownerId == userId).toList(growable: false);
  }

  List<Announcement> get announcements {
    final copy = [..._announcements]
      ..sort((a, b) {
        if (a.isPinned != b.isPinned) return a.isPinned ? -1 : 1;
        return b.createdAt.compareTo(a.createdAt);
      });
    return List.unmodifiable(copy);
  }

  List<MissingPetReport> get missingReports {
    final copy = [..._reports]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return List.unmodifiable(copy);
  }

  List<AppNotification> get notifications {
    final copy = [..._notifications]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return List.unmodifiable(copy);
  }

  int get unreadNotificationCount =>
      _notifications.where((n) => !n.isRead).length;

  CommunityStats get stats => CommunityStats(
    totalPets: _pets.length,
    activePets: _pets.where((p) => p.status == PetStatus.active).length,
    missingPets: _pets.where((p) => p.status == PetStatus.missing).length,
    reunitedPets: _pets.where((p) => p.status == PetStatus.reunited).length,
    totalUsers: _users.length,
    totalAnnouncements: _announcements.length,
    openReports: _reports.where((r) => r.status == PetStatus.missing).length,
  );

  List<String> get availableSpecies {
    final set = <String>{'Dog', 'Cat', 'Bird', 'Rabbit'};
    for (final p in _pets) {
      if (p.species.trim().isNotEmpty) set.add(p.species.trim());
    }
    final list = set.toList()..sort();
    return list;
  }

  List<String> get availableBreeds {
    final set = <String>{};
    for (final p in _pets) {
      if (p.breed.trim().isNotEmpty) set.add(p.breed.trim());
    }
    final list = set.toList()..sort();
    return list;
  }

  bool canManagePet(PetRecord pet) {
    final user = currentUser;
    if (user == null) return false;
    return user.isAdmin || pet.ownerId == user.id;
  }

  bool canManageReport(MissingPetReport report) {
    final user = currentUser;
    if (user == null) return false;
    return user.isAdmin || report.reporterId == user.id;
  }

  List<PetRecord> queryPets({
    String search = '',
    String? species,
    String? breed,
    PetGender? gender,
    PetStatus? status,
    PetSortOption sort = PetSortOption.newest,
  }) {
    final q = search.trim().toLowerCase();
    final filtered = _pets.where((pet) {
      if (q.isNotEmpty) {
        final matchesName = pet.name.toLowerCase().contains(q);
        final matchesOwner = pet.ownerName.toLowerCase().contains(q);
        final matchesBreed = pet.breed.toLowerCase().contains(q);
        if (!matchesName && !matchesOwner && !matchesBreed) return false;
      }
      if (species != null &&
          species.isNotEmpty &&
          pet.species.toLowerCase() != species.toLowerCase()) {
        return false;
      }
      if (breed != null &&
          breed.isNotEmpty &&
          pet.breed.toLowerCase() != breed.toLowerCase()) {
        return false;
      }
      if (gender != null && pet.gender != gender) return false;
      if (status != null && pet.status != status) return false;
      return true;
    }).toList();

    switch (sort) {
      case PetSortOption.newest:
        filtered.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      case PetSortOption.oldest:
        filtered.sort((a, b) => a.createdAt.compareTo(b.createdAt));
      case PetSortOption.nameAsc:
        filtered.sort(
          (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
        );
      case PetSortOption.nameDesc:
        filtered.sort(
          (a, b) => b.name.toLowerCase().compareTo(a.name.toLowerCase()),
        );
    }
    return filtered;
  }

  @override
  Future<void> initialize() async {
    if (_initialized) return;
    _prefs = await SharedPreferences.getInstance();
    await storage.initialize(_prefs!);

    final alreadyInit = _prefs!.getBool(_kInitialized) ?? false;
    if (!alreadyInit) {
      await _seedInitialDatabase();
      await _prefs!.setBool(_kInitialized, true);
    } else {
      _loadFromPrefs();
    }

    _currentUserId = _prefs!.getString(_kSessionUserId);
    if (_currentUserId != null && currentUser == null) {
      _currentUserId = null;
      await _prefs!.remove(_kSessionUserId);
    }

    _initialized = true;
    notifyListeners();
  }

  Future<void> _seedInitialDatabase() async {
    final now = DateTime.now();
    final adminSalt = _generateSalt();
    final adminUser = AppUser(
      id: 'user_admin',
      name: 'Pawwia Admin',
      email: 'admin@pawwia.app',
      phone: '+91 90000 00001',
      location: 'Greenwood Community Center',
      role: UserRole.admin,
      passwordSalt: adminSalt,
      passwordHash: _hashPassword('admin123', adminSalt),
      createdAt: now.subtract(const Duration(days: 30)),
      updatedAt: now.subtract(const Duration(days: 30)),
    );

    final memberSalt = _generateSalt();
    final memberUser = AppUser(
      id: 'user_maya',
      name: 'Maya Patel',
      email: 'maya@pawwia.app',
      phone: '+91 98765 43210',
      location: 'Maple Street, Block B',
      role: UserRole.member,
      passwordSalt: memberSalt,
      passwordHash: _hashPassword('member123', memberSalt),
      createdAt: now.subtract(const Duration(days: 14)),
      updatedAt: now.subtract(const Duration(days: 14)),
    );

    _users
      ..clear()
      ..addAll([adminUser, memberUser]);

    _pets
      ..clear()
      ..addAll([
        PetRecord(
          id: 'pet_bruno',
          ownerId: memberUser.id,
          name: 'Bruno',
          species: 'Dog',
          breed: 'Golden Retriever',
          age: '3 years',
          gender: PetGender.male,
          ownerName: memberUser.name,
          contact: memberUser.phone,
          address: '12 Maple Street, Block B',
          status: PetStatus.active,
          notes: 'Friendly, loves tennis balls and morning park walks.',
          createdAt: now.subtract(const Duration(days: 10)),
          updatedAt: now.subtract(const Duration(days: 10)),
        ),
        PetRecord(
          id: 'pet_luna',
          ownerId: adminUser.id,
          name: 'Luna',
          species: 'Cat',
          breed: 'British Shorthair',
          age: '2 years',
          gender: PetGender.female,
          ownerName: adminUser.name,
          contact: adminUser.phone,
          address: 'Greenwood Community Center, Wing A',
          status: PetStatus.active,
          notes: 'Calm indoor cat with a teal collar and bell.',
          createdAt: now.subtract(const Duration(days: 6)),
          updatedAt: now.subtract(const Duration(days: 6)),
        ),
        PetRecord(
          id: 'pet_milo',
          ownerId: memberUser.id,
          name: 'Milo',
          species: 'Dog',
          breed: 'Beagle',
          age: '1.5 years',
          gender: PetGender.male,
          ownerName: memberUser.name,
          contact: memberUser.phone,
          address: '12 Maple Street, Block B',
          status: PetStatus.missing,
          notes: 'Last seen wearing a red harness near Oak Park.',
          createdAt: now.subtract(const Duration(days: 3)),
          updatedAt: now.subtract(const Duration(days: 1)),
        ),
      ]);

    _announcements
      ..clear()
      ..addAll([
        Announcement(
          id: 'ann_welcome',
          authorId: adminUser.id,
          authorName: adminUser.name,
          title: 'Welcome to Pawwia Community Directory',
          body:
              'Keep your pet records updated with current photos and contact numbers so neighbors can help reunite missing pets quickly.',
          isPinned: true,
          createdAt: now.subtract(const Duration(days: 12)),
          updatedAt: now.subtract(const Duration(days: 12)),
        ),
        Announcement(
          id: 'ann_vax',
          authorId: adminUser.id,
          authorName: adminUser.name,
          title: 'Free Rabies Vaccination Camp',
          body:
              'Join the neighborhood vet team this Saturday from 9:00 AM to 1:00 PM at Greenwood Community Park.',
          createdAt: now.subtract(const Duration(days: 2)),
          updatedAt: now.subtract(const Duration(days: 2)),
        ),
      ]);

    _reports
      ..clear()
      ..add(
        MissingPetReport(
          id: 'rep_milo',
          petId: 'pet_milo',
          reporterId: memberUser.id,
          reporterName: memberUser.name,
          petName: 'Milo',
          species: 'Dog',
          description:
              'Small tricolor Beagle wearing a red harness. Very gentle and responds to his name.',
          lastSeenLocation: 'Oak Park East Gate',
          lastSeenDate: now.subtract(const Duration(days: 1)),
          contact: memberUser.phone,
          status: PetStatus.missing,
          createdAt: now.subtract(const Duration(days: 1)),
          updatedAt: now.subtract(const Duration(days: 1)),
        ),
      );

    _notifications
      ..clear()
      ..addAll([
        AppNotification(
          id: 'notif_1',
          type: NotificationType.missingPet,
          title: 'Missing Pet Alert: Milo',
          message:
              'Milo (Dog) was last seen near Oak Park East Gate. Contact Maya Patel if spotted.',
          relatedId: 'rep_milo',
          createdAt: now.subtract(const Duration(days: 1)),
        ),
        AppNotification(
          id: 'notif_2',
          type: NotificationType.announcement,
          title: 'Free Rabies Vaccination Camp',
          message: 'Saturday, 9:00 AM – 1:00 PM at Greenwood Community Park.',
          relatedId: 'ann_vax',
          createdAt: now.subtract(const Duration(days: 2)),
        ),
      ]);

    await _persistAll();
  }

  void _loadFromPrefs() {
    final prefs = _prefs!;
    _users
      ..clear()
      ..addAll(_decodeList(prefs.getString(_kUsers), AppUser.fromJson));
    _pets
      ..clear()
      ..addAll(_decodeList(prefs.getString(_kPets), PetRecord.fromJson));
    _announcements
      ..clear()
      ..addAll(
        _decodeList(prefs.getString(_kAnnouncements), Announcement.fromJson),
      );
    _reports
      ..clear()
      ..addAll(
        _decodeList(prefs.getString(_kReports), MissingPetReport.fromJson),
      );
    _notifications
      ..clear()
      ..addAll(
        _decodeList(prefs.getString(_kNotifications), AppNotification.fromJson),
      );

    final settingsRaw = prefs.getString(_kSettings);
    if (settingsRaw != null && settingsRaw.isNotEmpty) {
      try {
        _settings = AppSettings.fromJson(
          jsonDecode(settingsRaw) as Map<String, dynamic>,
        );
      } catch (_) {
        _settings = const AppSettings();
      }
    }
  }

  List<T> _decodeList<T>(
    String? raw,
    T Function(Map<String, dynamic>) fromJson,
  ) {
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(fromJson)
          .toList(growable: true);
    } catch (_) {
      return [];
    }
  }

  Future<void> _persistAll() async {
    final prefs = _prefs;
    if (prefs == null) return;
    await Future.wait([
      prefs.setString(
        _kUsers,
        jsonEncode(_users.map((u) => u.toJson()).toList()),
      ),
      prefs.setString(
        _kPets,
        jsonEncode(_pets.map((p) => p.toJson()).toList()),
      ),
      prefs.setString(
        _kAnnouncements,
        jsonEncode(_announcements.map((a) => a.toJson()).toList()),
      ),
      prefs.setString(
        _kReports,
        jsonEncode(_reports.map((r) => r.toJson()).toList()),
      ),
      prefs.setString(
        _kNotifications,
        jsonEncode(_notifications.map((n) => n.toJson()).toList()),
      ),
      prefs.setString(_kSettings, jsonEncode(_settings.toJson())),
    ]);
  }

  String _nextId(String prefix) {
    _idCounter++;
    return '${prefix}_${DateTime.now().microsecondsSinceEpoch}_$_idCounter';
  }

  String _generateSalt() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    return base64UrlEncode(bytes);
  }

  String _hashPassword(String password, String salt) {
    final bytes = utf8.encode('$salt::$password');
    return sha256.convert(bytes).toString();
  }

  AppUser _requireUser() {
    final user = currentUser;
    if (user == null) {
      throw const AuthException('Please sign in to continue.');
    }
    return user;
  }

  AppUser _requireAdmin() {
    final user = _requireUser();
    if (!user.isAdmin) {
      throw const AuthorizationException(
        'Admin privileges are required for this action.',
      );
    }
    return user;
  }

  void _pushNotification({
    required NotificationType type,
    required String title,
    required String message,
    String? relatedId,
  }) {
    final enabled = switch (type) {
      NotificationType.announcement => _settings.notifyAnnouncements,
      NotificationType.petStatus => _settings.notifyPetStatus,
      NotificationType.missingPet => _settings.notifyMissingPets,
    };
    if (!enabled) return;
    _notifications.insert(
      0,
      AppNotification(
        id: _nextId('notif'),
        type: type,
        title: title,
        message: message,
        relatedId: relatedId,
        createdAt: DateTime.now(),
      ),
    );
  }

  // -------------------- AUTHENTICATION --------------------

  @override
  Future<AppUser> signUp({
    required String name,
    required String email,
    required String phone,
    required String location,
    required String password,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    if (name.trim().isEmpty || cleanEmail.isEmpty || password.length < 6) {
      throw const ValidationException(
        'Please complete all required fields correctly.',
      );
    }
    if (_users.any((u) => u.email.toLowerCase() == cleanEmail)) {
      throw const AuthException('An account with this email already exists.');
    }
    final now = DateTime.now();
    final salt = _generateSalt();
    final user = AppUser(
      id: _nextId('user'),
      name: name.trim(),
      email: cleanEmail,
      phone: phone.trim(),
      location: location.trim().isEmpty ? 'Local Community' : location.trim(),
      role: UserRole.member,
      passwordSalt: salt,
      passwordHash: _hashPassword(password, salt),
      createdAt: now,
      updatedAt: now,
    );
    _users.add(user);
    _currentUserId = user.id;
    await _prefs?.setString(_kSessionUserId, user.id);
    await _persistAll();
    notifyListeners();
    return user;
  }

  @override
  Future<AppUser> login({
    required String email,
    required String password,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    AppUser? found;
    for (final u in _users) {
      if (u.email.toLowerCase() == cleanEmail) {
        found = u;
        break;
      }
    }
    if (found == null) {
      throw const AuthException('Invalid email or password.');
    }
    final attempted = _hashPassword(password, found.passwordSalt);
    if (attempted != found.passwordHash) {
      throw const AuthException('Invalid email or password.');
    }
    _currentUserId = found.id;
    await _prefs?.setString(_kSessionUserId, found.id);
    notifyListeners();
    return found;
  }

  @override
  Future<void> logout() async {
    _currentUserId = null;
    await _prefs?.remove(_kSessionUserId);
    notifyListeners();
  }

  @override
  Future<String> requestPasswordReset(String email) async {
    final cleanEmail = email.trim().toLowerCase();
    final exists = _users.any((u) => u.email.toLowerCase() == cleanEmail);
    if (!exists) {
      throw const NotFoundException(
        'No account found with that email address.',
      );
    }
    return 'Password reset instructions have been sent to $cleanEmail.';
  }

  // -------------------- PROFILE & USERS --------------------

  @override
  Future<AppUser> updateProfile({
    required String name,
    required String phone,
    required String location,
    String? photoId,
    bool clearPhoto = false,
    bool? showContactPublicly,
    bool? showAddressPublicly,
  }) async {
    final user = _requireUser();
    if (name.trim().isEmpty) {
      throw const ValidationException('Name cannot be empty.');
    }
    final index = _users.indexWhere((u) => u.id == user.id);
    if (index == -1) throw const NotFoundException('User not found.');

    if (clearPhoto && user.photoId != null) {
      await storage.deleteImage(user.photoId);
    }

    final updated = user.copyWith(
      name: name.trim(),
      phone: phone.trim(),
      location: location.trim(),
      photoId: clearPhoto ? null : (photoId ?? user.photoId),
      showContactPublicly: showContactPublicly ?? user.showContactPublicly,
      showAddressPublicly: showAddressPublicly ?? user.showAddressPublicly,
      updatedAt: DateTime.now(),
    );
    _users[index] = updated;
    await _persistAll();
    notifyListeners();
    return updated;
  }

  @override
  Future<AppUser> updateUserRole({
    required String userId,
    required UserRole role,
  }) async {
    final admin = _requireAdmin();
    final index = _users.indexWhere((u) => u.id == userId);
    if (index == -1) throw const NotFoundException('User not found.');
    if (userId == admin.id && role != UserRole.admin) {
      throw const AuthorizationException(
        'You cannot remove your own Admin role.',
      );
    }
    final updated = _users[index].copyWith(
      role: role,
      updatedAt: DateTime.now(),
    );
    _users[index] = updated;
    await _persistAll();
    notifyListeners();
    return updated;
  }

  @override
  Future<void> deleteUser(String userId) async {
    final admin = _requireAdmin();
    if (userId == admin.id) {
      throw const AuthorizationException('You cannot delete your own account.');
    }
    final index = _users.indexWhere((u) => u.id == userId);
    if (index == -1) throw const NotFoundException('User not found.');
    final removed = _users.removeAt(index);
    if (removed.photoId != null) {
      await storage.deleteImage(removed.photoId);
    }
    await _persistAll();
    notifyListeners();
  }

  // -------------------- PETS CRUD --------------------

  @override
  Future<PetRecord> createPet({
    required String name,
    required String species,
    required String breed,
    required String age,
    required PetGender gender,
    required String ownerName,
    required String contact,
    required String address,
    required PetStatus status,
    String? photoId,
    String notes = '',
  }) async {
    final user = _requireUser();
    if (name.trim().isEmpty || species.trim().isEmpty) {
      throw const ValidationException('Pet name and species are required.');
    }
    final now = DateTime.now();
    final pet = PetRecord(
      id: _nextId('pet'),
      ownerId: user.id,
      name: name.trim(),
      species: species.trim(),
      breed: breed.trim().isEmpty ? 'Mixed' : breed.trim(),
      age: age.trim().isEmpty ? 'Unknown' : age.trim(),
      gender: gender,
      ownerName: ownerName.trim().isEmpty ? user.name : ownerName.trim(),
      contact: contact.trim().isEmpty ? user.phone : contact.trim(),
      address: address.trim().isEmpty ? user.location : address.trim(),
      photoId: photoId,
      status: status,
      notes: notes.trim(),
      createdAt: now,
      updatedAt: now,
    );
    _pets.insert(0, pet);
    _pushNotification(
      type: status == PetStatus.missing
          ? NotificationType.missingPet
          : NotificationType.petStatus,
      title: status == PetStatus.missing
          ? 'Missing Pet Alert: ${pet.name}'
          : 'New Pet Registered: ${pet.name}',
      message: '${pet.name} (${pet.species}) has been added as ${pet.status.label}.',
      relatedId: pet.id,
    );
    await _persistAll();
    notifyListeners();
    return pet;
  }

  @override
  Future<PetRecord> updatePet(PetRecord pet) async {
    final user = _requireUser();
    final index = _pets.indexWhere((p) => p.id == pet.id);
    if (index == -1) throw const NotFoundException('Pet record not found.');
    final existing = _pets[index];
    if (!user.isAdmin && existing.ownerId != user.id) {
      throw const AuthorizationException(
        'You can only edit your own pet records.',
      );
    }

    final updated = pet.copyWith(updatedAt: DateTime.now());
    _pets[index] = updated;

    if (existing.status != updated.status) {
      _pushNotification(
        type: updated.status == PetStatus.missing
            ? NotificationType.missingPet
            : NotificationType.petStatus,
        title: 'Status Updated: ${updated.name}',
        message:
            '${updated.name} changed from ${existing.status.label} to ${updated.status.label}.',
        relatedId: updated.id,
      );
    }

    await _persistAll();
    notifyListeners();
    return updated;
  }

  @override
  Future<PetRecord> updatePetStatus({
    required String petId,
    required PetStatus status,
  }) async {
    final index = _pets.indexWhere((p) => p.id == petId);
    if (index == -1) throw const NotFoundException('Pet record not found.');
    final existing = _pets[index];
    return updatePet(existing.copyWith(status: status));
  }

  @override
  Future<void> deletePet(String petId) async {
    final user = _requireUser();
    final index = _pets.indexWhere((p) => p.id == petId);
    if (index == -1) throw const NotFoundException('Pet record not found.');
    final existing = _pets[index];
    if (!user.isAdmin && existing.ownerId != user.id) {
      throw const AuthorizationException(
        'You can only delete your own pet records.',
      );
    }
    _pets.removeAt(index);
    if (existing.photoId != null) {
      await storage.deleteImage(existing.photoId);
    }
    await _persistAll();
    notifyListeners();
  }

  // -------------------- ANNOUNCEMENTS (ADMIN CRUD) --------------------

  @override
  Future<Announcement> createAnnouncement({
    required String title,
    required String body,
    bool isPinned = false,
  }) async {
    final admin = _requireAdmin();
    if (title.trim().isEmpty || body.trim().isEmpty) {
      throw const ValidationException('Title and message are required.');
    }
    final now = DateTime.now();
    final item = Announcement(
      id: _nextId('ann'),
      authorId: admin.id,
      authorName: admin.name,
      title: title.trim(),
      body: body.trim(),
      isPinned: isPinned,
      createdAt: now,
      updatedAt: now,
    );
    _announcements.insert(0, item);
    _pushNotification(
      type: NotificationType.announcement,
      title: item.title,
      message: item.body,
      relatedId: item.id,
    );
    await _persistAll();
    notifyListeners();
    return item;
  }

  @override
  Future<Announcement> updateAnnouncement(Announcement announcement) async {
    _requireAdmin();
    final index = _announcements.indexWhere((a) => a.id == announcement.id);
    if (index == -1) throw const NotFoundException('Announcement not found.');
    final updated = announcement.copyWith(updatedAt: DateTime.now());
    _announcements[index] = updated;
    await _persistAll();
    notifyListeners();
    return updated;
  }

  @override
  Future<void> deleteAnnouncement(String announcementId) async {
    _requireAdmin();
    final index = _announcements.indexWhere((a) => a.id == announcementId);
    if (index == -1) throw const NotFoundException('Announcement not found.');
    _announcements.removeAt(index);
    await _persistAll();
    notifyListeners();
  }

  // -------------------- MISSING PET REPORTS --------------------

  @override
  Future<MissingPetReport> createMissingReport({
    String? petId,
    required String petName,
    required String species,
    required String description,
    required String lastSeenLocation,
    required DateTime lastSeenDate,
    required String contact,
    String? photoId,
  }) async {
    final user = _requireUser();
    if (petName.trim().isEmpty || lastSeenLocation.trim().isEmpty) {
      throw const ValidationException(
        'Pet name and last-seen location are required.',
      );
    }
    final now = DateTime.now();
    final report = MissingPetReport(
      id: _nextId('rep'),
      petId: petId,
      reporterId: user.id,
      reporterName: user.name,
      petName: petName.trim(),
      species: species.trim().isEmpty ? 'Dog' : species.trim(),
      description: description.trim(),
      lastSeenLocation: lastSeenLocation.trim(),
      lastSeenDate: lastSeenDate,
      contact: contact.trim().isEmpty ? user.phone : contact.trim(),
      photoId: photoId,
      status: PetStatus.missing,
      createdAt: now,
      updatedAt: now,
    );
    _reports.insert(0, report);

    // Sync linked pet record status to Missing if permitted.
    if (petId != null) {
      final pIdx = _pets.indexWhere((p) => p.id == petId);
      if (pIdx != -1 && (user.isAdmin || _pets[pIdx].ownerId == user.id)) {
        _pets[pIdx] = _pets[pIdx].copyWith(
          status: PetStatus.missing,
          updatedAt: now,
        );
      }
    }

    _pushNotification(
      type: NotificationType.missingPet,
      title: 'Missing Pet Report: ${report.petName}',
      message:
          '${report.petName} (${report.species}) was last seen at ${report.lastSeenLocation}.',
      relatedId: report.id,
    );
    await _persistAll();
    notifyListeners();
    return report;
  }

  @override
  Future<MissingPetReport> updateMissingReportStatus({
    required String reportId,
    required PetStatus status,
  }) async {
    final user = _requireUser();
    if (status != PetStatus.missing &&
        status != PetStatus.found &&
        status != PetStatus.reunited) {
      throw const ValidationException(
        'Report status must be Missing, Found, or Reunited.',
      );
    }
    final index = _reports.indexWhere((r) => r.id == reportId);
    if (index == -1) throw const NotFoundException('Missing report not found.');
    final existing = _reports[index];
    if (!user.isAdmin && existing.reporterId != user.id) {
      throw const AuthorizationException(
        'You can only update reports that you submitted.',
      );
    }

    final now = DateTime.now();
    final updated = existing.copyWith(status: status, updatedAt: now);
    _reports[index] = updated;

    // Sync linked pet status if present and allowed.
    if (existing.petId != null) {
      final pIdx = _pets.indexWhere((p) => p.id == existing.petId);
      if (pIdx != -1 && (user.isAdmin || _pets[pIdx].ownerId == user.id)) {
        _pets[pIdx] = _pets[pIdx].copyWith(status: status, updatedAt: now);
      }
    }

    _pushNotification(
      type: NotificationType.missingPet,
      title: '${updated.petName} Marked ${status.label}',
      message:
          'Missing pet report for ${updated.petName} has been updated to ${status.label}.',
      relatedId: updated.id,
    );
    await _persistAll();
    notifyListeners();
    return updated;
  }

  @override
  Future<void> deleteMissingReport(String reportId) async {
    final user = _requireUser();
    final index = _reports.indexWhere((r) => r.id == reportId);
    if (index == -1) throw const NotFoundException('Missing report not found.');
    final existing = _reports[index];
    if (!user.isAdmin && existing.reporterId != user.id) {
      throw const AuthorizationException(
        'You can only delete reports that you submitted.',
      );
    }
    _reports.removeAt(index);
    if (existing.photoId != null && existing.petId == null) {
      await storage.deleteImage(existing.photoId);
    }
    await _persistAll();
    notifyListeners();
  }

  // -------------------- NOTIFICATIONS --------------------

  @override
  Future<void> markNotificationRead(String notificationId) async {
    final index = _notifications.indexWhere((n) => n.id == notificationId);
    if (index == -1) return;
    _notifications[index] = _notifications[index].copyWith(isRead: true);
    await _persistAll();
    notifyListeners();
  }

  @override
  Future<void> markAllNotificationsRead() async {
    for (var i = 0; i < _notifications.length; i++) {
      if (!_notifications[i].isRead) {
        _notifications[i] = _notifications[i].copyWith(isRead: true);
      }
    }
    await _persistAll();
    notifyListeners();
  }

  // -------------------- SETTINGS --------------------

  @override
  Future<void> updateSettings(AppSettings settings) async {
    _settings = settings;
    await _persistAll();
    notifyListeners();
  }
}
