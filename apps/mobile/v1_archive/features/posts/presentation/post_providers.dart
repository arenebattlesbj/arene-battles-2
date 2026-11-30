import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/fake_post_repository.dart';
import '../data/post_repository.dart';

final postRepositoryProvider = Provider<PostRepository>(
  (ref) => FakePostRepository(),
);
