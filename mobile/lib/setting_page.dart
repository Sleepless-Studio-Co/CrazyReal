import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'admin/admin_page.dart';
import 'admin/challenge_ideas_page.dart';
import 'admin/reported_posts_page.dart';
import 'admin/reported_moderation_page.dart';
import 'auth/auth_service.dart';
import 'blocked_users_page.dart';
import 'l10n/app_localizations.dart';
import 'locale_notifier.dart';
import 'theme_notifier.dart';
import 'services/api_exception.dart';
import 'widgets/paper.dart';

class SettingPage extends StatefulWidget {
  const SettingPage({
    super.key,
    required this.onLoggedOut,
    required this.onUnauthorized,
  });

  final VoidCallback onLoggedOut;
  final VoidCallback onUnauthorized;

  @override
  State<SettingPage> createState() => _SettingPageState();
}

class _SettingPageState extends State<SettingPage> {
  final _authService = AuthService();
  bool _isPrivate = false;
  bool _isAdmin = false;
  bool _isPrivacySaving = false;
  bool _isNotificationsSaving = false;
  bool _notifyGroupMessages = true;
  bool _notifyChallengeReminders = true;
  bool _notifyFriendRequests = true;
  bool _notifyNewChallenges = true;
  bool _isDeleting = false;

  @override
  void initState() {
    super.initState();
    _loadUser();
  }

  Future<void> _loadUser() async {
    _applyUser(await _authService.getUser());

    // Le rôle n'est renvoyé que par /auth/me : on rafraîchit le profil pour
    // savoir si l'entrée d'administration doit apparaître.
    try {
      _applyUser(await _authService.fetchProfile());
    } catch (_) {
      // Hors ligne : on garde ce que le cache local nous a donné.
    }
  }

  void _applyUser(Map<String, dynamic>? user) {
    if (user == null || !mounted) return;
    setState(() {
      _isPrivate = user['isPrivate'] == true;
      _isAdmin = user['role'] == 'ADMIN';
      _notifyGroupMessages = user['notifyGroupMessages'] != false;
      _notifyChallengeReminders = user['notifyChallengeReminders'] != false;
      _notifyFriendRequests = user['notifyFriendRequests'] != false;
      _notifyNewChallenges = user['notifyNewChallenges'] != false;
    });
  }

