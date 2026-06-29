import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/settings_provider.dart';

class WhitelistScreen extends StatefulWidget {
  const WhitelistScreen({super.key});

  @override
  State<WhitelistScreen> createState() => _WhitelistScreenState();
}

class _WhitelistScreenState extends State<WhitelistScreen> {
  final TextEditingController _phoneCtrl = TextEditingController();
  final TextEditingController _traiCtrl  = TextEditingController();

  // TRAI suffix options
  final List<Map<String, String>> _suffixes = [
    {'value': 'T', 'label': '-T  Transactional (OTP, Alerts)'},
    {'value': 'G', 'label': '-G  Government'},
    {'value': 'S', 'label': '-S  Service'},
    {'value': 'P', 'label': '-P  Promotional'},
  ];
  String _selectedSuffix = 'T';
  bool _isTraiMode = false;

  @override
  void dispose() {
    _phoneCtrl.dispose();
    _traiCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Authorized Senders')),
      body: Consumer<SettingsProvider>(
        builder: (context, settings, _) => Column(
          children: [

            // ── Mode Toggle ────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Row(
                children: [
                  _ModeButton(
                    label: 'Phone Number',
                    icon: Icons.phone_outlined,
                    active: !_isTraiMode,
                    onTap: () => setState(() => _isTraiMode = false),
                  ),
                  const SizedBox(width: 10),
                  _ModeButton(
                    label: 'TRAI Sender ID',
                    icon: Icons.business_outlined,
                    active: _isTraiMode,
                    onTap: () => setState(() => _isTraiMode = true),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // ── Input Area ─────────────────────────────────────────────
            if (!_isTraiMode)
              _PhoneInput(
                ctrl: _phoneCtrl,
                onAdd: () => _addPhone(context, settings),
              )
            else
              _TraiInput(
                ctrl: _traiCtrl,
                selectedSuffix: _selectedSuffix,
                suffixes: _suffixes,
                onSuffixChanged: (v) => setState(() => _selectedSuffix = v!),
                onAdd: () => _addTrai(context, settings),
              ),

            // ── Info Banner ────────────────────────────────────────────
            if (settings.whitelist.isEmpty)
              Container(
                margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.severityWarning.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                      color: AppTheme.severityWarning.withValues(alpha: 0.3)),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.info_outline,
                        color: AppTheme.severityWarning, size: 16),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'No senders added — all incoming SMS will be processed.',
                        style: TextStyle(
                            color: AppTheme.severityWarning, fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),

            // ── Whitelist ──────────────────────────────────────────────
            Expanded(
              child: settings.whitelist.isEmpty
                  ? const Center(
                      child: Text(
                        'Add phone numbers or TRAI Sender IDs\nto restrict which senders trigger alerts.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            color: AppTheme.textMuted, fontSize: 13),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                      itemCount: settings.whitelist.length,
                      itemBuilder: (context, index) {
                        final entry = settings.whitelist[index];
                        final bool isTrai = _isTraiSenderId(entry);
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Container(
                            decoration: BoxDecoration(
                              color: AppTheme.cardDark,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: AppTheme.borderDark),
                            ),
                            child: ListTile(
                              leading: Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: (isTrai
                                          ? AppTheme.severityWarning
                                          : AppTheme.severityLow)
                                      .withValues(alpha: 0.1),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  isTrai
                                      ? Icons.business_outlined
                                      : Icons.verified_user_outlined,
                                  color: isTrai
                                      ? AppTheme.severityWarning
                                      : AppTheme.severityLow,
                                  size: 18,
                                ),
                              ),
                              title: Text(
                                entry,
                                style: const TextStyle(
                                  color: AppTheme.textPrimary,
                                  fontSize: 15,
                                  fontFamily: 'monospace',
                                ),
                              ),
                              subtitle: Text(
                                isTrai
                                    ? _traiDescription(entry)
                                    : 'Phone Number',
                                style: const TextStyle(
                                  color: AppTheme.textMuted,
                                  fontSize: 11,
                                ),
                              ),
                              trailing: IconButton(
                                icon: const Icon(Icons.delete_outline,
                                    color: AppTheme.severityCritical,
                                    size: 20),
                                onPressed: () =>
                                    _removeEntry(context, settings, entry),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Add Phone Number ────────────────────────────────────────────────
  void _addPhone(BuildContext context, SettingsProvider settings) {
    final number = _phoneCtrl.text.trim();
    if (number.isEmpty) return;

    final digits = number.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 7) {
      _showSnack(context, 'Please enter a valid phone number.');
      return;
    }

    settings.addToWhitelist(number);
    _phoneCtrl.clear();
  }

  // ── Add TRAI Sender ID ──────────────────────────────────────────────
  void _addTrai(BuildContext context, SettingsProvider settings) {
    final raw = _traiCtrl.text.trim().toUpperCase();
    if (raw.isEmpty) return;

  
    final traiRegex = RegExp(r'^[A-Z]{2}-[A-Z0-9]{2,6}$');
    if (!traiRegex.hasMatch(raw)) {
      _showSnack(context,
          'Invalid format. Use XX-BRANDNAME (e.g. VM-ISROSC)');
      return;
    }

    
    final full = '$raw-$_selectedSuffix';

    if (settings.whitelist.contains(full)) {
      _showSnack(context, '$full is already in the whitelist.');
      return;
    }

    settings.addToWhitelist(full);
    _traiCtrl.clear();
  }

  // ── Helpers ─────────────────────────────────────────────────────────

  bool _isTraiSenderId(String entry) {
    // TRAI IDs contain letters and follow XX-XXXXXX-X pattern
    return RegExp(r'^[A-Z]{2}-[A-Z0-9]+-[TGSP]$').hasMatch(entry);
  }

  String _traiDescription(String entry) {
    if (entry.endsWith('-T')) return 'TRAI · Transactional';
    if (entry.endsWith('-G')) return 'TRAI · Government';
    if (entry.endsWith('-S')) return 'TRAI · Service';
    if (entry.endsWith('-P')) return 'TRAI · Promotional';
    return 'TRAI Sender ID';
  }

  void _removeEntry(
      BuildContext context, SettingsProvider settings, String entry) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppTheme.cardDark,
        title: const Text('Remove Sender',
            style: TextStyle(color: AppTheme.textPrimary)),
        content: Text('Remove $entry from authorized senders?',
            style: const TextStyle(color: AppTheme.textSecondary)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel',
                style: TextStyle(color: AppTheme.textSecondary)),
          ),
          TextButton(
            onPressed: () {
              settings.removeFromWhitelist(entry);
              Navigator.pop(context);
            },
            child: const Text('Remove',
                style: TextStyle(color: AppTheme.severityCritical)),
          ),
        ],
      ),
    );
  }

  void _showSnack(BuildContext context, String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

// ── Sub Widgets ──────────────────────────────────────────────────────────

class _ModeButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool active;
  final VoidCallback onTap;

  const _ModeButton({
    required this.label,
    required this.icon,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: active
                ? AppTheme.accentBlue.withValues(alpha: 0.15)
                : AppTheme.cardDark,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: active ? AppTheme.accentBlue : AppTheme.borderDark,
              width: active ? 1.5 : 1,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon,
                  size: 16,
                  color: active
                      ? AppTheme.accentBlue
                      : AppTheme.textSecondary),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: active
                      ? AppTheme.accentBlue
                      : AppTheme.textSecondary,
                  fontSize: 12,
                  fontWeight:
                      active ? FontWeight.w600 : FontWeight.normal,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PhoneInput extends StatelessWidget {
  final TextEditingController ctrl;
  final VoidCallback onAdd;

  const _PhoneInput({required this.ctrl, required this.onAdd});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: ctrl,
              keyboardType: TextInputType.phone,
              style: const TextStyle(color: AppTheme.textPrimary),
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.phone_outlined,
                    color: AppTheme.accentBlue, size: 20),
                hintText: 'e.g. 9876543210',
              ),
              onSubmitted: (_) => onAdd(),
            ),
          ),
          const SizedBox(width: 12),
          ElevatedButton(
            onPressed: onAdd,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.accentBlue,
              foregroundColor: AppTheme.backgroundDark,
              padding: const EdgeInsets.symmetric(
                  horizontal: 20, vertical: 14),
            ),
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }
}

class _TraiInput extends StatelessWidget {
  final TextEditingController ctrl;
  final String selectedSuffix;
  final List<Map<String, String>> suffixes;
  final ValueChanged<String?> onSuffixChanged;
  final VoidCallback onAdd;

