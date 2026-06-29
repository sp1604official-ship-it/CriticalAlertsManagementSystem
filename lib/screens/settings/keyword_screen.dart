import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/keyword_provider.dart';

class KeywordScreen extends StatefulWidget {
  const KeywordScreen({super.key});

  @override
  State<KeywordScreen> createState() => _KeywordScreenState();
}

class _KeywordScreenState extends State<KeywordScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _ctrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Keyword Configuration'),
        actions: [
          TextButton(
            onPressed: () => _showResetConfirm(context),
            child: const Text('Reset',
                style: TextStyle(color: AppTheme.severityCritical)),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppTheme.accentBlue,
          tabs: const [
            Tab(
              child: Text('HIGH',
                  style: TextStyle(
                      color: AppTheme.severityCritical,
                      fontWeight: FontWeight.bold)),
            ),
            Tab(
              child: Text('MEDIUM',
                  style: TextStyle(
                      color: AppTheme.severityWarning,
                      fontWeight: FontWeight.bold)),
            ),
            Tab(
              child: Text('LOW',
                  style: TextStyle(
                      color: AppTheme.severityLow,
                      fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
      body: Consumer<KeywordProvider>(
        builder: (context, provider, _) => Column(
          children: [
            // ── Info Banner ────────────────────────────────────────
            Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.accentBlue.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                    color: AppTheme.accentBlue.withValues(alpha: 0.2)),
              ),
              child: const Text(
                'Keywords are case-insensitive. HIGH triggers loud alarm + notification. MEDIUM triggers short beep + notification. LOW triggers notification only.',
                style:
                    TextStyle(color: AppTheme.textSecondary, fontSize: 12),
              ),
            ),

            // ── Add Keyword Input ──────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _ctrl,
                      style: const TextStyle(
                          color: AppTheme.textPrimary,
                          fontFamily: 'monospace'),
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.add,
                            color: AppTheme.accentBlue, size: 20),
                        hintText: 'Enter keyword…',
                      ),
                      onSubmitted: (_) =>
                          _addKeyword(context, provider),
                    ),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton(
                    onPressed: () => _addKeyword(context, provider),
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
            ),

            // ── Keyword Lists ──────────────────────────────────────
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _KeywordList(
                    keywords: provider.highKeywords,
                    color: AppTheme.severityCritical,
                    onDelete: (kw) => provider.removeHighKeyword(kw),
                  ),
                  _KeywordList(
                    keywords: provider.mediumKeywords,
                    color: AppTheme.severityWarning,
                    onDelete: (kw) => provider.removeMediumKeyword(kw),
                  ),
                  _KeywordList(
                    keywords: provider.lowKeywords,
                    color: AppTheme.severityLow,
                    onDelete: (kw) => provider.removeLowKeyword(kw),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _addKeyword(BuildContext context, KeywordProvider provider) {
    final kw = _ctrl.text.trim().toUpperCase();
    if (kw.isEmpty) return;

    final tab = _tabController.index;
    switch (tab) {
      case 0:
        provider.addHighKeyword(kw);
        break;
      case 1:
        provider.addMediumKeyword(kw);
        break;
      case 2:
        provider.addLowKeyword(kw);
        break;
    }

    _ctrl.clear();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Added "$kw" to ${_tabName(tab)} keywords'),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 1),
      ),
    );
  }

  String _tabName(int index) {
    switch (index) {
      case 0: return 'HIGH';
      case 1: return 'MEDIUM';
      default: return 'LOW';
    }
  }

  void _showResetConfirm(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppTheme.cardDark,
        title: const Text('Reset Keywords',
            style: TextStyle(color: AppTheme.textPrimary)),
        content: const Text(
          'Reset all keywords to factory defaults?',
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
              context.read<KeywordProvider>().resetToDefaults();
              Navigator.pop(context);
            },
            child: const Text('Reset',
                style: TextStyle(color: AppTheme.severityCritical)),
          ),
        ],
      ),
    );
  }
}

class _KeywordList extends StatelessWidget {
  final List<String> keywords;
  final Color color;
  final void Function(String) onDelete;

  const _KeywordList({
    required this.keywords,
    required this.color,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    if (keywords.isEmpty) {
      return Center(
        child: Text(
          'No keywords added.\nType a keyword above and tap Add.',
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppTheme.textMuted, fontSize: 13),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      itemCount: keywords.length,
      itemBuilder: (context, index) {
        final kw = keywords[index];
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Container(
            decoration: BoxDecoration(
              color: AppTheme.cardDark,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: color.withValues(alpha: 0.3)),
            ),
            child: ListTile(
              leading: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  kw,
                  style: TextStyle(
                    color: color,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'monospace',
                  ),
                ),
              ),
              trailing: IconButton(
                icon: const Icon(Icons.delete_outline,
                    color: AppTheme.severityCritical, size: 20),
                onPressed: () => _confirmDelete(context, kw),
              ),
            ),
          ),
        );
      },
    );
  }

  void _confirmDelete(BuildContext context, String kw) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppTheme.cardDark,
        title: const Text('Remove Keyword',
            style: TextStyle(color: AppTheme.textPrimary)),
        content: Text('Remove "$kw" from keywords?',
            style: const TextStyle(color: AppTheme.textSecondary)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel',
                style: TextStyle(color: AppTheme.textSecondary)),
          ),
          TextButton(
            onPressed: () {
              onDelete(kw);
              Navigator.pop(context);
            },
            child: const Text('Remove',
                style: TextStyle(color: AppTheme.severityCritical)),
          ),
        ],
      ),
    );
  }
}