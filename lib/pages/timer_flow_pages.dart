import 'dart:async';

import 'package:flutter/material.dart';

import '../app/theme/app_theme.dart';
import '../services/app_auth_service.dart';
import '../services/focus_session_service.dart';

class ActiveSessionPage extends StatefulWidget {
  const ActiveSessionPage({super.key});

  @override
  State<ActiveSessionPage> createState() => _ActiveSessionPageState();
}

class _ActiveSessionPageState extends State<ActiveSessionPage> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) {
        return;
      }
      setState(() {});
      if (!FocusSessionService.instance.isRunning &&
          FocusSessionService.instance.activeSubject == null) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const SessionCompletePage()),
        );
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final service = FocusSessionService.instance;
    final remaining = service.remainingSeconds;
    final minutes = (remaining ~/ 60).toString().padLeft(2, '0');
    final seconds = (remaining % 60).toString().padLeft(2, '0');
    final totalSeconds = (service.activeDurationMinutes * 60).clamp(1, 99999);
    final progress = 1 - (remaining / totalSeconds);

    return Scaffold(
      appBar: AppBar(title: const Text('Deep Focus Session')),
      body: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          children: <Widget>[
            const SizedBox(height: AppSpacing.xl),
            Stack(
              alignment: Alignment.center,
              children: <Widget>[
                SizedBox(
                  width: 240,
                  height: 240,
                  child: CircularProgressIndicator(
                    value: progress.clamp(0, 1),
                    strokeWidth: 14,
                    backgroundColor: const Color(0xFFE1EAE4),
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      AppColors.deepGreen,
                    ),
                  ),
                ),
                Column(
                  children: <Widget>[
                    const Text('REMAINING', style: AppTypography.labelSmall),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      '$minutes:$seconds',
                      style: AppTypography.displayLarge.copyWith(fontSize: 56),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      service.activeSubject ?? 'Focus session',
                      style: AppTypography.bodyMedium,
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
            Row(
              children: <Widget>[
                Expanded(
                  child: FilledButton.tonal(
                    onPressed: service.resetCurrentSession,
                    child: const Text('Stop'),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: FilledButton(
                    onPressed: service.isRunning
                        ? service.pauseSession
                        : service.resumeSession,
                    child: Text(service.isRunning ? 'Pause' : 'Resume'),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: FilledButton.tonal(
                    onPressed: () async {
                      await service.completeSession();
                      if (!context.mounted) {
                        return;
                      }
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const SessionCompletePage(),
                        ),
                      );
                    },
                    child: const Text('Complete'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class SessionCompletePage extends StatelessWidget {
  const SessionCompletePage({super.key});

  @override
  Widget build(BuildContext context) {
    final email = AppAuthService.instance.currentUserEmail;
    final session = email == null
        ? null
        : FocusSessionService.instance.getSessions(email).firstOrNull;

    return Scaffold(
      appBar: AppBar(title: const Text('Session Complete')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: <Widget>[
            const Text('Session Complete.', style: AppTypography.displayLarge),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Your focus was exceptional today. Log your reflection and carry the momentum forward.',
              style: AppTypography.bodyMedium.copyWith(
                color: AppColors.textSecondary,
                height: 1.35,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                children: <Widget>[
                  Text(
                    '${session?.durationMinutes ?? 0}',
                    style: AppTypography.displayMedium,
                  ),
                  const Text('MINUTES', style: AppTypography.labelSmall),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    session?.subject ?? 'No subject',
                    style: AppTypography.titleSmall,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            TextField(
              maxLines: 4,
              decoration: InputDecoration(
                hintText: 'What were the key concepts you mastered today?',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            FilledButton(
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
              ),
              onPressed: () {
                Navigator.pop(context);
              },
              child: const Text('Finalize Session'),
            ),
          ],
        ),
      ),
    );
  }
}
