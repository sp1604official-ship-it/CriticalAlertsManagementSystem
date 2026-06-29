import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/sms_provider.dart';
import '../../providers/settings_provider.dart';
import '../../services/sms_service.dart';
import '../../services/audio_service.dart';
import '../../widgets/stat_card.dart';
import '../../widgets/sms_card.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {

  @override
  void initState() {
    super.initState();
    // Stop any looping sound when home screen appears
    WidgetsBinding.instance.addPostFrameCallback((_) {
      AudioService.instance.stop();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundDark,
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppTheme.accentBlue.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                    color: AppTheme.accentBlue.withValues(alpha: 0.4), width: 1),
              ),
              child: const Icon(Icons.shield_outlined,
                  color: AppTheme.accentBlue, size: 18),
            ),
            const SizedBox(width: 12),
            const Text('CAMS'),
          ],
        ),
        actions: [
          // Polling status indicator
          Consumer<SmsProvider>(
            builder: (_, provider, __) => Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Center(
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: SmsService.instance.isRunning
                        ? AppTheme.severityLow
                        : AppTheme.severityNone,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.history_outlined),
            tooltip: 'Full History',
            onPressed: () => Navigator.pushNamed(context, '/history'),
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Settings',
            onPressed: () => Navigator.pushNamed(context, '/settings'),
          ),
        ],
      ),
      body: Consumer<SmsProvider>(
        builder: (context, provider, _) {
          if (provider.isLoading) {
            return const Center(
              child: CircularProgressIndicator(color: AppTheme.accentBlue),
            );
          }

          return RefreshIndicator(
            color: AppTheme.accentBlue,
            backgroundColor: AppTheme.cardDark,
            onRefresh: provider.loadMessages,
            child: CustomScrollView(
              slivers: [
                // ── Stats Grid ──────────────────────────────────────────
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'DASHBOARD',
                          style: TextStyle(
                            color: AppTheme.textMuted,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 1.5,
                          ),
                        ),
                        const SizedBox(height: 12),
                        GridView.count(
                          crossAxisCount: 2,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          crossAxisSpacing: 10,
                          mainAxisSpacing: 10,
                          childAspectRatio: 1.5,
                          children: [
                            StatCard(
                              label: 'TOTAL MESSAGES',
                              value: provider.totalCount.toString(),
                              icon: Icons.inbox_outlined,
                              color: const Color.fromARGB(255, 151, 76, 167),
                            ),
                            StatCard(
                              label: 'CRITICAL ALERTS',
                              value: provider.criticalCount.toString(),
                              icon: Icons.warning_amber_outlined,
                              color: AppTheme.severityCritical,
                            ),
                            StatCard(
                              label: 'UNREAD',
                              value: provider.unreadCount.toString(),
                              icon: Icons.mark_email_unread_outlined,
                              color: const Color.fromARGB(255, 226, 180, 219),
                            ),
                            Consumer<SettingsProvider>(
                              builder: (_, sp, __) => StatCard(
                                label: 'ALLOWED SENDERS',
                                value: sp.whitelist.length.toString(),
                                icon: Icons.verified_user_outlined,
                                color: const Color.fromARGB(255, 113, 227, 255),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                // ── Recent Messages Header ──────────────────────────────
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'RECENT MESSAGES',
                          style: TextStyle(
                            color: AppTheme.textMuted,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 1.5,
                          ),
                        ),
                        if (provider.unreadCount > 0)
                          TextButton(
                            onPressed: provider.markAllRead,
                            style: TextButton.styleFrom(
                              padding: EdgeInsets.zero,
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: const Text(
                              'Mark all read',
                              style: TextStyle(
                                  color: AppTheme.accentBlue, fontSize: 12),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),

                // ── Message List ───────────────────────────────────────
                provider.messages.isEmpty
                    ? SliverToBoxAdapter(
                        child: _EmptyState(),
                      )
                    : SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, index) {
                            final msg = provider.messages[
                                index.clamp(0, provider.messages.length - 1)];
                            return Padding(
                              padding:
                                  const EdgeInsets.fromLTRB(16, 0, 16, 8),
                              child: SmsCard(
                                message: msg,
                                onTap: () async {
                                  // Stop any looping sound when message tapped
                                  await AudioService.instance.stop();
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
                          childCount: provider.messages.length > 20
                              ? 20
                              : provider.messages.length,
                        ),
                      ),

                // ── View All Button ────────────────────────────────────
                if (provider.messages.length > 20)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                      child: OutlinedButton(
                        onPressed: () =>
                            Navigator.pushNamed(context, '/history'),
                        style: OutlinedButton.styleFrom(
                          side:
                              const BorderSide(color: AppTheme.borderDark),
                        ),
                        child: const Text(
                          'View All Messages →',
                          style: TextStyle(color: AppTheme.accentBlue),
                        ),
                      ),
                    ),
                  ),

                const SliverToBoxAdapter(child: SizedBox(height: 40)),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(32),
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: AppTheme.cardDark,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderDark),
      ),
      child: Column(
        children: [
          Icon(Icons.inbox_outlined, color: AppTheme.textMuted, size: 48),
          const SizedBox(height: 16),
          const Text(
            'No messages yet',
            style: TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Waiting for incoming SMS from\nwhitelisted senders...',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppTheme.textMuted, fontSize: 13),
          ),
        ],
      ),
    );
  }
}