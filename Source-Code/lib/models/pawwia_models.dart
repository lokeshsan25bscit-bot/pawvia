import 'package:material_ui/material_ui.dart';

enum UserRole {
  member('Member'),
  admin('Admin');

  const UserRole(this.label);
  final String label;

  static UserRole fromName(String? value) =>
      value == 'admin' ? UserRole.admin : UserRole.member;
}

enum PetStatus {
  active('Active'),
  missing('Missing'),
  found('Found'),
  inactive('Inactive'),
  reunited('Reunited');

  const PetStatus(this.label);
  final String label;

  Color get color => switch (this) {
    PetStatus.active => const Color(0xFF0F766E),
    PetStatus.missing => const Color(0xFFC2410C),
    PetStatus.found => const Color(0xFF1D4ED8),
    PetStatus.inactive => const Color(0xFF64748B),
    PetStatus.reunited => const Color(0xFF15803D),
  };

  Color get backgroundColor => switch (this) {
    PetStatus.active => const Color(0xFFCCFBF1),
    PetStatus.missing => const Color(0xFFFFEDD5),
    PetStatus.found => const Color(0xFFDBEAFE),
    PetStatus.inactive => const Color(0xFFF1F5F9),
    PetStatus.reunited => const Color(0xFFDCFCE7),
  };

  IconData get icon => switch (this) {
    PetStatus.active => Icons.check_circle_outline,
    PetStatus.missing => Icons.warning_amber_rounded,
    PetStatus.found => Icons.search_rounded,
    PetStatus.inactive => Icons.pause_circle_outline,
    PetStatus.reunited => Icons.favorite_outline,
  };

  static PetStatus fromName(String? value) {
    return PetStatus.values.firstWhere(
      (s) => s.name == value,
      orElse: () => PetStatus.active,
    );
  }
}

enum PetGender {
  male('Male'),
  female('Female'),
  unknown('Unknown');

  const PetGender(this.label);
  final String label;

  static PetGender fromName(String? value) {
    return PetGender.values.firstWhere(
      (g) => g.name == value,
      orElse: () => PetGender.unknown,
    );
  }
}

enum NotificationType {
  announcement('Announcement'),
  petStatus('Pet Status'),
  missingPet('Missing Pet');

  const NotificationType(this.label);
  final String label;

  IconData get icon => switch (this) {
    NotificationType.announcement => Icons.campaign_outlined,
    NotificationType.petStatus => Icons.pets_outlined,
    NotificationType.missingPet => Icons.warning_amber_rounded,
  };

  static NotificationType fromName(String? value) {
    return NotificationType.values.firstWhere(
      (t) => t.name == value,
      orElse: () => NotificationType.announcement,
    );
  }
}

enum PetSortOption {
  newest('Newest First'),
  oldest('Oldest First'),
  nameAsc('Name (A–Z)'),
  nameDesc('Name (Z–A)');

  const PetSortOption(this.label);
  final String label;
}

