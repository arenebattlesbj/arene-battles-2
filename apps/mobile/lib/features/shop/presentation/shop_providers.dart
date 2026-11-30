import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/arene_api_client.dart';
import '../data/api_wallet_repository.dart';
import '../data/fake_wallet_repository.dart';
import '../domain/wallet.dart';

final walletRepositoryProvider = Provider<WalletRepository>(
  (ref) => AreneApiConfig.isConfigured
      ? ApiWalletRepository(ref.watch(areneApiClientProvider))
      : FakeWalletRepository(),
);

final walletSnapshotProvider = FutureProvider<WalletSnapshot>(
  (ref) => ref.watch(walletRepositoryProvider).load(),
);
