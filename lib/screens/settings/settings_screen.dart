import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/settings_provider.dart';
import '../../providers/sms_provider.dart';
import '../../services/customize_sound.dart';

import '../../providers/keyword_provider.dart';
import 'keyword_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String _criticalSoundName = 'Loading...';
  String _warningSoundName  = 'Loading...';

  @override
  void initState() {
    super.initState();
    _loadSoundNames();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<KeywordProvider>().load();
    });
  }

  Future<void> _loadSoundNames() async {
    final criticalName = await SoundPickerService.getCriticalSoundName();
    final warningName  = await SoundPickerService.getWarningSoundName();
    if (mounted) {
      setState(() {
        _criticalSoundName = criticalName;
        _warningSoundName  = warningName;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: Consumer2<SettingsProvider, SmsProvider>(
        builder: (context, settings, smsP, _) => ListView(
          padding: const EdgeInsets.all(16),
          children: [

            // ── Monitoring ─────────────────────────────────────────────
            _SectionHeader(title: 'MONITORING'),
            _SettingTile(
              icon: Icons.radar_outlined,
              title: 'SMS Polling',
              subtitle: settings.pollingEnabled
                  ? 'Active — checking every 2 seconds'
                  : 'Disabled',
              trailing: Switch(
                value: settings.pollingEnabled,
                onChanged: settings.setPollingEnabled,
              ),
            ),

            // ── Alerts ─────────────────────────────────────────────────
            _SectionHeader(title: 'ALERTS'),
            _SettingTile(
              icon: Icons.volume_up_outlined,
              title: 'Alert Sounds',
              subtitle: settings.soundEnabled
                  ? 'Beep alarm enabled'
                  : 'Silent mode',
              trailing: Switch(
                value: settings.soundEnabled,
                onChanged: settings.setSoundEnabled,
              ),
            ),

            _SectionHeader(title: 'KEYWORD CONFIGURATION'),
            _SettingTile(
              icon: Icons.tune_outlined,
              title: 'Alert Keywords',
              subtitle: 'Customize HIGH, MEDIUM and LOW severity keywords',
              trailing: const Icon(Icons.chevron_right,
                  color: AppTheme.textSecondary),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => const KeywordScreen()),
              ),
            ),

            // ── Sound Customization ────────────────────────────────────
            _SectionHeader(title: 'CUSTOMIZE SOUNDS'),

            // Critical Sound
            _SettingTile(
              icon: Icons.notifications_active_outlined,
              title: 'Critical Alert Sound',
              subtitle: _criticalSoundName,
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Reset button
                  IconButton(
                    icon: const Icon(
                      Icons.refresh,
                      color: AppTheme.textMuted,
                      size: 20,
                    ),
                    tooltip: 'Reset to default',
                    onPressed: () async {
                      await SoundPickerService.resetCriticalSound();
                      await _loadSoundNames();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Critical sound reset to default'),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      }
                    },
                  ),
                  // Pick button
                  const Icon(
                    Icons.chevron_right,
                    color: AppTheme.textSecondary,
                  ),
                ],
              ),
              onTap: () async {
                final uri = await SoundPickerService.pickCriticalSound();
                if (uri != null) {
                  await _loadSoundNames();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Critical alert sound updated'),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  }
                }
              },
            ),

            const SizedBox(height: 8),

            // Warning Sound
            _SettingTile(
              icon: Icons.notifications_outlined,
              title: 'Warning Alert Sound',
              subtitle: _warningSoundName,
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Reset button
                  IconButton(
                    icon: const Icon(
                      Icons.refresh,
                      color: AppTheme.textMuted,
                      size: 20,
                    ),
                    tooltip: 'Reset to default',
                    onPressed: () async {
                      await SoundPickerService.resetWarningSound();
                      await _loadSoundNames();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Warning sound reset to default'),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      }
                    },
                  ),
                  // Pick button
                  const Icon(
                    Icons.chevron_right,
                    color: AppTheme.textSecondary,
                  ),
                ],
              ),
              onTap: () async {
                final uri = await SoundPickerService.pickWarningSound();
                if (uri != null) {
                  await _loadSoundNames();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Warning alert sound updated'),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  }
                }
              },
            ),

            // ── Sender Whitelist ───────────────────────────────────────
            _SectionHeader(title: 'AUTHORIZED SENDERS'),
            _SettingTile(
              icon: Icons.shield_outlined,
              title: 'Sender Whitelist',
              subtitle: settings.whitelist.isEmpty
                  ? 'No senders — all SMS rejected'
                  : '${settings.whitelist.length} sender(s) authorized',
              trailing: const Icon(
                Icons.chevron_right,
                color: AppTheme.textSecondary,
              ),
              onTap: () => Navigator.pushNamed(context, '/whitelist'),
            ),

            // ── Data ──────────────────────────────────────────────────
            _SectionHeader(title: 'DATA'),
            _SettingTile(
              icon: Icons.delete_sweep_outlined,
              title: 'Clear All Messages',
              subtitle: '${smsP.totalCount} messages stored',
              trailing: const Icon(
                Icons.chevron_right,
                color: AppTheme.textSecondary,
              ),
              onTap: () => _showClearConfirm(context, smsP),
            ),

            // ── About ─────────────────────────────────────────────────
            _SectionHeader(title: 'ABOUT'),
            const _InfoTile(
              icon: Icons.info_outline,
              title: 'CAMS v1.0.0',
              subtitle: 'Critical Alerts Management System\nSAC · ISRO',
            ),
            const _InfoTile(
              icon: Icons.lock_outline,
              title: 'Security',
              subtitle:
                  'AES-256-CBC local encryption\nNo internet connection required',
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  void _showClearConfirm(BuildContext context, SmsProvider provider) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppTheme.cardDark,
        title: const Text('Clear All Messages',
            style: TextStyle(color: AppTheme.textPrimary)),
        content: const Text(
          'This will permanently delete all stored messages. This cannot be undone.',
          style: TextStyle(color: AppTheme.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel',
                style: TextStyle(color: AppTheme.textSecondary)),
          ),
          TextButton(
            onPressed: () {
              provider.clearAll();
              Navigator.pop(context);
            },
            child: const Text('Delete',
                style: TextStyle(color: AppTheme.severityCritical)),
          ),
        ],
      ),
    );
  }
}

// ── Reusable Widgets ─────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 24, 0, 8),
      child: Text(
        title,
        style: const TextStyle(
          color: AppTheme.textMuted,
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 1.5,
        ),
      ),
    );
  }
}

class _SettingTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  const _SettingTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: AppTheme.cardDark,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.borderDark),
      ),
      child: ListTile(
        onTap: onTap,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: Icon(icon, color: AppTheme.accentBlue, size: 22),
        title: Text(title,
            style: const TextStyle(
                color: AppTheme.textPrimary, fontSize: 14)),
        subtitle: Text(subtitle,
            style: const TextStyle(
                color: AppTheme.textSecondary, fontSize: 12)),
        trailing: trailing,
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _InfoTile({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: AppTheme.cardDark,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.borderDark),
      ),
      child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: Icon(icon, color: AppTheme.textMuted, size: 20),
        title: Text(title,
            style: const TextStyle(
                color: AppTheme.textSecondary, fontSize: 14)),
        subtitle: Text(subtitle,
            style: const TextStyle(
                color: AppTheme.textMuted,
                fontSize: 12,
                height: 1.5)),
      ),
    );
  }
}