class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.location,
    required this.role,
    required this.passwordHash,
    required this.passwordSalt,
    required this.createdAt,
    required this.updatedAt,
    this.photoId,
    this.showContactPublicly = true,
    this.showAddressPublicly = true,
  });

  final String id;
  final String name;
  final String email;
  final String phone;
  final String location;
  final UserRole role;
  final String passwordHash;
  final String passwordSalt;
  final String? photoId;
  final bool showContactPublicly;
  final bool showAddressPublicly;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isAdmin => role == UserRole.admin;

  AppUser copyWith({
    String? name,
    String? email,
    String? phone,
    String? location,
    UserRole? role,
    String? passwordHash,
    String? passwordSalt,
    Object? photoId = _sentinel,
    bool? showContactPublicly,
    bool? showAddressPublicly,
    DateTime? updatedAt,
  }) {
    return AppUser(
      id: id,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      location: location ?? this.location,
      role: role ?? this.role,
      passwordHash: passwordHash ?? this.passwordHash,
      passwordSalt: passwordSalt ?? this.passwordSalt,
      photoId: photoId == _sentinel ? this.photoId : photoId as String?,
      showContactPublicly: showContactPublicly ?? this.showContactPublicly,
      showAddressPublicly: showAddressPublicly ?? this.showAddressPublicly,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'email': email,
    'phone': phone,
    'location': location,
    'role': role.name,
    'passwordHash': passwordHash,
    'passwordSalt': passwordSalt,
    'photoId': photoId,
    'showContactPublicly': showContactPublicly,
    'showAddressPublicly': showAddressPublicly,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory AppUser.fromJson(Map<String, dynamic> json) => AppUser(
    id: json['id'] as String,
    name: json['name'] as String,
    email: json['email'] as String,
    phone: json['phone'] as String? ?? '',
    location: json['location'] as String? ?? '',
    role: UserRole.fromName(json['role'] as String?),
    passwordHash: json['passwordHash'] as String? ?? '',
    passwordSalt: json['passwordSalt'] as String? ?? '',
    photoId: json['photoId'] as String?,
    showContactPublicly: json['showContactPublicly'] as bool? ?? true,
    showAddressPublicly: json['showAddressPublicly'] as bool? ?? true,
    createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
    updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ?? DateTime.now(),
  );
}

class PetRecord {
  const PetRecord({
    required this.id,
    required this.ownerId,
    required this.name,
    required this.species,
    required this.breed,
    required this.age,
    required this.gender,
    required this.ownerName,
    required this.contact,
    required this.address,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.photoId,
    this.notes = '',
  });

  final String id;
  final String ownerId;
  final String name;
  final String species;
  final String breed;
  final String age;
  final PetGender gender;
  final String ownerName;
  final String contact;
  final String address;
  final String? photoId;
  final PetStatus status;
  final String notes;
  final DateTime createdAt;
  final DateTime updatedAt;

  PetRecord copyWith({
    String? name,
    String? species,
    String? breed,
    String? age,
    PetGender? gender,
    String? ownerName,
    String? contact,
    String? address,
    Object? photoId = _sentinel,
    PetStatus? status,
    String? notes,
    DateTime? updatedAt,
  }) {
    return PetRecord(
      id: id,
      ownerId: ownerId,
      name: name ?? this.name,
      species: species ?? this.species,
      breed: breed ?? this.breed,
      age: age ?? this.age,
      gender: gender ?? this.gender,
      ownerName: ownerName ?? this.ownerName,
      contact: contact ?? this.contact,
      address: address ?? this.address,
      photoId: photoId == _sentinel ? this.photoId : photoId as String?,
      status: status ?? this.status,
      notes: notes ?? this.notes,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'ownerId': ownerId,
    'name': name,
    'species': species,
    'breed': breed,
    'age': age,
    'gender': gender.name,
    'ownerName': ownerName,
    'contact': contact,
    'address': address,
    'photoId': photoId,
    'status': status.name,
    'notes': notes,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory PetRecord.fromJson(Map<String, dynamic> json) => PetRecord(
    id: json['id'] as String,
    ownerId: json['ownerId'] as String,
    name: json['name'] as String,
    species: json['species'] as String,
    breed: json['breed'] as String? ?? 'Mixed',
    age: json['age'] as String? ?? 'Unknown',
    gender: PetGender.fromName(json['gender'] as String?),
    ownerName: json['ownerName'] as String? ?? '',
    contact: json['contact'] as String? ?? '',
    address: json['address'] as String? ?? '',
    photoId: json['photoId'] as String?,
    status: PetStatus.fromName(json['status'] as String?),
    notes: json['notes'] as String? ?? '',
    createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
    updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ?? DateTime.now(),
  );
}

class Announcement {
  const Announcement({
    required this.id,
    required this.authorId,
    required this.authorName,
    required this.title,
    required this.body,
    required this.createdAt,
    required this.updatedAt,
    this.isPinned = false,
  });

  final String id;
  final String authorId;
  final String authorName;
  final String title;
  final String body;
  final bool isPinned;
  final DateTime createdAt;
  final DateTime updatedAt;

  Announcement copyWith({
    String? title,
    String? body,
    bool? isPinned,
    DateTime? updatedAt,
  }) {
    return Announcement(
      id: id,
      authorId: authorId,
      authorName: authorName,
      title: title ?? this.title,
      body: body ?? this.body,
      isPinned: isPinned ?? this.isPinned,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'authorId': authorId,
    'authorName': authorName,
    'title': title,
    'body': body,
    'isPinned': isPinned,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory Announcement.fromJson(Map<String, dynamic> json) => Announcement(
    id: json['id'] as String,
    authorId: json['authorId'] as String,
    authorName: json['authorName'] as String? ?? 'Admin',
    title: json['title'] as String,
    body: json['body'] as String,
    isPinned: json['isPinned'] as bool? ?? false,
    createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
    updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ?? DateTime.now(),
  );
}

class MissingPetReport {
  const MissingPetReport({
    required this.id,
    required this.reporterId,
    required this.reporterName,
    required this.petName,
    required this.species,
    required this.description,
    required this.lastSeenLocation,
    required this.lastSeenDate,
    required this.contact,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.petId,
    this.photoId,
  });

  final String id;
  final String? petId;
  final String reporterId;
  final String reporterName;
  final String petName;
  final String species;
  final String description;
  final String lastSeenLocation;
  final DateTime lastSeenDate;
  final String contact;
  final String? photoId;
  final PetStatus status; // missing, found, or reunited
  final DateTime createdAt;
  final DateTime updatedAt;

  MissingPetReport copyWith({
    String? petName,
    String? species,
    String? description,
    String? lastSeenLocation,
    DateTime? lastSeenDate,
    String? contact,
    Object? photoId = _sentinel,
    PetStatus? status,
    DateTime? updatedAt,
  }) {
    return MissingPetReport(
      id: id,
      petId: petId,
      reporterId: reporterId,
      reporterName: reporterName,
      petName: petName ?? this.petName,
      species: species ?? this.species,
      description: description ?? this.description,
      lastSeenLocation: lastSeenLocation ?? this.lastSeenLocation,
      lastSeenDate: lastSeenDate ?? this.lastSeenDate,
      contact: contact ?? this.contact,
      photoId: photoId == _sentinel ? this.photoId : photoId as String?,
      status: status ?? this.status,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'petId': petId,
    'reporterId': reporterId,
    'reporterName': reporterName,
    'petName': petName,
    'species': species,
    'description': description,
    'lastSeenLocation': lastSeenLocation,
    'lastSeenDate': lastSeenDate.toIso8601String(),
    'contact': contact,
    'photoId': photoId,
    'status': status.name,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory MissingPetReport.fromJson(Map<String, dynamic> json) =>
      MissingPetReport(
        id: json['id'] as String,
        petId: json['petId'] as String?,
        reporterId: json['reporterId'] as String,
        reporterName: json['reporterName'] as String? ?? 'Community Member',
        petName: json['petName'] as String,
        species: json['species'] as String? ?? 'Dog',
        description: json['description'] as String? ?? '',
        lastSeenLocation: json['lastSeenLocation'] as String? ?? '',
        lastSeenDate:
            DateTime.tryParse(json['lastSeenDate'] as String? ?? '') ??
            DateTime.now(),
        contact: json['contact'] as String? ?? '',
        photoId: json['photoId'] as String?,
        status: PetStatus.fromName(json['status'] as String?),
        createdAt:
            DateTime.tryParse(json['createdAt'] as String? ?? '') ??
            DateTime.now(),
        updatedAt:
            DateTime.tryParse(json['updatedAt'] as String? ?? '') ??
            DateTime.now(),
      );
}

class AppNotification {
  const AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.message,
    required this.createdAt,
    this.isRead = false,
    this.relatedId,
  });

  final String id;
  final NotificationType type;
  final String title;
  final String message;
  final bool isRead;
  final String? relatedId;
  final DateTime createdAt;

  AppNotification copyWith({bool? isRead}) => AppNotification(
    id: id,
    type: type,
    title: title,
    message: message,
    isRead: isRead ?? this.isRead,
    relatedId: relatedId,
    createdAt: createdAt,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type.name,
    'title': title,
    'message': message,
    'isRead': isRead,
    'relatedId': relatedId,
    'createdAt': createdAt.toIso8601String(),
  };

  factory AppNotification.fromJson(Map<String, dynamic> json) =>
      AppNotification(
        id: json['id'] as String,
        type: NotificationType.fromName(json['type'] as String?),
        title: json['title'] as String,
        message: json['message'] as String,
        isRead: json['isRead'] as bool? ?? false,
        relatedId: json['relatedId'] as String?,
        createdAt:
            DateTime.tryParse(json['createdAt'] as String? ?? '') ??
            DateTime.now(),
      );
}

class AppSettings {
  const AppSettings({
    this.notifyAnnouncements = true,
    this.notifyPetStatus = true,
    this.notifyMissingPets = true,
    this.darkMode = false,
  });

  final bool notifyAnnouncements;
  final bool notifyPetStatus;
  final bool notifyMissingPets;
  final bool darkMode;

  AppSettings copyWith({
    bool? notifyAnnouncements,
    bool? notifyPetStatus,
    bool? notifyMissingPets,
    bool? darkMode,
  }) => AppSettings(
    notifyAnnouncements: notifyAnnouncements ?? this.notifyAnnouncements,
    notifyPetStatus: notifyPetStatus ?? this.notifyPetStatus,
    notifyMissingPets: notifyMissingPets ?? this.notifyMissingPets,
    darkMode: darkMode ?? this.darkMode,
  );

  Map<String, dynamic> toJson() => {
    'notifyAnnouncements': notifyAnnouncements,
    'notifyPetStatus': notifyPetStatus,
    'notifyMissingPets': notifyMissingPets,
    'darkMode': darkMode,
  };

  factory AppSettings.fromJson(Map<String, dynamic> json) => AppSettings(
    notifyAnnouncements: json['notifyAnnouncements'] as bool? ?? true,
    notifyPetStatus: json['notifyPetStatus'] as bool? ?? true,
    notifyMissingPets: json['notifyMissingPets'] as bool? ?? true,
    darkMode: json['darkMode'] as bool? ?? false,
  );
}

class CommunityStats {
  const CommunityStats({
    required this.totalPets,
    required this.activePets,
    required this.missingPets,
    required this.reunitedPets,
    required this.totalUsers,
    required this.totalAnnouncements,
    required this.openReports,
  });

  final int totalPets;
  final int activePets;
  final int missingPets;
  final int reunitedPets;
  final int totalUsers;
  final int totalAnnouncements;
  final int openReports;
}

const _sentinel = Object();
