import 'package:flutter/material.dart';

import '../../../core/design/arene_colors.dart';
import '../../../core/design/tokens.dart';
import '../../../core/widgets/arene_card.dart';

class AccountSecurityPage extends StatefulWidget {
  const AccountSecurityPage({super.key, this.hasPassword = true});

  final bool hasPassword;

  @override
  State<AccountSecurityPage> createState() => _AccountSecurityPageState();
}

class _AccountSecurityPageState extends State<AccountSecurityPage> {
  String _email = 'maya@example.com';
  String? _phone;
  late bool _hasPassword;
  bool _googleLinked = true;
  bool _facebookLinked = false;
  bool _twoFactorEnabled = false;
  bool _alertHandled = false;
  bool _deletionRequested = false;
  final List<_ConnectedDevice> _devices = [
    _ConnectedDevice(
      name: 'Tecno Spark',
      lastSeen: 'À l’instant',
      current: true,
    ),
    _ConnectedDevice(name: 'Infinix Hot 11', lastSeen: 'Hier à 18 h 42'),
    _ConnectedDevice(
      name: 'Samsung Galaxy A14',
      lastSeen: 'Aujourd’hui à 09 h 15',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _hasPassword = widget.hasPassword;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AreneColors.night,
      appBar: AppBar(
        leading: const BackButton(),
        title: const Text('Compte et sécurité'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AreneTokens.space16),
        children: [
          _sectionTitle(context, 'Tes coordonnées'),
          AreneCard(
            child: Column(
              children: [
                _SecurityRow(
                  icon: Icons.email_outlined,
                  title: 'Mon e-mail',
                  value: _email,
                  status: 'Vérifié · ✓',
                  action: 'Changer',
                  onPressed: _changeEmail,
                ),
                const Divider(height: AreneTokens.space24),
                _SecurityRow(
                  icon: Icons.phone_outlined,
                  title: 'Mon téléphone',
                  value: _phone ?? 'Facultatif',
                  action: _phone == null ? 'Ajouter' : 'Changer',
                  onPressed: _changePhone,
                ),
                const Divider(height: AreneTokens.space24),
                _SecurityRow(
                  icon: Icons.password_outlined,
                  title: 'Mot de passe',
                  value: _hasPassword ? 'Protégé' : 'Connexion sociale',
                  action: _hasPassword ? 'Changer' : 'Créer',
                  onPressed: _changePassword,
                ),
              ],
            ),
          ),
          const SizedBox(height: AreneTokens.space20),
          _sectionTitle(context, 'Comptes liés'),
          AreneCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                _ProviderRow(
                  name: 'Google',
                  linked: _googleLinked,
                  onPressed: () => _toggleProvider('google'),
                ),
                const Divider(height: 1),
                _ProviderRow(
                  name: 'Facebook',
                  linked: _facebookLinked,
                  onPressed: () => _toggleProvider('facebook'),
                ),
              ],
            ),
          ),
          const SizedBox(height: AreneTokens.space20),
          _sectionTitle(context, 'Appareils connectés'),
          AreneCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (final device in _devices) ...[
                  ListTile(
                    leading: Icon(
                      device.current ? Icons.phone_android : Icons.devices,
                      color: device.current
                          ? AreneColors.action
                          : AreneColors.muted,
                    ),
                    title: Text(device.name),
                    subtitle: Text(
                      '${device.current ? 'Cet appareil' : device.lastSeen} · ${device.current ? device.lastSeen : 'Android'}',
                    ),
                    trailing: device.current
                        ? const Icon(
                            Icons.check_circle,
                            color: AreneColors.success,
                          )
                        : IconButton(
                            tooltip: 'Déconnecter ${device.name}',
                            icon: const Icon(Icons.logout),
                            onPressed: () => _disconnectDevice(device),
                          ),
                  ),
                  if (device != _devices.last) const Divider(height: 1),
                ],
                if (_devices.where((device) => !device.current).isNotEmpty)
                  TextButton.icon(
                    onPressed: _disconnectOtherDevices,
                    icon: const Icon(Icons.logout),
                    label: const Text('Déconnecter tous les autres appareils'),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AreneTokens.space20),
          _sectionTitle(context, 'Vérification en deux étapes'),
          AreneCard(
            padding: EdgeInsets.zero,
            child: Material(
              color: AreneColors.surface,
              child: SwitchListTile(
                title: const Text('Code envoyé par e-mail'),
                subtitle: Text(
                  _twoFactorEnabled
                      ? 'Activée sur les nouveaux appareils'
                      : 'Facultative pour ton compte',
                ),
                value: _twoFactorEnabled,
                onChanged: (value) => setState(() => _twoFactorEnabled = value),
              ),
            ),
          ),
          const SizedBox(height: AreneTokens.space20),
          _sectionTitle(context, 'Alertes de sécurité'),
          if (!_alertHandled)
            AreneCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Nouvelle connexion sur un Samsung Galaxy A14 : est-ce toi ?',
                  ),
                  const SizedBox(height: AreneTokens.space8),
                  TextButton(
                    onPressed: _reportUnknownDevice,
                    child: const Text('Ce n’est pas moi'),
                  ),
                ],
              ),
            )
          else
            const AreneCard(
              child: Text(
                'Appareil déconnecté. Change ton mot de passe sans attendre.',
              ),
            ),
          const SizedBox(height: AreneTokens.space20),
          _sectionTitle(context, 'Données personnelles'),
          AreneCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'La suppression désactive ton compte tout de suite. Tu peux revenir dans les 30 jours.',
                ),
                const SizedBox(height: AreneTokens.space8),
                TextButton(
                  onPressed: _deletionRequested
                      ? _restoreDeletion
                      : _confirmDeletion,
                  style: TextButton.styleFrom(
                    foregroundColor: AreneColors.error,
                  ),
                  child: Text(
                    _deletionRequested
                        ? 'Restaurer mon compte'
                        : 'Supprimer mon compte',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AreneTokens.space24),
        ],
      ),
    );
  }

  Widget _sectionTitle(BuildContext context, String title) => Padding(
    padding: const EdgeInsets.only(
      left: AreneTokens.space4,
      bottom: AreneTokens.space8,
    ),
    child: Text(title, style: Theme.of(context).textTheme.titleSmall),
  );

  Future<void> _changeEmail() async {
    var email = _email;
    var code = '';
    var confirmation = '';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Changer d’e-mail'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              initialValue: _email,
              keyboardType: TextInputType.emailAddress,
              onChanged: (value) => email = value,
              decoration: const InputDecoration(labelText: 'Nouvelle adresse'),
            ),
            const SizedBox(height: AreneTokens.space8),
            const Text('Un code sera envoyé à cette adresse.'),
            TextFormField(
              keyboardType: TextInputType.number,
              onChanged: (value) => code = value,
              decoration: const InputDecoration(labelText: 'Code à 6 chiffres'),
            ),
            TextFormField(
              obscureText: true,
              onChanged: (value) => confirmation = value,
              decoration: const InputDecoration(
                labelText: 'Mot de passe ou code de confirmation',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(
              context,
              email.contains('@') &&
                  RegExp(r'^\d{6}$').hasMatch(code) &&
                  confirmation.isNotEmpty,
            ),
            child: const Text('Confirmer'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      setState(() => _email = email.trim());
      _showMessage('Nouvelle adresse vérifiée.');
    }
  }

  Future<void> _changePhone() async {
    final phone = await _askForValue(
      title: _phone == null ? 'Ajouter un téléphone' : 'Changer de téléphone',
      label: 'Téléphone (facultatif)',
      initialValue: _phone ?? '',
      keyboardType: TextInputType.phone,
      action: 'Enregistrer',
    );
    if (phone != null && mounted) {
      setState(() => _phone = phone.trim().isEmpty ? null : phone.trim());
    }
  }

  Future<void> _changePassword() async {
    var oldPassword = '';
    var newPassword = '';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          _hasPassword ? 'Changer de mot de passe' : 'Créer un mot de passe',
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_hasPassword)
              TextFormField(
                obscureText: true,
                onChanged: (value) => oldPassword = value,
                decoration: const InputDecoration(
                  labelText: 'Ancien mot de passe',
                ),
              ),
            TextFormField(
              obscureText: true,
              onChanged: (value) => newPassword = value,
              decoration: const InputDecoration(
                labelText: 'Nouveau mot de passe',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(
              context,
              newPassword.length >= 8 &&
                  (!_hasPassword || oldPassword.isNotEmpty),
            ),
            child: const Text('Enregistrer'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      setState(() => _hasPassword = true);
      _showMessage('Mot de passe mis à jour.');
    }
  }

  Future<void> _toggleProvider(String provider) async {
    final linked = provider == 'google' ? _googleLinked : _facebookLinked;
    final otherLinked = provider == 'google' ? _facebookLinked : _googleLinked;
    if (linked && !_hasPassword && !otherLinked) {
      _showMessage('Garde au moins un moyen de te connecter.');
      return;
    }
    if (linked && !await _confirmSecurityAction('Délier $provider')) return;
    if (!mounted) return;
    setState(() {
      if (provider == 'google') {
        _googleLinked = !_googleLinked;
      } else {
        _facebookLinked = !_facebookLinked;
      }
    });
    _showMessage(linked ? '$provider délié.' : '$provider lié.');
  }

  Future<bool> _confirmSecurityAction(String action) async {
    var credential = '';
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text('$action ?'),
            content: TextFormField(
              obscureText: true,
              onChanged: (value) => credential = value,
              decoration: const InputDecoration(
                labelText: 'Mot de passe ou code de confirmation',
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Annuler'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, credential.isNotEmpty),
                child: const Text('Confirmer'),
              ),
            ],
          ),
        ) ??
        false;
  }

  Future<void> _disconnectDevice(_ConnectedDevice device) async {
    final confirmed = await _confirm(
      'Déconnecter cet appareil ?',
      '${device.name} devra se reconnecter.',
    );
    if (confirmed && mounted) {
      setState(() => _devices.remove(device));
    }
  }

  Future<void> _disconnectOtherDevices() async {
    final confirmed = await _confirm(
      'Déconnecter les autres appareils ?',
      'Leurs sessions seront révoquées.',
    );
    if (confirmed && mounted) {
      setState(() => _devices.removeWhere((device) => !device.current));
    }
  }

  Future<void> _reportUnknownDevice() async {
    final confirmed = await _confirm(
      'Déconnecter cet appareil ?',
      'Nous le déconnecterons et t’inviterons à changer ton mot de passe.',
    );
    if (confirmed && mounted) {
      setState(() {
        _alertHandled = true;
        _devices.removeWhere((device) => device.name == 'Samsung Galaxy A14');
      });
    }
  }

  Future<void> _confirmDeletion() async {
    var pseudo = '';
    var confirmation = '';
    var codeRequested = false;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Supprimer mon compte ?'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Retape ton pseudo pour confirmer.'),
              TextFormField(
                onChanged: (value) => pseudo = value,
                decoration: const InputDecoration(labelText: 'Pseudo'),
              ),
              TextFormField(
                obscureText: !codeRequested,
                onChanged: (value) => confirmation = value,
                decoration: InputDecoration(
                  labelText: codeRequested
                      ? 'Code reçu par e-mail'
                      : 'Mot de passe ou code reçu',
                ),
              ),
              TextButton(
                onPressed: () => setDialogState(() => codeRequested = true),
                child: Text(
                  codeRequested
                      ? 'Code envoyé à ton e-mail'
                      : 'Recevoir un code',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(
                context,
                pseudo == 'MayaStyle' && confirmation.isNotEmpty,
              ),
              child: const Text('Confirmer la suppression'),
            ),
          ],
        ),
      ),
    );
    if (confirmed == true && mounted) {
      setState(() => _deletionRequested = true);
      _showMessage('Compte désactivé. Tu peux revenir dans les 30 jours.');
    }
  }

  Future<void> _restoreDeletion() async {
    final confirmed = await _confirm(
      'Restaurer ton compte ?',
      'Tu peux annuler la suppression pendant 30 jours.',
    );
    if (confirmed && mounted) {
      setState(() => _deletionRequested = false);
      _showMessage('Ton compte est restauré.');
    }
  }

  Future<String?> _askForValue({
    required String title,
    required String label,
    required String initialValue,
    required TextInputType keyboardType,
    required String action,
  }) {
    var value = initialValue;
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: TextFormField(
          initialValue: initialValue,
          keyboardType: keyboardType,
          onChanged: (input) => value = input,
          decoration: InputDecoration(labelText: label),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, value),
            child: Text(action),
          ),
        ],
      ),
    );
  }

  Future<bool> _confirm(String title, String message) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(title),
          content: Text(message),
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
      ) ??
      false;

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}

