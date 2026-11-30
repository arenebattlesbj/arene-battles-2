import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/fake_profile_repository.dart';
import '../data/profile_repository.dart';
import '../domain/profile.dart';

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => FakeProfileRepository(),
);

final myProfileProvider = FutureProvider<UserProfile>(
  (ref) => ref.watch(profileRepositoryProvider).fetchMyProfile(),
);

final creatorProfileProvider = FutureProvider.family<CreatorProfile?, String>(
  (ref, id) => ref.watch(profileRepositoryProvider).fetchCreator(id),
);
