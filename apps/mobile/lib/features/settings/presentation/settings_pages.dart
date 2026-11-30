import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/arene_features.dart';
import '../../../core/design/arene_colors.dart';
import '../../../core/design/tokens.dart';
import '../../../core/widgets/arene_card.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  var _votesVisibleToFollowers = false;
  var _lightDataMode = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AreneColors.night,
      appBar: AppBar(
        leading: const BackButton(),
        title: const Text('Paramètres'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AreneTokens.space16),
        children: [
          AreneCard(
            child: Row(
              children: [
                const CircleAvatar(
                  radius: 31,
                  backgroundColor: AreneColors.action,
                  child: Text('M'),
                ),
                const SizedBox(width: AreneTokens.space12),
                Expanded(
                  child: Text(
                    'Mon profil',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                TextButton(
                  onPressed: () => context.go('/profil'),
                  child: const Text('Modifier'),
                ),
              ],
            ),
          ),
          const SizedBox(height: AreneTokens.space12),
          _SettingsLink(
            icon: Icons.lock_outline,
            label: 'Compte et sécurité',
            onTap: _showAccountInfo,
          ),
          _SettingsLink(
            icon: Icons.notifications_none,
            label: 'Notifications',
            onTap: () => context.push('/notifications'),
          ),
          AreneCard(
            padding: EdgeInsets.zero,
            child: Material(
              color: AreneColors.surface,
              borderRadius: BorderRadius.circular(AreneTokens.radiusCard),
              child: ExpansionTile(
                leading: const Icon(Icons.shield_outlined),
                title: const Text('Confidentialité'),
                childrenPadding: const EdgeInsets.fromLTRB(
                  AreneTokens.space16,
                  0,
                  AreneTokens.space16,
                  AreneTokens.space12,
                ),
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Qui peut voir mes votes'),
                    subtitle: Text(
                      _votesVisibleToFollowers ? 'Mes abonnés' : 'Personne',
                    ),
                    value: _votesVisibleToFollowers,
                    onChanged: (value) =>
                        setState(() => _votesVisibleToFollowers = value),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Comptes bloqués'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: _showBlockedAccounts,
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Mes signalements'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: _showReports,
                  ),
                ],
              ),
            ),
          ),
          _SettingsLink(
            icon: Icons.account_balance_wallet_outlined,
            label: 'Paiements et portefeuille',
            onTap: () => context.push('/portefeuille'),
          ),
          AreneCard(
            padding: EdgeInsets.zero,
            child: Material(
              color: AreneColors.surface,
              borderRadius: BorderRadius.circular(AreneTokens.radiusCard),
              child: SwitchListTile(
                secondary: const Icon(Icons.data_saver_on_outlined),
                title: const Text('Données mobiles'),
                subtitle: const Text('Mode léger'),
                value: _lightDataMode,
                onChanged: (value) => setState(() => _lightDataMode = value),
              ),
            ),
          ),
          if (AreneFeatures.helpCenter)
            _SettingsLink(
              icon: Icons.help_outline,
              label: 'Aide et support',
              onTap: () => context.push('/aide'),
            ),
          _SettingsLink(
            icon: Icons.info_outline,
            label: 'À propos d’Arène',
            onTap: _showAbout,
          ),
          const SizedBox(height: AreneTokens.space24),
          OutlinedButton.icon(
            onPressed: _confirmSignOut,
            icon: const Icon(Icons.logout, color: AreneColors.error),
            label: const Text(
              'Se déconnecter',
              style: TextStyle(color: AreneColors.error),
            ),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(AreneTokens.buttonHeight),
              side: const BorderSide(color: AreneColors.line),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmSignOut() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Se déconnecter ?'),
        content: const Text('Tu pourras te reconnecter à tout moment.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Se déconnecter'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) context.go('/connexion');
  }

  void _showAccountInfo() {
    context.push('/securite');
  }

  void _showBlockedAccounts() {
    _showInfoDialog('Comptes bloqués', 'Aucun compte bloqué pour le moment.');
  }

  void _showReports() {
    _showInfoDialog(
      'Mes signalements',
      'Retrouve ici le suivi de tes signalements.',
    );
  }

  void _showAbout() {
    _showInfoDialog('À propos d’Arène', 'Arène · Version de prévisualisation');
  }

  void _showInfoDialog(String title, String message) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Fermer'),
          ),
        ],
      ),
    );
  }
}

class _SettingsLink extends StatelessWidget {
  const _SettingsLink({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AreneTokens.space8),
      child: AreneCard(
        padding: EdgeInsets.zero,
        child: Material(
          color: AreneColors.surface,
          borderRadius: BorderRadius.circular(AreneTokens.radiusCard),
          child: ListTile(
            leading: Icon(icon),
            title: Text(label),
            trailing: const Icon(Icons.chevron_right, color: AreneColors.muted),
            onTap: onTap,
          ),
        ),
      ),
    );
  }
}
