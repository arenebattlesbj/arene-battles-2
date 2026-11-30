import '../domain/profile.dart';

abstract interface class ProfileRepository {
  Future<UserProfile> fetchMyProfile();

  Future<CreatorProfile?> fetchCreator(String id);

  Future<void> chooseTitle(EarnedTitle title);
}
