import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/sms_provider.dart';
import '../../providers/settings_provider.dart';
import '../../services/permission_service.dart';
import '../../services/sms_service.dart';
import '../../services/foreground_service.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnim;
  String _statusText = 'Initializing...';

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _fadeAnim = CurvedAnimation(parent: _controller, curve: Curves.easeIn);
    _controller.forward();
    _initialize();
  }

  Future<void> _initialize() async {
    await Future.delayed(const Duration(milliseconds: 600));

    _setStatus('Loading settings...');
    if (!mounted) return;
    await context.read<SettingsProvider>().load();

    _setStatus('Loading message history...');
    if (!mounted) return;
    await context.read<SmsProvider>().initialize();

    _setStatus('Requesting permissions...');
    await PermissionService.requestAllPermissions();

    _setStatus('Starting background monitor...');
    await ForegroundService.start();

    _setStatus('Starting SMS monitor...');
    final settings = context.read<SettingsProvider>();
    if (settings.pollingEnabled) {
      await SmsService.instance.startPolling();
    }

    if (!mounted) return;
    Navigator.of(context).pushReplacementNamed('/home');
  }

  void _setStatus(String text) {
    if (mounted) setState(() => _statusText = text);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundDark,
      body: FadeTransition(
        opacity: _fadeAnim,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 90,
                height: 90,
                decoration: BoxDecoration(
                  color: AppTheme.accentBlue.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: AppTheme.accentBlue.withValues(alpha: 0.4),
                    width: 1.5,
                  ),
                ),
                child: const Icon(Icons.shield_outlined,
                    color: AppTheme.accentBlue, size: 46),
              ),
              const SizedBox(height: 28),
              const Text('CAMS',
                  style: TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 6,
                  )),
              const SizedBox(height: 8),
              const Text('Critical Alerts Management System',
                  style: TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 13,
                      letterSpacing: 1.5)),
              const SizedBox(height: 6),
              const Text('SAC · ISRO',
                  style: TextStyle(
                      color: AppTheme.textMuted,
                      fontSize: 11,
                      letterSpacing: 2)),
              const SizedBox(height: 60),
              const SizedBox(
                width: 32,
                height: 32,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: AppTheme.accentBlue),
              ),
              const SizedBox(height: 20),
              Text(_statusText,
                  style: const TextStyle(
                      color: AppTheme.textMuted, fontSize: 12)),
            ],
          ),
        ),
      ),
    );
  }
}