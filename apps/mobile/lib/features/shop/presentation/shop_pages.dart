import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/design/arene_colors.dart';
import '../../../core/design/arene_images.dart';
import '../../../core/design/tokens.dart';
import '../../../core/format/nombres.dart';
import '../../../core/widgets/arene_card.dart';
import '../../../core/widgets/glow_image.dart';
import '../../../core/widgets/neon_button.dart';
import '../data/fake_wallet_repository.dart';
import '../domain/gift_catalog.dart';
import '../domain/shop_gift.dart';
import '../domain/wallet.dart';
import 'shop_providers.dart';

class WalletPage extends ConsumerWidget {
  const WalletPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wallet = ref.watch(walletSnapshotProvider);
    return Scaffold(
      backgroundColor: AreneColors.night,
      appBar: AppBar(
        title: const Text('Mon portefeuille'),
        leading: IconButton(
          tooltip: 'Retour',
          onPressed: () =>
              context.canPop() ? context.pop() : context.go('/profil'),
          icon: const Icon(Icons.arrow_back),
        ),
      ),
      body: wallet.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => _LoadError(
          message: 'Impossible de charger le portefeuille : $error',
          onRetry: () => ref.invalidate(walletSnapshotProvider),
        ),
        data: (snapshot) => ListView(
          padding: const EdgeInsets.all(AreneTokens.space16),
          children: [
            _WalletBalanceCard(
              credits: snapshot.credits,
              onRecharge: () => _openRecharge(context, ref),
            ),
            const SizedBox(height: AreneTokens.space16),
            _WalletLink(
              icon: Icons.receipt_long_outlined,
              label: 'Historique et reçus',
              onTap: () => _showHistory(context, snapshot.transactions),
            ),
            const SizedBox(height: AreneTokens.space8),
            _WalletLink(
              icon: Icons.card_giftcard_outlined,
              label: 'Mes cadeaux',
              onTap: () => _showGifts(context, snapshot.giftsSent),
            ),
            const SizedBox(height: AreneTokens.space20),
            _DailyLimitCard(recharged: snapshot.dailyRechargedFcfa),
            const SizedBox(height: AreneTokens.space12),
            Text(
              'Prix tout compris : 1 crédit = 1 FCFA',
              style: Theme.of(context).textTheme.labelSmall
                  ?.copyWith(color: AreneColors.muted),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openRecharge(BuildContext context, WidgetRef ref) async {
    final accepted = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: AreneColors.surface,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AreneTokens.space16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Packs de crédits',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: AreneTokens.space8),
              Text(
                'Recharge Mobile Money (FedaPay / KkiaPay)',
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: AreneColors.muted),
              ),
              const SizedBox(height: AreneTokens.space12),
              AreneCard(
                padding: const EdgeInsets.all(AreneTokens.space8),
                child: Material(
                  color: AreneColors.surface,
                  borderRadius: BorderRadius.circular(AreneTokens.radiusSmall),
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      '${FakeWalletRepository.rechargePackCredits} crédits',
                    ),
                    subtitle: Text(
                      '${FakeWalletRepository.rechargePackPriceFcfa} FCFA',
                    ),
                    trailing: const Icon(
                      Icons.chevron_right,
                      color: AreneColors.muted,
                    ),
                    onTap: () => Navigator.pop(context, true),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (accepted != true || !context.mounted) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AreneColors.surface,
        title: const Text('Confirmer la recharge'),
        content: Text(
          '${FakeWalletRepository.rechargePackCredits} crédits · '
          '${FakeWalletRepository.rechargePackPriceFcfa} FCFA\n'
          'Paiement Mobile Money (FedaPay / KkiaPay).',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirmer'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    try {
      await ref
          .read(walletRepositoryProvider)
          .rechargeCredits(
            credits: FakeWalletRepository.rechargePackCredits,
            priceFcfa: FakeWalletRepository.rechargePackPriceFcfa,
            idempotencyKey: 'recharge-${DateTime.now().microsecondsSinceEpoch}',
          );
      ref.invalidate(walletSnapshotProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Recharge simulée avec succès.')),
        );
      }
    } on Exception catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Recharge impossible : $error')));
      }
    }
  }

  void _showHistory(
    BuildContext context,
    List<WalletTransaction> transactions,
  ) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AreneColors.surface,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AreneTokens.space16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Historique et reçus',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: AreneTokens.space12),
              for (final transaction in transactions.reversed.take(8))
                _TransactionRow(transaction: transaction),
            ],
          ),
        ),
      ),
    );
  }

  void _showGifts(BuildContext context, List<WalletTransaction> gifts) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AreneColors.surface,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AreneTokens.space16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Mes cadeaux',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: AreneTokens.space12),
              for (final gift in gifts.reversed.take(8))
                _TransactionRow(transaction: gift),
            ],
          ),
        ),
      ),
    );
  }
}

