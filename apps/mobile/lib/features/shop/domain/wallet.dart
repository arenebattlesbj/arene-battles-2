import 'shop_gift.dart';

const dailySpendingLimitFcfa = 5000;

enum WalletOperationKind { gift, recharge }

class WalletTransaction {
  const WalletTransaction({
    required this.receiptNumber,
    required this.createdAt,
    required this.kind,
    required this.description,
    required this.amountFcfa,
    required this.creditDelta,
    this.giftId,
  });

  final String receiptNumber;
  final DateTime createdAt;
  final WalletOperationKind kind;
  final String description;
  final int amountFcfa;
  final int creditDelta;
  final String? giftId;
}

class WalletSnapshot {
  WalletSnapshot({
    required this.credits,
    required this.dailyRechargedFcfa,
    required List<WalletTransaction> transactions,
  }) : transactions = List.unmodifiable(transactions);

  final int credits;
  final int dailyRechargedFcfa;
  final List<WalletTransaction> transactions;

  List<WalletTransaction> get giftsSent => List.unmodifiable(
    transactions.where(
      (transaction) => transaction.kind == WalletOperationKind.gift,
    ),
  );
}

abstract interface class WalletRepository {
  Future<WalletSnapshot> load();

  Future<WalletTransaction> purchaseGift({
    required ShopGift gift,
    required String idempotencyKey,
  });

  Future<WalletTransaction> rechargeCredits({
    required int credits,
    required int priceFcfa,
    required String idempotencyKey,
  });
}