class CreatorVerificationPage extends StatefulWidget {
  const CreatorVerificationPage({
    super.key,
    this.initialStatus = CreatorVerificationStatus.notRequested,
    this.refusalReason,
  });

  final CreatorVerificationStatus initialStatus;
  final String? refusalReason;

  @override
  State<CreatorVerificationPage> createState() =>
      _CreatorVerificationPageState();
}

class _CreatorVerificationPageState extends State<CreatorVerificationPage> {
  final _socialLinks = TextEditingController();
  final _followerCount = TextEditingController();
  final _presentation = TextEditingController();
  late var _status = widget.initialStatus;

  bool get _submitted => _status != CreatorVerificationStatus.notRequested;

  @override
  void dispose() {
    _socialLinks.dispose();
    _followerCount.dispose();
    _presentation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AreneColors.night,
      appBar: AppBar(
        leading: const BackButton(),
        title: const Text('Vérification créateur'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AreneTokens.space16),
        children: [
          AreneCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.shield_outlined, color: AreneColors.action),
                const SizedBox(height: AreneTokens.space12),
                Text(
                  _statusTitle,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: AreneTokens.space8),
                Text(_statusDescription),
              ],
            ),
          ),
          if (!_submitted) ...[
            const SizedBox(height: AreneTokens.space16),
            TextField(
              controller: _socialLinks,
              maxLines: 3,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Liens vers tes autres réseaux',
                hintText: 'https://…',
              ),
            ),
            const SizedBox(height: AreneTokens.space12),
            TextField(
              controller: _followerCount,
              keyboardType: TextInputType.number,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(labelText: 'Nombre d’abonnés'),
            ),
            const SizedBox(height: AreneTokens.space12),
            TextField(
              controller: _presentation,
              maxLines: 4,
              maxLength: 500,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Présente-toi en quelques mots',
              ),
            ),
            const SizedBox(height: AreneTokens.space8),
            const AreneCard(
              child: Text(
                'Nous ne demandons et ne conservons aucune pièce d’identité dans l’application.',
              ),
            ),
            const SizedBox(height: AreneTokens.space16),
            FilledButton(
              onPressed: _canSubmit ? _submit : null,
              child: const Text('Envoyer ma demande'),
            ),
          ],
        ],
      ),
    );
  }

  bool get _canSubmit =>
      _socialLinks.text.trim().isNotEmpty &&
      int.tryParse(_followerCount.text.trim()) != null &&
      _presentation.text.trim().isNotEmpty;

  String get _statusTitle => switch (_status) {
    CreatorVerificationStatus.notRequested => 'Demander la vérification',
    CreatorVerificationStatus.pending => 'Demande envoyée',
    CreatorVerificationStatus.verified => 'Créateur vérifié',
    CreatorVerificationStatus.rejected => 'Demande refusée',
  };

  String get _statusDescription => switch (_status) {
    CreatorVerificationStatus.notRequested => 'Le bouclier d’Arène confirme l’identité d’un créateur. Nous vérifions les informations hors de l’application.',
    CreatorVerificationStatus.pending => 'Notre équipe étudie ta demande. La vérification se fait hors de l’application.',
    CreatorVerificationStatus.verified =>
      'Ton identité a été vérifiée par l’équipe Arène.',
    CreatorVerificationStatus.rejected =>
      widget.refusalReason?.trim().isNotEmpty == true
          ? 'Demande refusée : ${widget.refusalReason}'
          : 'Ta demande a été refusée. Contacte l’équipe Arène pour connaître la raison.',
  };

  void _submit() => setState(() => _status = CreatorVerificationStatus.pending);
}