class ShopPage extends ConsumerWidget {
  const ShopPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wallet = ref.watch(walletSnapshotProvider);
    return Scaffold(
      backgroundColor: AreneColors.night,
      appBar: AppBar(
        title: const Text('Boutique'),
        leading: IconButton(
          tooltip: 'Retour',
          onPressed: () =>
              context.canPop() ? context.pop() : context.go('/portefeuille'),
          icon: const Icon(Icons.arrow_back),
        ),
      ),
      body: wallet.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => _LoadError(
          message: 'Impossible de charger la boutique : $error',
          onRetry: () => ref.invalidate(walletSnapshotProvider),
        ),
        data: (snapshot) => Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AreneTokens.space16,
                AreneTokens.space8,
                AreneTokens.space16,
                AreneTokens.space12,
              ),
              child: _ShopBalance(credits: snapshot.credits),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AreneTokens.space16,
                0,
                AreneTokens.space16,
                AreneTokens.space8,
              ),
              child: _DailyLimitSummary(recharged: snapshot.dailyRechargedFcfa),
            ),
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.symmetric(
                  horizontal: AreneTokens.space12,
                ),
                itemCount: giftCatalog.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: AreneTokens.space8,
                  mainAxisSpacing: AreneTokens.space8,
                  childAspectRatio: .67,
                ),
                itemBuilder: (context, index) {
                  final gift = giftCatalog[index];
                  return _GiftTile(
                    gift: gift,
                    onTap: () => _confirmGift(context, gift),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AreneTokens.space12,
                AreneTokens.space4,
                AreneTokens.space12,
                AreneTokens.space2,
              ),
              child: Text(
                'Prix tout compris : 1 crédit = 1 FCFA',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelSmall
                    ?.copyWith(color: AreneColors.muted),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AreneTokens.space12,
                0,
                AreneTokens.space12,
                AreneTokens.space8,
              ),
              child: Text(
                'Les cadeaux font vibrer l’arène, jamais gagner.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: AreneColors.ivory,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmGift(BuildContext context, ShopGift gift) async {
    final purchased = await showShopGiftConfirmation(
      context,
      gift,
      idempotencyKey:
          'shop-${gift.id}-${DateTime.now().microsecondsSinceEpoch}',
    );
    if (purchased == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${gift.name} ajouté à tes cadeaux envoyés.')),
      );
    }
  }
}

Future<bool?> showShopGiftConfirmation(
  BuildContext context,
  ShopGift gift, {
  required String idempotencyKey,
}) => showDialog<bool>(
  context: context,
  builder: (context) =>
      GiftPurchaseConfirmation(gift: gift, idempotencyKey: idempotencyKey),
);

class GiftPurchaseConfirmation extends ConsumerStatefulWidget {
  const GiftPurchaseConfirmation({
    super.key,
    required this.gift,
    required this.idempotencyKey,
  });

  final ShopGift gift;
  final String idempotencyKey;

  @override
  ConsumerState<GiftPurchaseConfirmation> createState() =>
      _GiftPurchaseConfirmationState();
}

