import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/date_util.dart';
import '../../data/models/sms_model.dart';
import '../../widgets/severity_badge.dart';

class DetailScreen extends StatelessWidget {
  final SmsModel message;

  const DetailScreen({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    final severityColor = AppTheme.severityColor(message.severity);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Message Detail'),
        actions: [
          IconButton(
            icon: const Icon(Icons.copy_outlined, size: 20),
            tooltip: 'Copy message',
            onPressed: () {
              Clipboard.setData(ClipboardData(text: message.body));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Message copied to clipboard'),
                  duration: Duration(seconds: 2),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Severity Banner ────────────────────────────────────────
            if (message.severity != 'NONE')
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(
                  color: severityColor.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: severityColor.withOpacity(0.4)),
                ),
                child: Row(
                  children: [
                    Icon(
                      message.isCritical
                          ? Icons.error_outline
                          : Icons.warning_amber_outlined,
                      color: severityColor,
                      size: 22,
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          message.isCritical
                              ? 'CRITICAL ALERT'
                              : '${message.severity} SEVERITY',
                          style: TextStyle(
                            color: severityColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                            letterSpacing: 1,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'From authorized sender',
                          style: TextStyle(
                            color: severityColor.withOpacity(0.7),
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

            // ── Metadata ──────────────────────────────────────────────
            _MetaRow(
              icon: Icons.person_outline,
              label: 'SENDER',
              value: message.sender,
            ),
            const SizedBox(height: 12),
            _MetaRow(
              icon: Icons.schedule_outlined,
              label: 'RECEIVED',
              value: DateUtil.formatFull(message.timestamp),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _MetaRowSmall(
                  label: 'SEVERITY',
                  child: SeverityBadge(severity: message.severity),
                ),
                const SizedBox(width: 24),
                _MetaRowSmall(
                  label: 'CATEGORY',
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppTheme.categoryColor(message.category)
                          .withOpacity(0.15),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      message.category,
                      style: TextStyle(
                        color: AppTheme.categoryColor(message.category),
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 24),
                _MetaRowSmall(
                  label: 'STATUS',
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: (message.isRead
                              ? AppTheme.textMuted
                              : AppTheme.unreadIndicator)
                          .withOpacity(0.15),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      message.isRead ? 'READ' : 'UNREAD',
                      style: TextStyle(
                        color: message.isRead
                            ? AppTheme.textMuted
                            : AppTheme.unreadIndicator,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            const Divider(color: AppTheme.borderDark),
            const SizedBox(height: 20),

            // ── Message Body ──────────────────────────────────────────
            const Text(
              'MESSAGE BODY',
              style: TextStyle(
                color: AppTheme.textMuted,
                fontSize: 11,
                fontWeight: FontWeight.w600,
                letterSpacing: 1.5,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.cardDark,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.borderDark),
              ),
              child: SelectableText(
                message.body,
                style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 15,
                  height: 1.6,
                  fontFamily: 'monospace',
                ),
              ),
            ),

            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}

class _MetaRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _MetaRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: AppTheme.textMuted),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: const TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 10,
                    letterSpacing: 0.8)),
            const SizedBox(height: 2),
            Text(value,
                style: const TextStyle(
                    color: AppTheme.textPrimary, fontSize: 14)),
          ],
        ),
      ],
    );
  }
}

class _MetaRowSmall extends StatelessWidget {
  final String label;
  final Widget child;

  const _MetaRowSmall({required this.label, required this.child});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
                color: AppTheme.textMuted,
                fontSize: 10,
                letterSpacing: 0.8)),
        const SizedBox(height: 4),
        child,
      ],
    );
  }
}