enum CreatorVerificationStatus { notRequested, pending, verified, rejected }

class _ConnectedDevice {
  const _ConnectedDevice({
    required this.name,
    required this.lastSeen,
    this.current = false,
  });

  final String name;
  final String lastSeen;
  final bool current;
}

class _SecurityRow extends StatelessWidget {
  const _SecurityRow({
    required this.icon,
    required this.title,
    required this.value,
    required this.action,
    required this.onPressed,
    this.status,
  });

  final IconData icon;
  final String title;
  final String value;
  final String action;
  final String? status;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: EdgeInsets.zero,
    leading: Icon(icon, color: AreneColors.muted),
    title: Text(title),
    subtitle: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(value),
        if (status != null)
          Text(status!, style: const TextStyle(color: AreneColors.success)),
      ],
    ),
    trailing: TextButton(onPressed: onPressed, child: Text(action)),
  );
}

class _ProviderRow extends StatelessWidget {
  const _ProviderRow({
    required this.name,
    required this.linked,
    required this.onPressed,
  });

  final String name;
  final bool linked;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => ListTile(
    title: Text(name),
    subtitle: Text(linked ? 'Compte lié' : 'Non lié'),
    trailing: TextButton(
      onPressed: onPressed,
      child: Text(linked ? 'Délier' : 'Lier'),
    ),
  );
}
