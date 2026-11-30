import '../domain/verdict.dart';

abstract interface class VerdictRepository {
  Future<List<Verdict>> fetchDayVerdicts();
}
