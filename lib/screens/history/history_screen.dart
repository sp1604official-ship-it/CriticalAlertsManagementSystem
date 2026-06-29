import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/sms_provider.dart';
import '../../widgets/sms_card.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Message History'),
        actions: [
          Consumer<SmsProvider>(
            builder: (_, p, __) => p.hasActiveFilter
                ? TextButton(
                    onPressed: () {
                      p.clearFilters();
                      _searchCtrl.clear();
                    },
                    child: const Text('Clear',
                        style: TextStyle(color: AppTheme.severityCritical)),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
      body: Column(
        children: [
          // ── Search Bar ─────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: TextField(
              controller: _searchCtrl,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search,
                    color: AppTheme.textMuted, size: 20),
                hintText: 'Search sender or message…',
              ),
              style: const TextStyle(color: AppTheme.textPrimary),
              onChanged: (v) =>
                  context.read<SmsProvider>().setSearchQuery(v),
            ),
          ),

          // ── Filter Chips ───────────────────────────────────────────
          const _FilterBar(),

          // ── Message List ───────────────────────────────────────────
          Expanded(
            child: Consumer<SmsProvider>(
              builder: (context, provider, _) {
                if (provider.isLoading) {
                  return const Center(
                    child: CircularProgressIndicator(
                        color: AppTheme.accentBlue),
                  );
                }
                if (provider.messages.isEmpty) {
                  return const Center(
                    child: Text(
                      'No messages match your filters.',
                      style: TextStyle(color: AppTheme.textMuted),
                    ),
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  itemCount: provider.messages.length,
                  itemBuilder: (context, index) {
                    final msg = provider.messages[index];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: SmsCard(
                        message: msg,
                        onTap: () async {
                          if (!msg.isRead && msg.id != null) {
                            await provider.markRead(msg.id!);
                          }
                          if (context.mounted) {
                            Navigator.pushNamed(
                              context,
                              '/detail',
                              arguments: msg,
                            );
                          }
                        },
                        onDelete: msg.id != null
                            ? () => provider.deleteMessage(msg.id!)
                            : null,
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterBar extends StatelessWidget {
  const _FilterBar();

  @override
  Widget build(BuildContext context) {
    final p = context.watch<SmsProvider>();

    final categories = [
      AppConstants.catAlert,
      AppConstants.catOtp,
      AppConstants.catGeneral,
      AppConstants.catSpam,
    ];
    final severities = [
      AppConstants.sevHigh,
      AppConstants.sevMedium,
      AppConstants.sevLow,
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
      child: Row(
        children: [
          // Unread toggle
          _FilterChip(
            label: 'Unread',
            active: p.filterUnreadOnly,
            onTap: () => p.setFilterUnreadOnly(!p.filterUnreadOnly),
            color: AppTheme.unreadIndicator,
          ),
          const SizedBox(width: 8),
          // Severity filters
          ...severities.map((s) => Padding(
                padding: const EdgeInsets.only(right: 8),
                child: _FilterChip(
                  label: s,
                  active: p.filterSeverity == s,
                  onTap: () =>
                      p.setFilterSeverity(p.filterSeverity == s ? '' : s),
                  color: AppTheme.severityColor(s),
                ),
              )),
          // Category filters
          ...categories.map((c) => Padding(
                padding: const EdgeInsets.only(right: 8),
                child: _FilterChip(
                  label: c,
                  active: p.filterCategory == c,
                  onTap: () =>
                      p.setFilterCategory(p.filterCategory == c ? '' : c),
                  color: AppTheme.categoryColor(c),
                ),
              )),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;
  final Color color;

  const _FilterChip({
    required this.label,
    required this.active,
    required this.onTap,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: active ? color.withOpacity(0.2) : AppTheme.cardDark,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: active ? color : AppTheme.borderDark,
            width: active ? 1.5 : 1,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? color : AppTheme.textSecondary,
            fontSize: 12,
            fontWeight: active ? FontWeight.w600 : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}