class _GiftPurchaseConfirmationState
    extends ConsumerState<GiftPurchaseConfirmation> {
  var _purchasing = false;
  String? _errorMessage;

  @override
  Widget build(BuildContext context) {
    final wallet = ref.watch(walletSnapshotProvider);
    return AlertDialog(
      backgroundColor: AreneColors.surface,
      title: Text(widget.gift.name),
      content: wallet.when(
        loading: () => const SizedBox(
          height: 48,
          child: Center(child: CircularProgressIndicator()),
        ),
        error: (error, stackTrace) => Text(
          'Impossible de vérifier le solde : $error',
          style: const TextStyle(color: AreneColors.error),
        ),
        data: (snapshot) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.gift.priceFcfa == 0
                  ? 'Offrir ${widget.gift.offerLabel} : '
                        'gratuit, offert par le sponsor.'
                  : 'Offrir ${widget.gift.offerLabel} : '
                        '${formatNumber(widget.gift.creditCost)} crédits. '
                        'Il te restera '
                        '${formatNumber(snapshot.credits - widget.gift.creditCost)} crédits.',
            ),
            const SizedBox(height: AreneTokens.space8),
            Text('+${widget.gift.energyGain} % d’énergie pour ton camp'),
            const SizedBox(height: AreneTokens.space8),
            Text(
              'Prix tout compris : 1 crédit = 1 FCFA',
              style: Theme.of(context).textTheme.labelSmall
                  ?.copyWith(color: AreneColors.muted),
            ),
            if (snapshot.credits < widget.gift.creditCost) ...[
              const SizedBox(height: AreneTokens.space8),
              Text(
                'Solde insuffisant pour ce cadeau.',
                style: const TextStyle(color: AreneColors.error),
              ),
            ],
            if (_errorMessage != null) ...[
              const SizedBox(height: AreneTokens.space8),
              Text(
                _errorMessage!,
                style: const TextStyle(color: AreneColors.error),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _purchasing ? null : () => Navigator.pop(context, false),
          child: const Text('Annuler'),
        ),
        FilledButton(
          onPressed: _purchasing || !wallet.hasValue ? null : _confirmPurchase,
          child: _purchasing
              ? const SizedBox.square(
                  dimension: AreneTokens.iconSize,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Confirmer'),
        ),
      ],
    );
  }

  Future<void> _confirmPurchase() async {
    setState(() {
      _purchasing = true;
      _errorMessage = null;
    });
    try {
      await ref
          .read(walletRepositoryProvider)
          .purchaseGift(
            gift: widget.gift,
            idempotencyKey: widget.idempotencyKey,
          );
      ref.invalidate(walletSnapshotProvider);
      if (mounted) Navigator.pop(context, true);
    } on Exception catch (error) {
      if (mounted) {
        setState(() {
          _purchasing = false;
          _errorMessage = error.toString().replaceFirst('Bad state: ', '');
        });
      }
    }
  }
}

class _WalletBalanceCard extends StatelessWidget {
  const _WalletBalanceCard({required this.credits, required this.onRecharge});

  final int credits;
  final VoidCallback onRecharge;

  @override
  Widget build(BuildContext context) => AreneCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Solde disponible', style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height: AreneTokens.space8),
        Row(
          children: [
            Image.asset(
              AreneImages.icones.pieceCredit,
              width: 48,
              height: 48,
              semanticLabel: 'Pièce de crédit',
            ),
            const SizedBox(width: AreneTokens.space8),
            Expanded(
              child: Text(
                '${formatNumber(credits)} crédits',
                style: Theme.of(context).textTheme.displaySmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        const SizedBox(height: AreneTokens.space12),
        NeonButton(label: 'Recharger', onPressed: onRecharge),
        const SizedBox(height: AreneTokens.space8),
        const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.account_balance_wallet_outlined, color: AreneColors.campB, size: 20),
            SizedBox(width: AreneTokens.space4),
            Text('Mobile Money · FedaPay / KkiaPay'),
          ],
        ),
      ],
    ),
  );
}

class _ShopBalance extends StatelessWidget {
  const _ShopBalance({required this.credits});

  final int credits;

  @override
  Widget build(BuildContext context) => AreneCard(
    padding: const EdgeInsets.symmetric(
      vertical: AreneTokens.space8,
      horizontal: AreneTokens.space12,
    ),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Image.asset(
          AreneImages.icones.pieceCredit,
          width: 32,
          height: 32,
          semanticLabel: 'Pièce de crédit',
        ),
        const SizedBox(width: AreneTokens.space8),
        Text(
          '${formatNumber(credits)} crédits',
          style: Theme.of(context).textTheme.titleMedium,
        ),
      ],
    ),
  );
}

class _DailyLimitCard extends StatelessWidget {
  const _DailyLimitCard({required this.recharged});

  final int recharged;

  @override
  Widget build(BuildContext context) => AreneCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Plafond des recharges du jour',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: AreneTokens.space4),
        Text(
          '${formatNumber(recharged)} / '
          '${formatNumber(dailySpendingLimitFcfa)} FCFA',
          style: Theme.of(context).textTheme.bodyLarge,
        ),
        const SizedBox(height: AreneTokens.space8),
        LinearProgressIndicator(
          value: (recharged / dailySpendingLimitFcfa).clamp(0, 1),
          color: AreneColors.action,
          backgroundColor: AreneColors.raised,
          minHeight: 6,
        ),
      ],
    ),
  );
}

