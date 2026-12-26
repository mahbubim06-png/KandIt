import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kandit/app/app.dart';
import 'package:kandit/core/services/location_service.dart';
import 'package:kandit/features/auth/domain/entities/app_user.dart';
import 'package:kandit/features/auth/presentation/providers/auth_providers.dart';
import 'package:kandit/features/home/presentation/home_screen.dart';
import 'package:kandit/features/home/presentation/providers/home_providers.dart';
import 'package:kandit/features/items/data/models/lost_found_item_model.dart';
import 'package:kandit/features/items/domain/entities/lost_found_item.dart';
import 'package:kandit/features/items/domain/services/geo_distance.dart';
import 'package:kandit/features/items/presentation/nearby_items_screen.dart';
import 'package:kandit/features/items/presentation/providers/items_providers.dart';
import 'package:kandit/features/items/presentation/providers/location_providers.dart';
import 'package:kandit/features/reports/presentation/report_screen.dart';
import 'package:kandit/features/support/presentation/providers/support_providers.dart';

import '../../../helpers/fake_auth_repositories.dart';
import '../../../helpers/fake_home_repository.dart';
import '../../../helpers/fake_items_repository.dart';
import '../../../helpers/fake_location_service.dart';
import '../../../helpers/fake_support_repository.dart';

