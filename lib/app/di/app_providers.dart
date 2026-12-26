import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:kandit/core/providers/firebase_providers.dart';
import 'package:kandit/features/auth/data/datasources/firebase_auth_datasource.dart';
import 'package:kandit/features/auth/data/datasources/profile_photo_remote_datasource.dart';
import 'package:kandit/features/auth/data/datasources/user_firestore_datasource.dart';
import 'package:kandit/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:kandit/features/auth/data/repositories/onboarding_repository_impl.dart';
import 'package:kandit/features/auth/presentation/providers/auth_providers.dart';
import 'package:kandit/features/home/data/repositories/home_repository_impl.dart';
import 'package:kandit/features/home/presentation/providers/home_providers.dart';
import 'package:kandit/features/items/data/datasources/items_firestore_datasource.dart';
import 'package:kandit/features/items/data/datasources/items_storage_datasource.dart';
import 'package:kandit/features/items/data/repositories/items_repository_impl.dart';
import 'package:kandit/features/items/presentation/providers/items_providers.dart';
import 'package:kandit/features/support/data/datasources/support_firestore_datasource.dart';
import 'package:kandit/features/support/data/repositories/support_repository_impl.dart';
import 'package:kandit/features/support/presentation/providers/support_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError(
    'sharedPreferencesProvider must be overridden in ProviderScope.',
  ),
);

/// Wires concrete data-layer implementations into presentation providers.
List<Override> buildAppOverrides(SharedPreferences preferences) {
  return [
    sharedPreferencesProvider.overrideWithValue(preferences),
    onboardingRepositoryProvider.overrideWithValue(
      OnboardingRepositoryImpl(preferences),
    ),
    authRepositoryProvider.overrideWith((ref) {
      final repo = AuthRepositoryImpl(
        authDataSource: FirebaseAuthDataSource(
          ref.watch(firebaseAuthProvider),
          googleSignIn: ref.watch(googleSignInProvider),
        ),
        userDataSource: UserFirestoreDataSource(ref.watch(firestoreProvider)),
        profilePhotoDataSource: ProfilePhotoRemoteDataSource(),
      );
      ref.onDispose(repo.dispose);
      return repo;
    }),
    itemsRepositoryProvider.overrideWith((ref) {
      return ItemsRepositoryImpl(
        ItemsFirestoreDataSource(
          firestore: ref.watch(firestoreProvider),
          storage: ItemsStorageDataSource(ref.watch(firebaseStorageProvider)),
        ),
      );
    }),
    homeRepositoryProvider.overrideWith((ref) {
      return HomeRepositoryImpl(ref.watch(itemsRepositoryProvider));
    }),
    supportRepositoryProvider.overrideWith((ref) {
      return SupportRepositoryImpl(
        SupportFirestoreDataSource(ref.watch(firestoreProvider)),
      );
    }),
  ];
}