class _DailyLimitSummary extends StatelessWidget {
  const _DailyLimitSummary({required this.recharged});

  final int recharged;

  @override
  Widget build(BuildContext context) => AreneCard(
    padding: const EdgeInsets.symmetric(
      horizontal: AreneTokens.space12,
      vertical: AreneTokens.space8,
    ),
    child: Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Plafond recharges',
                style: Theme.of(context).textTheme.labelMedium,
              ),
            ),
            Text(
              '${formatNumber(recharged)} / '
              '${formatNumber(dailySpendingLimitFcfa)} FCFA',
              style: Theme.of(context).textTheme.labelMedium,
            ),
          ],
        ),
        const SizedBox(height: AreneTokens.space6),
        LinearProgressIndicator(
          value: (recharged / dailySpendingLimitFcfa).clamp(0, 1),
          color: AreneColors.action,
          backgroundColor: AreneColors.raised,
          minHeight: 4,
        ),
      ],
    ),
  );
}

class _WalletLink extends StatelessWidget {
  const _WalletLink({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => AreneCard(
    padding: const EdgeInsets.symmetric(
      horizontal: AreneTokens.space12,
      vertical: AreneTokens.space4,
    ),
    child: Material(
      color: AreneColors.surface,
      borderRadius: BorderRadius.circular(AreneTokens.radiusSmall),
      child: ListTile(
        leading: Icon(icon, color: AreneColors.ivory),
        title: Text(label),
        trailing: const Icon(Icons.chevron_right, color: AreneColors.muted),
        onTap: onTap,
      ),
    ),
  );
}

class _TransactionRow extends StatelessWidget {
  const _TransactionRow({required this.transaction});

  final WalletTransaction transaction;

  @override
  Widget build(BuildContext context) => ListTile(
    dense: true,
    contentPadding: EdgeInsets.zero,
    title: Text(transaction.description),
    subtitle: Text(
      '${_dateLabel(transaction.createdAt)} · Reçu ${transaction.receiptNumber}',
    ),
    trailing: Text(
      transaction.amountFcfa == 0
          ? 'Gratuit'
          : '${formatNumber(transaction.amountFcfa)} FCFA',
      style: Theme.of(context).textTheme.labelMedium?.copyWith(
        color: transaction.kind == WalletOperationKind.recharge
            ? AreneColors.success
            : AreneColors.gold,
      ),
    ),
  );
}

class _GiftTile extends StatelessWidget {
  const _GiftTile({required this.gift, required this.onTap});

  final ShopGift gift;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final glowColor = switch (gift.glowColor) {
      GiftGlowColor.orange => AreneColors.action,
      GiftGlowColor.blue => AreneColors.campB,
      GiftGlowColor.gold => AreneColors.gold,
    };
    final radius = BorderRadius.circular(AreneTokens.radiusCard);
    final animations = gift.lightsUpArena
        ? const {GlowImageAnimation.respire, GlowImageAnimation.reflet}
        : const <GlowImageAnimation>{};

    return Container(
      padding: const EdgeInsets.all(AreneTokens.space4),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AreneColors.raised, AreneColors.surface],
        ),
        border: Border.all(
          color: glowColor.withValues(alpha: gift.lightsUpArena ? .85 : .55),
        ),
        borderRadius: radius,
        boxShadow: gift.lightsUpArena
            ? [
                BoxShadow(
                  color: AreneColors.gold.withValues(alpha: .24),
                  blurRadius: 12,
                ),
              ]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              GlowImage(
                image: gift.image,
                size: 72,
                glowColor: glowColor,
                semanticLabel: gift.name,
                intensite: .9,
                animations: animations,
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  gift.shopLabel,
                  maxLines: 1,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(height: AreneTokens.space2),
              Text(
                gift.priceFcfa == 0
                    ? 'Gratuit'
                    : '${formatNumber(gift.creditCost)} crédits',
                maxLines: 1,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AreneColors.gold,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(AreneTokens.space16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AreneColors.error),
          ),
          TextButton(onPressed: onRetry, child: const Text('Réessayer')),
        ],
      ),
    ),
  );
}

String _dateLabel(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/'
    '${date.month.toString().padLeft(2, '0')}/${date.year}';
