import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pawwia/app.dart';
import 'package:pawwia/core/exceptions.dart';
import 'package:pawwia/models/pawwia_models.dart';
import 'package:pawwia/services/pawwia_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('PawwiaStore persistence, auth, CRUD & RBAC', () {
    test('seeds database, persists new pet across restart', () async {
      final store1 = PawwiaStore();
      await store1.initialize();
      await store1.login(email: 'maya@pawwia.app', password: 'member123');

      final created = await store1.createPet(
        name: 'Rocky',
        species: 'Dog',
        breed: 'Labrador',
        age: '4 years',
        gender: PetGender.male,
        ownerName: 'Maya Patel',
        contact: '9876543210',
        address: '12 Maple Street',
        status: PetStatus.active,
      );
      expect(store1.pets.any((p) => p.id == created.id), isTrue);

      // Simulate app restart with a fresh store instance.
      final store2 = PawwiaStore();
      await store2.initialize();
      expect(store2.isAuthenticated, isTrue);
      expect(store2.currentUser?.email, 'maya@pawwia.app');
      expect(store2.pets.any((p) => p.name == 'Rocky'), isTrue);
    });

    test('enforces role-based authorization on backend layer', () async {
      final store = PawwiaStore();
      await store.initialize();

      // Member logs in.
      await store.login(email: 'maya@pawwia.app', password: 'member123');

      // Member cannot post/delete announcements.
      await expectLater(
        store.createAnnouncement(title: 'Hack', body: 'Should fail'),
        throwsA(isA<AuthorizationException>()),
      );

      // Member cannot read users list or change roles.
      expect(() => store.users, throwsA(isA<AuthorizationException>()));
      await expectLater(
        store.updateUserRole(userId: 'user_admin', role: UserRole.member),
        throwsA(isA<AuthorizationException>()),
      );

      // Member cannot edit or delete Admin's pet (Luna).
      await expectLater(
        store.deletePet('pet_luna'),
        throwsA(isA<AuthorizationException>()),
      );

      // Admin logs in and CAN post announcements & manage all pets.
      await store.logout();
      await store.login(email: 'admin@pawwia.app', password: 'admin123');
      final ann = await store.createAnnouncement(
        title: 'Park Cleanup',
        body: 'Meet at 8 AM Saturday.',
      );
      expect(store.announcements.any((a) => a.id == ann.id), isTrue);
    });

    test('search, filters, and sorting work accurately', () async {
      final store = PawwiaStore();
      await store.initialize();

      final byOwner = store.queryPets(search: 'maya');
      expect(byOwner.length, 2);

      final cats = store.queryPets(species: 'Cat');
      expect(cats.length, 1);
      expect(cats.first.name, 'Luna');

      final missing = store.queryPets(status: PetStatus.missing);
      expect(missing.length, 1);
      expect(missing.first.name, 'Milo');

      final sortedAsc = store.queryPets(sort: PetSortOption.nameAsc);
      expect(sortedAsc.map((p) => p.name).toList(), ['Bruno', 'Luna', 'Milo']);
    });

    test('image storage saves, retrieves, replaces, and deletes', () async {
      final store = PawwiaStore();
      await store.initialize();
      final id1 = await store.storage.saveBytes(Uint8List.fromList([1, 2, 3, 4]));
      expect(store.storage.getImageBytes(id1), [1, 2, 3, 4]);

      final id2 = await store.storage.saveBytes(
        Uint8List.fromList([5, 6, 7]),
        replacePhotoId: id1,
      );
      expect(store.storage.getImageBytes(id1), isNull);
      expect(store.storage.getImageBytes(id2), [5, 6, 7]);

      await store.storage.deleteImage(id2);
      expect(store.storage.getImageBytes(id2), isNull);
    });

    test('missing report status syncs linked pet and creates notifications', () async {
      final store = PawwiaStore();
      await store.initialize();
      await store.login(email: 'maya@pawwia.app', password: 'member123');

      final beforeUnread = store.unreadNotificationCount;
      await store.updateMissingReportStatus(
        reportId: 'rep_milo',
        status: PetStatus.reunited,
      );

      final milo = store.pets.firstWhere((p) => p.id == 'pet_milo');
      expect(milo.status, PetStatus.reunited);
      expect(store.unreadNotificationCount, greaterThan(beforeUnread));

      await store.markAllNotificationsRead();
      expect(store.unreadNotificationCount, 0);
    });
  });

  group('Pawwia Widget flows', () {
    testWidgets('Welcome -> Sign Up -> Dashboard -> Directory & Search', (
      tester,
    ) async {
      final store = PawwiaStore();
      await store.initialize();

      await tester.pumpWidget(PawwiaApp(store: store));
      await tester.pump(const Duration(milliseconds: 1200));

      expect(find.text('Welcome to Pawwia'), findsOneWidget);
      await tester.tap(find.byKey(const Key('get_started_button')));
      await tester.pump();

      await tester.enterText(find.byKey(const Key('register_name')), 'Alex');
      await tester.enterText(
        find.byKey(const Key('register_email')),
        'alex@pawwia.app',
      );
      await tester.enterText(
        find.byKey(const Key('register_phone')),
        '9876543211',
      );
      await tester.enterText(
        find.byKey(const Key('register_location')),
        'Oak Lane',
      );
      await tester.enterText(
        find.byKey(const Key('register_password')),
        'secret123',
      );
      await tester.tap(find.byKey(const Key('register_button')));
      await tester.pumpAndSettle();

      // Dashboard visible with bottom navigation tabs
      expect(find.text('Hello, Alex'), findsOneWidget);
      expect(find.text('Directory'), findsOneWidget);
      expect(find.text('Updates'), findsOneWidget);
      expect(find.text('Profile'), findsOneWidget);
      expect(find.text('Settings'), findsOneWidget);

      // Navigate to Directory and search for Bruno
      await tester.tap(find.text('Directory'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('directory_search_field')),
        'Bruno',
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('pet_card_pet_bruno')), findsOneWidget);
      expect(find.byKey(const Key('pet_card_pet_luna')), findsNothing);
    });

    testWidgets('Admin login opens Admin Dashboard from Settings', (
      tester,
    ) async {
      final store = PawwiaStore();
      await store.initialize();

      await tester.pumpWidget(PawwiaApp(store: store));
      await tester.pump(const Duration(milliseconds: 1200));

      await tester.tap(find.byKey(const Key('login_button')));
      await tester.pump();
      await tester.ensureVisible(find.byKey(const Key('demo_admin_chip')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('demo_admin_chip')));
      await tester.pump();
      await tester.ensureVisible(find.byKey(const Key('submit_login_button')));
      await tester.tap(find.byKey(const Key('submit_login_button')));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('open_admin_dashboard_tile')), findsOneWidget);

      await tester.tap(find.byKey(const Key('open_admin_dashboard_tile')));
      await tester.pumpAndSettle();
      expect(find.text('Admin Dashboard'), findsOneWidget);
      expect(find.text('Community Users'), findsOneWidget);
    });
  });
}