  void _openAdmin() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AdminPage(onUnauthorized: widget.onUnauthorized),
      ),
    );
  }

  void _openChallengeIdeas() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ChallengeIdeasPage(
          onUnauthorized: widget.onUnauthorized,
        ),
      ),
    );
  }

  void _openReportedPosts() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ReportedModerationPage(
          onUnauthorized: widget.onUnauthorized,
        ),
      ),
    );
  }

  void _openBlockedUsers() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const BlockedUsersPage()),
    );
  }

  Future<void> _togglePrivacy(bool value) async {
    setState(() => _isPrivacySaving = true);
    try {
      final result = await _authService.updatePrivacy(value);
      final u = result['user'];
      if (mounted) {
        setState(() {
          _isPrivate = u is Map ? (u['isPrivate'] == true) : value;
        });
      }
    } on UnauthorizedException {
      if (mounted) widget.onUnauthorized();
    } catch (e) {
      _showError(e.toString());
    } finally {
      if (mounted) setState(() => _isPrivacySaving = false);
    }
  }

  Future<void> _toggleNotification(String name, bool value) async {
    final previous = <String, bool>{
      'groupMessages': _notifyGroupMessages,
      'challengeReminders': _notifyChallengeReminders,
      'friendRequests': _notifyFriendRequests,
      'newChallenges': _notifyNewChallenges,
    }[name]!;
    setState(() {
      if (name == 'groupMessages') _notifyGroupMessages = value;
      if (name == 'challengeReminders') _notifyChallengeReminders = value;
      if (name == 'friendRequests') _notifyFriendRequests = value;
      if (name == 'newChallenges') _notifyNewChallenges = value;
      _isNotificationsSaving = true;
    });
    try {
      final result = await _authService.updateNotificationPreferences(
        notifyGroupMessages: _notifyGroupMessages,
        notifyChallengeReminders: _notifyChallengeReminders,
        notifyFriendRequests: _notifyFriendRequests,
        notifyNewChallenges: _notifyNewChallenges,
      );
      _applyUser(result['user'] is Map<String, dynamic>
          ? result['user'] as Map<String, dynamic>
          : null);
    } on UnauthorizedException {
      if (mounted) widget.onUnauthorized();
    } catch (e) {
      if (mounted) {
        setState(() {
          if (name == 'groupMessages') _notifyGroupMessages = previous;
          if (name == 'challengeReminders') {
            _notifyChallengeReminders = previous;
          }
          if (name == 'friendRequests') _notifyFriendRequests = previous;
          if (name == 'newChallenges') _notifyNewChallenges = previous;
        });
        _showError(e.toString());
      }
    } finally {
      if (mounted) setState(() => _isNotificationsSaving = false);
    }
  }

  Future<void> _deleteAccount() async {
    if (!await confirmAccountDeletion(context) || !mounted) return;

    setState(() => _isDeleting = true);
    try {
      await _authService.deleteAccount();
      if (mounted) widget.onLoggedOut();
    } on UnauthorizedException {
      if (mounted) widget.onUnauthorized();
    } catch (e) {
      _showError(e.toString());
      if (mounted) setState(() => _isDeleting = false);
    }
  }

  Future<void> _showLanguagePicker() async {
    final l10n = AppLocalizations.of(context)!;
    final current = appLocale.value.languageCode;
    await showDialog<void>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(l10n.selectLanguage),
        children: [
          _LangOption(code: 'en', label: l10n.english, current: current),
          _LangOption(code: 'fr', label: l10n.french, current: current),
        ],
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> _showThemePicker() async {
    final l10n = AppLocalizations.of(context)!;
    await showDialog<void>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(l10n.theme),
        children: [
          _ThemeOption(
            mode: ThemeMode.system,
            label: l10n.themeSystem,
            current: appThemeMode.value,
          ),
          _ThemeOption(
            mode: ThemeMode.light,
            label: l10n.themeLight,
            current: appThemeMode.value,
          ),
          _ThemeOption(
            mode: ThemeMode.dark,
            label: l10n.themeDark,
            current: appThemeMode.value,
          ),
        ],
      ),
    );
    if (mounted) setState(() {});
  }

  void _showHelp() {
    final l10n = AppLocalizations.of(context)!;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.helpCenter),
        content: Text(l10n.helpInfo),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final langLabel =
        appLocale.value.languageCode == 'fr' ? l10n.french : l10n.english;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          l10n.settings,
          style: GoogleFonts.dmSerifDisplay(
            color: Theme.of(context).colorScheme.onSurface,
            fontSize: 22,
          ),
        ),
        backgroundColor: Theme.of(context).colorScheme.surface,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          if (_isAdmin) ...[
            _SectionHeader(l10n.administration),
            _SettingCard(children: [
              _NavTile(
                icon: Icons.shield_outlined,
                title: l10n.administration,
                subtitle: l10n.administrationDesc,
                onTap: _openAdmin,
              ),
              _NavTile(
                icon: Icons.lightbulb_outline,
                title: l10n.adminChallengeIdeasTitle,
                subtitle: l10n.adminChallengeIdeasDesc,
                onTap: _openChallengeIdeas,
              ),
              _NavTile(
                icon: Icons.flag_outlined,
                title: l10n.adminReportedPostsTitle,
                subtitle: l10n.adminReportedPostsDesc,
                onTap: _openReportedPosts,
              ),
            ]),
            const SizedBox(height: 16),
          ],
          _SectionHeader(l10n.account),
          _SettingCard(children: [
            _SwitchTile(
              icon: _isPrivate ? Icons.lock_outline : Icons.public,
              title: _isPrivate ? l10n.privateAccount : l10n.publicAccount,
              subtitle:
                  _isPrivate ? l10n.privateAccountDesc : l10n.publicAccountDesc,
              value: _isPrivate,
              loading: _isPrivacySaving,
              onChanged: _togglePrivacy,
            ),
          ]),
          const SizedBox(height: 16),
          _SectionHeader(l10n.privacy),
          _SettingCard(children: [
            _NavTile(
              icon: Icons.block,
              title: l10n.blockedUsers,
              onTap: _openBlockedUsers,
            ),
          ]),
          const SizedBox(height: 16),
          _SectionHeader(l10n.notifications),
          _SettingCard(children: [
            _SwitchTile(
              icon: Icons.groups_outlined,
              title: l10n.notificationGroupMessages,
              value: _notifyGroupMessages,
              loading: _isNotificationsSaving,
              onChanged: (value) => _toggleNotification('groupMessages', value),
            ),
            _SwitchTile(
              icon: Icons.alarm_outlined,
              title: l10n.notificationChallengeReminders,
              subtitle: l10n.notificationChallengeRemindersDesc,
              value: _notifyChallengeReminders,
              loading: _isNotificationsSaving,
              onChanged: (value) =>
                  _toggleNotification('challengeReminders', value),
            ),
            _SwitchTile(
              icon: Icons.person_add_outlined,
              title: l10n.notificationFriendRequests,
              value: _notifyFriendRequests,
              loading: _isNotificationsSaving,
              onChanged: (value) =>
                  _toggleNotification('friendRequests', value),
            ),
            _SwitchTile(
              icon: Icons.emoji_events_outlined,
              title: l10n.notificationNewChallenges,
              value: _notifyNewChallenges,
              loading: _isNotificationsSaving,
              onChanged: (value) => _toggleNotification('newChallenges', value),
            ),
          ]),
          const SizedBox(height: 16),
          _SectionHeader(l10n.accessibility),
          _SettingCard(children: [
            _NavTile(
              icon: Icons.language,
              title: l10n.language,
              subtitle: langLabel,
              onTap: _showLanguagePicker,
            ),
            _NavTile(
              icon: Icons.brightness_6_outlined,
              title: l10n.theme,
              subtitle: _themeLabel(l10n, appThemeMode.value),
              onTap: _showThemePicker,
            ),
          ]),
          const SizedBox(height: 16),
          _SectionHeader(l10n.helpCenter),
          _SettingCard(children: [
            _NavTile(
              icon: Icons.help_outline,
              title: l10n.helpCenter,
              onTap: _showHelp,
            ),
          ]),
          const SizedBox(height: 24),
          _SettingCard(children: [
            _NavTile(
              icon: Icons.delete_forever_outlined,
              title: l10n.deleteAccount,
              iconColor: context.paper.danger,
              titleColor: context.paper.danger,
              loading: _isDeleting,
              onTap: _deleteAccount,
            ),
          ]),
        ],
      ),
    );
  }
}

