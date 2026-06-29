import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/date_util.dart';
import '../data/models/sms_model.dart';
import 'severity_badge.dart';

class SmsCard extends StatelessWidget {
  final SmsModel message;
  final VoidCallback onTap;
  final VoidCallback? onDelete;

  const SmsCard({
    super.key,
    required this.message,
    required this.onTap,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final severityColor = AppTheme.severityColor(message.severity);

    return Dismissible(
      key: Key('sms_${message.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: AppTheme.severityCritical.withOpacity(0.2),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(Icons.delete_outline,
            color: AppTheme.severityCritical, size: 22),
      ),
      onDismissed: (_) => onDelete?.call(),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          decoration: BoxDecoration(
            color: AppTheme.cardDark,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: message.isRead
                  ? AppTheme.borderDark
                  : severityColor.withOpacity(0.5),
              width: message.isRead ? 1 : 1.5,
            ),
          ),
          child: IntrinsicHeight(
            child: Row(
              children: [
                // Left severity stripe
                Container(
                  width: 4,
                  decoration: BoxDecoration(
                    color: message.isRead
                        ? AppTheme.borderDark
                        : severityColor,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(12),
                      bottomLeft: Radius.circular(12),
                    ),
                  ),
                ),
                // Content
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Header row
                        Row(
                          children: [
                            // Unread dot
                            if (!message.isRead)
                              Container(
                                width: 7,
                                height: 7,
                                margin: const EdgeInsets.only(right: 8),
                                decoration: BoxDecoration(
                                  color: AppTheme.unreadIndicator,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            // Sender
                            Expanded(
                              child: Text(
                                message.sender,
                                style: TextStyle(
                                  color: message.isRead
                                      ? AppTheme.textSecondary
                                      : AppTheme.textPrimary,
                                  fontSize: 13,
                                  fontWeight: message.isRead
                                      ? FontWeight.normal
                                      : FontWeight.w600,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 8),
                            SeverityBadge(severity: message.severity),
                          ],
                        ),
                        const SizedBox(height: 8),
                        // Body preview
                        Text(
                          message.body,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: message.isRead
                                ? AppTheme.textMuted
                                : AppTheme.textSecondary,
                            fontSize: 13,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 8),
                        // Footer
                        Row(
                          children: [
                            Icon(
                              Icons.schedule,
                              size: 11,
                              color: AppTheme.textMuted,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              DateUtil.formatRelativeDay(message.timestamp),
                              style: const TextStyle(
                                color: AppTheme.textMuted,
                                fontSize: 11,
                              ),
                            ),
                            const Spacer(),
                            // Category chip
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppTheme.categoryColor(message.category)
                                    .withOpacity(0.1),
                                borderRadius: BorderRadius.circular(3),
                              ),
                              child: Text(
                                message.category,
                                style: TextStyle(
                                  color:
                                      AppTheme.categoryColor(message.category),
                                  fontSize: 10,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}