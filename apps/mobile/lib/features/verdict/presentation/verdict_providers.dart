import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/fake_verdict_repository.dart';
import '../data/verdict_repository.dart';
import '../domain/verdict.dart';

final verdictRepositoryProvider = Provider<VerdictRepository>(
  (ref) => FakeVerdictRepository(),
);

final dayVerdictsProvider = FutureProvider<List<Verdict>>(
  (ref) => ref.watch(verdictRepositoryProvider).fetchDayVerdicts(),
);