String _themeLabel(AppLocalizations l10n, ThemeMode mode) {
  switch (mode) {
    case ThemeMode.light:
      return l10n.themeLight;
    case ThemeMode.dark:
      return l10n.themeDark;
    case ThemeMode.system:
      return l10n.themeSystem;
  }
}

class _LangOption extends StatelessWidget {
  const _LangOption({
    required this.code,
    required this.label,
    required this.current,
  });

  final String code;
  final String label;
  final String current;

  @override
  Widget build(BuildContext context) {
    return SimpleDialogOption(
      onPressed: () async {
        Navigator.pop(context);
        appLocale.value = Locale(code, '');
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('app_locale', code);
      },
      child: Row(
        children: [
          SizedBox(
            width: 18,
            child: current == code
                ? Icon(Icons.check, size: 18, color: context.paper.accent)
                : null,
          ),
          const SizedBox(width: 8),
          Text(
            label,
            style: GoogleFonts.karla(
              fontSize: 15,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

class _ThemeOption extends StatelessWidget {
  const _ThemeOption({
    required this.mode,
    required this.label,
    required this.current,
  });

  final ThemeMode mode;
  final String label;
  final ThemeMode current;

  @override
  Widget build(BuildContext context) {
    return SimpleDialogOption(
      onPressed: () async {
        Navigator.pop(context);
        appThemeMode.value = mode;
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('theme_mode', themeModeToString(mode));
      },
      child: Row(
        children: [
          SizedBox(
            width: 18,
            child: current == mode
                ? Icon(Icons.check, size: 18, color: context.paper.accent)
                : null,
          ),
          const SizedBox(width: 8),
          Text(
            label,
            style: GoogleFonts.karla(
              fontSize: 15,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title);
  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 0, 8),
      child: Text(
        title.toUpperCase(),
        style: GoogleFonts.karla(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

class _SettingCard extends StatelessWidget {
  const _SettingCard({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: Theme.of(context).colorScheme.outlineVariant,
        ),
        boxShadow: [
          BoxShadow(
            color: context.paper.shadow,
            blurRadius: 18,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      // The tiles paint their tap ripple on the nearest Material: without
      // this one it would be drawn under the card colour, so invisible.
      child: Material(
        type: MaterialType.transparency,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: Column(children: children),
      ),
    );
  }
}

class _NavTile extends StatelessWidget {
  const _NavTile({
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.iconColor,
    this.titleColor,
    this.loading = false,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;
  final Color? iconColor;
  final Color? titleColor;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    Widget trailing;
    if (loading) {
      trailing = const SizedBox(
        width: 20,
        height: 20,
        child: CircularProgressIndicator(strokeWidth: 2),
      );
    } else {
      trailing = Icon(
        Icons.chevron_right,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
        size: 20,
      );
    }

    return ListTile(
      onTap: loading ? null : onTap,
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainer,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: iconColor ?? context.paper.accent, size: 20),
      ),
      title: Text(
        title,
        style: GoogleFonts.karla(
          color: Theme.of(context).colorScheme.onSurface,
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: subtitle != null
          ? Text(
              subtitle!,
              style: GoogleFonts.karla(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontSize: 13,
              ),
            )
          : null,
      trailing: trailing,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    );
  }
}

class _SwitchTile extends StatelessWidget {
  const _SwitchTile({
    required this.icon,
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
    this.loading = false,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainer,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: context.paper.accent, size: 20),
      ),
      title: Text(
        title,
        style: GoogleFonts.karla(
          color: Theme.of(context).colorScheme.onSurface,
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: subtitle != null
          ? Text(
              subtitle!,
              style: GoogleFonts.karla(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontSize: 13,
              ),
            )
          : null,
      trailing: loading
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Switch(
              value: value,
              activeThumbColor: context.paper.accent,
              onChanged: onChanged,
            ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    );
  }
}

/// Asks the user to type the confirmation word before deleting the account.
/// Returns true only when the typed word matches — the destructive action
/// stays disabled until then.
Future<bool> confirmAccountDeletion(BuildContext context) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (_) => const _DeleteAccountDialog(),
  );
  return confirmed == true;
}

/// Stateful so the text controller lives exactly as long as the dialog does.
class _DeleteAccountDialog extends StatefulWidget {
  const _DeleteAccountDialog();

  @override
  State<_DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<_DeleteAccountDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final word = l10n.deleteAccountConfirmWord;

    return AlertDialog(
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerHigh,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      title: Text(
        l10n.deleteAccountConfirmTitle,
        style: GoogleFonts.dmSerifDisplay(
          color: Theme.of(context).colorScheme.onSurface,
          fontSize: 21,
        ),
      ),
      // Scrollable so the dialog survives large text scales and the keyboard.
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.deleteAccountConfirmBody,
              style: GoogleFonts.karla(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              l10n.deleteAccountConfirmPrompt(word),
              style: GoogleFonts.karla(
                color: Theme.of(context).colorScheme.onSurface,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _controller,
              autofocus: true,
              autocorrect: false,
              enableSuggestions: false,
              textCapitalization: TextCapitalization.characters,
              style: GoogleFonts.karla(
                color: Theme.of(context).colorScheme.onSurface,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
              decoration: InputDecoration(
                labelText: l10n.deleteAccountConfirmHint,
                hintText: word,
                labelStyle: GoogleFonts.karla(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  fontSize: 13,
                ),
                filled: true,
                fillColor: Theme.of(context).colorScheme.surface,
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: context.paper.fieldBorder),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide:
                      BorderSide(color: context.paper.danger, width: 1.5),
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          style: TextButton.styleFrom(
            foregroundColor: Theme.of(context).colorScheme.onSurface,
          ),
          child: Text(l10n.cancel),
        ),
        // Stays disabled — and announced as such — until the word matches.
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: _controller,
          builder: (_, value, __) {
            final matches =
                value.text.trim().toUpperCase() == word.toUpperCase();
            return TextButton(
              onPressed: matches ? () => Navigator.pop(context, true) : null,
              style:
                  TextButton.styleFrom(foregroundColor: context.paper.danger),
              child: Text(l10n.deleteAccount),
            );
          },
        ),
      ],
    );
  }
}
