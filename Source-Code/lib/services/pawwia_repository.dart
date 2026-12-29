import '../models/pawwia_models.dart';

/// Abstract backend contract so Pawwia can run on persistent local storage
/// today and swap to a remote backend (e.g., Supabase/Firebase/REST) later.
abstract class PawwiaRepository {
  Future<void> initialize();

  // Authentication
  Future<AppUser> signUp({
    required String name,
    required String email,
    required String phone,
    required String location,
    required String password,
  });
  Future<AppUser> login({required String email, required String password});
  Future<void> logout();
  Future<String> requestPasswordReset(String email);

  // Profile & Users
  Future<AppUser> updateProfile({
    required String name,
    required String phone,
    required String location,
    String? photoId,
    bool clearPhoto = false,
    bool? showContactPublicly,
    bool? showAddressPublicly,
  });
  Future<AppUser> updateUserRole({
    required String userId,
    required UserRole role,
  });
  Future<void> deleteUser(String userId);

  // Pets CRUD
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
  });
  Future<PetRecord> updatePet(PetRecord pet);
  Future<PetRecord> updatePetStatus({
    required String petId,
    required PetStatus status,
  });
  Future<void> deletePet(String petId);

  // Announcements (Admin CRUD)
  Future<Announcement> createAnnouncement({
    required String title,
    required String body,
    bool isPinned = false,
  });
  Future<Announcement> updateAnnouncement(Announcement announcement);
  Future<void> deleteAnnouncement(String announcementId);

  // Missing Pet Reports
  Future<MissingPetReport> createMissingReport({
    String? petId,
    required String petName,
    required String species,
    required String description,
    required String lastSeenLocation,
    required DateTime lastSeenDate,
    required String contact,
    String? photoId,
  });
  Future<MissingPetReport> updateMissingReportStatus({
    required String reportId,
    required PetStatus status,
  });
  Future<void> deleteMissingReport(String reportId);

  // Notifications
  Future<void> markNotificationRead(String notificationId);
  Future<void> markAllNotificationsRead();

  // Settings
  Future<void> updateSettings(AppSettings settings);
}
