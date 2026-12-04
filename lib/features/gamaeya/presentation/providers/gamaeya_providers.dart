import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../expenses/presentation/providers/expense_providers.dart';
import '../../data/repositories/gamaeya_repository_impl.dart';
import '../../domain/models/gamaeya_item.dart';
import '../../domain/models/gamaeya_payment_item.dart';
import '../../domain/repositories/gamaeya_repository.dart';

final gamaeyaClockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

final gamaeyaRepositoryProvider = Provider<GamaeyaRepository>((ref) {
  final db = ref.watch(appDatabaseProvider);
  final clock = ref.watch(gamaeyaClockProvider);
  return GamaeyaRepositoryImpl(db, clock: clock);
});

final gamaeyasStreamProvider = StreamProvider<List<GamaeyaItem>>((ref) {
  final repo = ref.watch(gamaeyaRepositoryProvider);
  return repo.watchGamaeyas();
});

final availableGamaeyasProvider = Provider<AsyncValue<List<GamaeyaItem>>>((ref) {
  final gamaeyasAsync = ref.watch(gamaeyasStreamProvider);
  return gamaeyasAsync.whenData(
    (items) => items.where((g) => !g.isCompleted && !g.isCancelled).toList(),
  );
});

final gamaeyaDetailsStreamProvider =
    StreamProvider.family<GamaeyaItem?, int>((ref, gamaeyaId) {
  final repo = ref.watch(gamaeyaRepositoryProvider);
  return repo.watchGamaeyaById(gamaeyaId);
});

final gamaeyaPaymentsStreamProvider =
    StreamProvider.family<List<GamaeyaPaymentItem>, int>((ref, gamaeyaId) {
  final repo = ref.watch(gamaeyaRepositoryProvider);
  return repo.watchPaymentsForGamaeya(gamaeyaId);
});
