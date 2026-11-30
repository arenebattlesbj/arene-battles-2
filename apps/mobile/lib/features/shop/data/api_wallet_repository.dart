import '../../../core/network/arene_api_client.dart';
import '../domain/shop_gift.dart';
import '../domain/wallet.dart';

class ApiWalletRepository implements WalletRepository {
  ApiWalletRepository(this._client);

  final AreneApiClient _client;

  @override
  Future<WalletSnapshot> load() async {
    final response = await _client.dio.get<Map<String, dynamic>>(
      '/payments/wallet',
    );
    final data = response.data ?? const {};
    final balance = (data['balanceCredits'] as num?)?.toInt() ?? 0;
    final spentToday = (data['spentTodayFcfa'] as num?)?.toInt() ?? 0;
    final rawHistory = (data['history'] as List<dynamic>?) ?? const [];

    final transactions = rawHistory.whereType<Map<String, dynamic>>().map((
      row,
    ) {
      final entryType = row['entryType'] as String? ?? '';
      final credits = (row['amountCredits'] as num?)?.toInt() ?? 0;
      final isRecharge = entryType == 'TOPUP' || entryType == 'PRIZE_PAYOUT';
      return WalletTransaction(
        receiptNumber: 'AR-${row['id'] ?? '0000'}',
        createdAt:
            DateTime.tryParse(row['createdAt'] as String? ?? '') ??
            DateTime.now(),
        kind: isRecharge
            ? WalletOperationKind.recharge
            : WalletOperationKind.gift,
        description: _entryLabel(entryType),
        amountFcfa: credits.abs(),
        creditDelta: credits,
      );
    }).toList();

    return WalletSnapshot(
      credits: balance,
      dailyRechargedFcfa: spentToday,
      transactions: transactions,
    );
  }

  @override
  Future<WalletTransaction> purchaseGift({
    required ShopGift gift,
    required String idempotencyKey,
  }) async {
    await _client.dio.post<Map<String, dynamic>>(
      '/payments/gifts',
      data: {
        'idempotencyKey': idempotencyKey,
        'battleId': 'finale-cotonou-01',
        'side': 'A',
        'recipientUserId': 'createur-arene',
        'donorName': 'Supporter Arène',
        'itemCode': _toBackendShopGiftCode(gift.id),
      },
    );

    return WalletTransaction(
      receiptNumber: 'AR-${idempotencyKey.hashCode.abs() % 10000}',
      createdAt: DateTime.now(),
      kind: WalletOperationKind.gift,
      description: gift.name,
      amountFcfa: gift.priceFcfa,
      creditDelta: -gift.creditCost,
      giftId: gift.id,
    );
  }

  @override
  Future<WalletTransaction> rechargeCredits({
    required int credits,
    required int priceFcfa,
    required String idempotencyKey,
  }) async {
    final packCode = 'pack_$priceFcfa';
    final response = await _client.dio.post<Map<String, dynamic>>(
      '/payments/checkout',
      data: {
        'idempotencyKey': idempotencyKey,
        'provider': 'FEDAPAY',
        'purpose': 'WALLET_TOPUP',
        'phoneNumber': '0197000000',
        'packCode': packCode,
      },
    );
    final data = response.data ?? const {};
    final rawRef = (data['id'] as String? ?? idempotencyKey).padRight(6, '0');
    return WalletTransaction(
      receiptNumber: 'MM-${rawRef.substring(0, 6)}',
      createdAt: DateTime.now(),
      kind: WalletOperationKind.recharge,
      description: 'Recharge Mobile Money · FedaPay',
      amountFcfa: priceFcfa,
      creditDelta: credits,
    );
  }
}

String _toBackendShopGiftCode(String giftId) => switch (giftId) {
  'tambour' => 'tambour_nuit',
  'flamme' || 'projecteur' || 'ola' => 'couronne_flamme',
  'echarpe' || 'couronne' || 'trophee-or' || 'grande-arene' => 'lion_royal',
  _ => 'etincelle',
};

String _entryLabel(String entryType) => switch (entryType) {
  'TOPUP' => 'Recharge Mobile Money',
  'GIFT_SENT' => 'Cadeau envoyé',
  'GIFT_RECEIVED' => 'Cadeau reçu',
  'ENTRY_FEE' => 'Inscription tournoi',
  'PRIZE_PAYOUT' => 'Gain tournoi',
  _ => 'Opération portefeuille',
};
