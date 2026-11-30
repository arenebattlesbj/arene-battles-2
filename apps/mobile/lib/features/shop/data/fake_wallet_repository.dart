import '../domain/shop_gift.dart';
import '../domain/wallet.dart';

class FakeWalletRepository implements WalletRepository {
  FakeWalletRepository()
    : _today = _dateOnly(DateTime.now()),
      _transactions = [
        WalletTransaction(
          receiptNumber: 'AR-0001',
          createdAt: DateTime.now(),
          kind: WalletOperationKind.recharge,
          description: 'Recharge de crédits · Google Play',
          amountFcfa: 500,
          creditDelta: 500,
        ),
      ];

  static const rechargePackCredits = 1000;
  static const rechargePackPriceFcfa = 1000;

  int _credits = 4250;
  int _dailyRechargedFcfa = 500;
  DateTime _today;
  final List<WalletTransaction> _transactions;
  final Map<
    String,
    ({
      WalletOperationKind kind,
      String productId,
      WalletTransaction transaction,
    })
  >
  _operations = {};

  @override
  Future<WalletSnapshot> load() async {
    _rollOverDay(DateTime.now());
    return _snapshot();
  }

  @override
  Future<WalletTransaction> purchaseGift({
    required ShopGift gift,
    required String idempotencyKey,
  }) async {
    _rollOverDay(DateTime.now());
    final existing = _operations[idempotencyKey];
    if (existing != null) {
      if (existing.kind != WalletOperationKind.gift ||
          existing.productId != gift.id) {
        throw StateError('Cette clé de paiement est déjà utilisée.');
      }
      return existing.transaction;
    }

    if (_credits < gift.creditCost) {
      throw StateError('Solde insuffisant pour ce cadeau.');
    }

    final transaction = _newTransaction(
      kind: WalletOperationKind.gift,
      productId: gift.id,
      description: gift.name,
      amountFcfa: gift.priceFcfa,
      creditDelta: -gift.creditCost,
      giftId: gift.id,
    );
    _credits += transaction.creditDelta;
    _appendOperation(idempotencyKey, gift.id, transaction);
    return transaction;
  }

  @override
  Future<WalletTransaction> rechargeCredits({
    required int credits,
    required int priceFcfa,
    required String idempotencyKey,
  }) async {
    _rollOverDay(DateTime.now());
    if (credits <= 0 || priceFcfa <= 0) {
      throw ArgumentError('Le pack doit contenir des montants positifs.');
    }
    if (credits != priceFcfa) {
      throw ArgumentError('1 crédit vaut 1 FCFA.');
    }
    final productId = 'recharge-$credits-$priceFcfa';
    final existing = _operations[idempotencyKey];
    if (existing != null) {
      if (existing.kind != WalletOperationKind.recharge ||
          existing.productId != productId) {
        throw StateError('Cette clé de paiement est déjà utilisée.');
      }
      return existing.transaction;
    }

    _checkDailyRechargeLimit(priceFcfa);
    final transaction = _newTransaction(
      kind: WalletOperationKind.recharge,
      productId: productId,
      description: 'Recharge de $credits crédits · Google Play',
      amountFcfa: priceFcfa,
      creditDelta: credits,
    );
    _credits += credits;
    _dailyRechargedFcfa += priceFcfa;
    _appendOperation(idempotencyKey, productId, transaction);
    return transaction;
  }

  WalletSnapshot _snapshot() => WalletSnapshot(
    credits: _credits,
    dailyRechargedFcfa: _dailyRechargedFcfa,
    transactions: _transactions,
  );

  WalletTransaction _newTransaction({
    required WalletOperationKind kind,
    required String productId,
    required String description,
    required int amountFcfa,
    required int creditDelta,
    String? giftId,
  }) {
    final number = _transactions.length + 1;
    final transaction = WalletTransaction(
      receiptNumber: 'AR-${number.toString().padLeft(4, '0')}',
      createdAt: DateTime.now(),
      kind: kind,
      description: description,
      amountFcfa: amountFcfa,
      creditDelta: creditDelta,
      giftId: giftId,
    );
    _transactions.add(transaction);
    return transaction;
  }

  void _appendOperation(
    String key,
    String productId,
    WalletTransaction transaction,
  ) {
    _operations[key] = (
      kind: transaction.kind,
      productId: productId,
      transaction: transaction,
    );
  }

  void _checkDailyRechargeLimit(int amountFcfa) {
    if (_dailyRechargedFcfa + amountFcfa > dailySpendingLimitFcfa) {
      throw StateError(
        'Cette recharge dépasserait le plafond du jour de '
        '$dailySpendingLimitFcfa FCFA.',
      );
    }
  }

  void _rollOverDay(DateTime now) {
    final currentDay = _dateOnly(now);
    if (currentDay == _today) return;
    _today = currentDay;
    _dailyRechargedFcfa = 0;
  }

  static DateTime _dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);
}