  const _TraiInput({
    required this.ctrl,
    required this.selectedSuffix,
    required this.suffixes,
    required this.onSuffixChanged,
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Format hint
          Container(
            padding: const EdgeInsets.all(10),
            margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
              color: AppTheme.accentBlue.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                  color: AppTheme.accentBlue.withValues(alpha: 0.2)),
            ),
            child: const Text(
              'Format: XX-BRANDNAME\nExample: VM-ISROSC  →  VM-ISROSC-T',
              style: TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 11,
                  height: 1.5),
            ),
          ),
          // Input row
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: ctrl,
                  style: const TextStyle(
                      color: AppTheme.textPrimary,
                      fontFamily: 'monospace'),
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.business_outlined,
                        color: AppTheme.accentBlue, size: 20),
                    hintText: 'e.g. VM-ISROSC',
                  ),
                  onSubmitted: (_) => onAdd(),
                ),
              ),
              const SizedBox(width: 8),
              // Suffix dropdown
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  color: AppTheme.cardDark,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppTheme.borderDark),
                ),
                child: DropdownButton<String>(
                  value: selectedSuffix,
                  dropdownColor: AppTheme.cardDark,
                  underline: const SizedBox.shrink(),
                  style: const TextStyle(
                      color: AppTheme.textPrimary, fontSize: 13),
                  items: suffixes
                      .map((s) => DropdownMenuItem(
                            value: s['value'],
                            child: Text(s['label']!),
                          ))
                      .toList(),
                  onChanged: onSuffixChanged,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: onAdd,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.accentBlue,
                foregroundColor: AppTheme.backgroundDark,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: const Text('Add TRAI Sender ID'),
            ),
          ),
        ],
      ),
    );
  }
}