void main() {
  group('GeoDistance & GPS serialization', () {
    test('calculates Haversine distances accurately and formats badges', () {
      // Same spot -> 0 km
      expect(
        GeoDistance.calculateKm(10.0159, 76.3419, 10.0159, 76.3419),
        closeTo(0.0, 0.0001),
      );

      // ~1.1 km south along meridian (0.01 deg latitude)
      final shortKm = GeoDistance.calculateKm(
        10.0159,
        76.3419,
        10.0059,
        76.3419,
      );
      expect(shortKm, closeTo(1.11, 0.05));
      expect(GeoDistance.formatAway(0.35), '350 m away');
      expect(GeoDistance.formatAway(2.34), '2.3 km away');
      expect(GeoDistance.formatAway(14.8), '15 km away');
    });

    test('LostFoundItemModel parses and serializes GPS coordinates', () {
      final now = DateTime(2026, 12, 23, 16);
      final parsed = LostFoundItemModel.fromMap(
        {
          'title': 'Car keys',
          'type': 'found',
          'category': 'Keys',
          'location': 'Main Gate',
          'description': 'Black fob with silver key',
          'status': 'active',
          'reporterId': 'u1',
          'reporterName': 'Alex',
          'latitude': 10.0159,
          'longitude': 76.3419,
          'locationSource': 'gps',
          'claimCount': 0,
          'createdAt': now,
          'updatedAt': now,
        },
        id: 'gps-1',
      );

      expect(parsed.hasCoordinates, isTrue);
      expect(parsed.latitude, 10.0159);
      expect(parsed.longitude, 76.3419);
      expect(parsed.locationSource, 'gps');

      final createMap = parsed.toCreateMap();
      expect(createMap['latitude'], 10.0159);
      expect(createMap['longitude'], 76.3419);
      expect(createMap['locationSource'], 'gps');
    });
  });

  group('Lazy GPS permission, auto-detect, denial handling & Nearby Items', () {
    Future<FakeLocationService> pumpSignedInWithLocation(
      WidgetTester tester, {
      required FakeLocationService locationService,
      FakeItemsRepository? itemsRepo,
    }) async {
      final authRepo = FakeAuthRepository(
        initialUser: const AppUser(
          uid: 'u-alex',
          email: 'alex@example.com',
          displayName: 'Alex Morgan',
        ),
      );
      final onboardingRepo = FakeOnboardingRepository(completed: true);
      final homeRepo = FakeHomeRepository();
      final resolvedItemsRepo = itemsRepo ?? FakeItemsRepository();
      final supportRepo = FakeSupportRepository();
      addTearDown(authRepo.dispose);
      addTearDown(homeRepo.dispose);
      addTearDown(supportRepo.dispose);
      if (itemsRepo == null) {
        addTearDown(resolvedItemsRepo.dispose);
      }

      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(authRepo),
            onboardingRepositoryProvider.overrideWithValue(onboardingRepo),
            homeRepositoryProvider.overrideWithValue(homeRepo),
            itemsRepositoryProvider.overrideWithValue(resolvedItemsRepo),
            supportRepositoryProvider.overrideWithValue(supportRepo),
            locationServiceProvider.overrideWithValue(locationService),
          ],
          child: const KanditApp(),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 2500));
      await tester.pumpAndSettle();
      return locationService;
    }

    testWidgets(
      'does NOT request location at app startup, then auto-detects when opening Report tab',
      (tester) async {
        final locationService = FakeLocationService();
        final itemsRepo = FakeItemsRepository();
        addTearDown(itemsRepo.dispose);

        await pumpSignedInWithLocation(
          tester,
          locationService: locationService,
          itemsRepo: itemsRepo,
        );

        // App starts on HomeScreen -> zero location requests yet.
        expect(find.byType(HomeScreen), findsOneWidget);
        expect(locationService.getCurrentLocationCalls, 0);

        // Switch to Report tab -> lazily triggers automatic GPS detection.
        await tester.tap(find.text('Report'));
        await tester.pumpAndSettle();

        expect(find.byType(ReportScreen), findsOneWidget);
        expect(locationService.getCurrentLocationCalls, 1);
        expect(find.text('InfoPark, Kakkanad, Kochi'), findsOneWidget);
        expect(find.text('GPS pinned: 10.0159, 76.3419'), findsOneWidget);
      },
    );

    testWidgets(
      'handles permanent denial and GPS off errors gracefully with settings CTAs',
      (tester) async {
        final locationService = FakeLocationService(
          nextResult: const LocationFetchResult.deniedForever(
            'Location access is permanently denied.',
          ),
        );

        await pumpSignedInWithLocation(
          tester,
          locationService: locationService,
        );

        await tester.tap(find.text('Report'));
        await tester.pumpAndSettle();

        expect(find.text('Location access is permanently denied.'), findsOneWidget);
        expect(find.text('Settings'), findsOneWidget);

        await tester.ensureVisible(find.text('Settings'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Settings'));
        await tester.pumpAndSettle();
        expect(locationService.openAppSettingsCalls, 1);

        // Switching to Nearby Items shows permission-needed card & Retry / GPS off CTA.
        locationService.nextResult = const LocationFetchResult.serviceDisabled(
          'GPS is turned off.',
        );
        await tester.tap(find.text('Home'));
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.text('Nearby items'),
          200,
          scrollable: find
              .descendant(
                of: find.byType(HomeScreen),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tester.tap(find.text('Nearby items'));
        await tester.pumpAndSettle();

        expect(find.byType(NearbyItemsScreen), findsOneWidget);
        expect(find.text('Open GPS settings'), findsOneWidget);
        await tester.tap(find.text('Open GPS settings'));
        await tester.pumpAndSettle();
        expect(locationService.openLocationSettingsCalls, 1);
      },
    );

    testWidgets(
      'NearbyItemsScreen computes distances and filters by selected radius & Lost/Found type',
      (tester) async {
        final now = DateTime.now();
        final locationService = FakeLocationService();
        final itemsRepo = FakeItemsRepository(
          initialItems: [
            LostFoundItem(
              id: 'near-500m',
              title: 'Blue wallet',
              type: ItemReportType.lost,
              category: ItemCategory.bags,
              location: 'InfoPark Phase 1',
              latitude: 10.0199,
              longitude: 76.3419,
              locationSource: 'gps',
              description: 'Leather wallet',
              eventDate: now,
              status: ItemStatus.active,
              reporterId: 'u-1',
              reporterName: 'Sam',
              createdAt: now,
              updatedAt: now,
            ),
            LostFoundItem(
              id: 'mid-3km',
              title: 'Silver watch',
              type: ItemReportType.found,
              category: ItemCategory.more,
              location: 'Seaport Airport Rd',
              latitude: 10.0429,
              longitude: 76.3419,
              locationSource: 'gps',
              description: 'Analog wristwatch',
              eventDate: now,
              status: ItemStatus.active,
              reporterId: 'u-2',
              reporterName: 'Priya',
              createdAt: now,
              updatedAt: now,
            ),
            LostFoundItem(
              id: 'far-15km',
              title: 'Passport sleeve',
              type: ItemReportType.lost,
              category: ItemCategory.ids,
              location: 'Marine Drive',
              latitude: 10.0159,
              longitude: 76.2100,
              locationSource: 'manual',
              description: 'Dark blue sleeve',
              eventDate: now,
              status: ItemStatus.active,
              reporterId: 'u-3',
              reporterName: 'Noah',
              createdAt: now,
              updatedAt: now,
            ),
          ],
        );
        addTearDown(itemsRepo.dispose);

        await pumpSignedInWithLocation(
          tester,
          locationService: locationService,
          itemsRepo: itemsRepo,
        );

        await tester.scrollUntilVisible(
          find.text('Nearby items'),
          200,
          scrollable: find
              .descendant(
                of: find.byType(HomeScreen),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tester.tap(find.text('Nearby items'));
        await tester.pumpAndSettle();

        expect(find.byType(NearbyItemsScreen), findsOneWidget);
        // Default radius = 5 km: shows ~440 m and 3.0 km items, hides ~14 km item.
        expect(find.text('Blue wallet'), findsOneWidget);
        expect(find.text('Silver watch'), findsOneWidget);
        expect(find.text('Passport sleeve'), findsNothing);

        // Select 1 km radius -> only Blue wallet (~440 m) visible.
        await tester.tap(find.text('1 km'));
        await tester.pumpAndSettle();
        expect(find.text('Blue wallet'), findsOneWidget);
        expect(find.text('Silver watch'), findsNothing);

        // Expand radius to 25 km -> all 3 items visible.
        await tester.ensureVisible(find.text('25 km'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('25 km'));
        await tester.pumpAndSettle();
        expect(find.text('Blue wallet'), findsOneWidget);
        expect(find.text('Silver watch'), findsOneWidget);
        expect(find.text('Passport sleeve'), findsOneWidget);

        // Filter to Found -> only Silver watch visible.
        await tester.tap(find.text('Found').first);
        await tester.pumpAndSettle();
        expect(find.text('Silver watch'), findsOneWidget);
        expect(find.text('Blue wallet'), findsNothing);
      },
    );
  });
}
