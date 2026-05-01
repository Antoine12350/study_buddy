import 'package:flutter/material.dart';

import '../services/app_auth_service.dart';
import '../services/focus_session_service.dart';

class TimerPage extends StatefulWidget {
  const TimerPage({super.key});

  @override
  State<TimerPage> createState() => _TimerPageState();
}

class _TimerPageState extends State<TimerPage> {
  String? _email;
  final TextEditingController _subjectController = TextEditingController();
  final TextEditingController _durationController = TextEditingController(
    text: '25',
  );

  @override
  void initState() {
    super.initState();
    _email = AppAuthService.instance.currentUserEmail;
    if (_email != null) {
      FocusSessionService.instance.ensureSessionsLoaded(_email!);
    }
  }

  @override
  void dispose() {
    _subjectController.dispose();
    _durationController.dispose();
    super.dispose();
  }

  Future<void> _startSession() async {
    final email = _email;
    if (email == null) {
      return;
    }

    final durationMinutes = int.tryParse(_durationController.text.trim()) ?? 25;
    if (durationMinutes <= 0) {
      return;
    }

    FocusSessionService.instance.startSession(
      email: email,
      subject: _subjectController.text,
      durationMinutes: durationMinutes,
    );
  }

  String _formatRemaining(Duration duration) {
    final totalSeconds = duration.inSeconds;
    final minutes = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final email = _email;
    final isMobile = MediaQuery.of(context).size.width < 600;
    final padding = isMobile ? 16.0 : 24.0;
    final timerFontSize = isMobile ? 48.0 : 64.0;
    final titleFontSize = isMobile ? 16.0 : 20.0;

    return Scaffold(
      appBar: AppBar(title: const Text('Focus Timer')),
      body: email == null
          ? const Center(child: Text('Please sign in again.'))
          : AnimatedBuilder(
              animation: FocusSessionService.instance,
              builder: (context, _) {
                final service = FocusSessionService.instance;
                final remaining = Duration(seconds: service.remainingSeconds);
                final subject = service.activeSubject ?? 'No active session';
                final isRunning = service.isRunning;
                final hasActiveSession = service.activeSubject != null;
                final sessions = service.getSessions(email).take(5).toList();

                return ListView(
                  padding: EdgeInsets.all(padding),
                  children: [
                    Container(
                      padding: EdgeInsets.all(padding),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF0A7F39), Color(0xFF0FC15C)],
                        ),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Pomodoro Session',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: titleFontSize,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          SizedBox(height: isMobile ? 12 : 16),
                          Center(
                            child: Text(
                              _formatRemaining(remaining),
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: timerFontSize,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          SizedBox(height: isMobile ? 8 : 12),
                          Center(
                            child: Text(
                              subject,
                              style: const TextStyle(color: Colors.white70),
                              textAlign: TextAlign.center,
                            ),
                          ),
                          SizedBox(height: isMobile ? 16 : 24),
                          if (isMobile)
                            Column(
                              children: [
                                ElevatedButton(
                                  onPressed: isRunning
                                      ? service.pauseSession
                                      : (hasActiveSession
                                            ? service.resumeSession
                                            : null),
                                  child: SizedBox(
                                    width: double.infinity,
                                    child: Center(
                                      child: Text(
                                        isRunning
                                            ? 'Pause'
                                            : (hasActiveSession
                                                  ? 'Resume'
                                                  : 'Start first'),
                                      ),
                                    ),
                                  ),
                                ),
                                SizedBox(height: isMobile ? 8 : 12),
                                OutlinedButton(
                                  onPressed: service.resetCurrentSession,
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: Colors.white,
                                    side: const BorderSide(color: Colors.white),
                                  ),
                                  child: SizedBox(
                                    width: double.infinity,
                                    child: const Center(child: Text('Reset')),
                                  ),
                                ),
                              ],
                            )
                          else
                            Row(
                              children: [
                                Expanded(
                                  child: ElevatedButton(
                                    onPressed: isRunning
                                        ? service.pauseSession
                                        : (hasActiveSession
                                              ? service.resumeSession
                                              : null),
                                    child: Text(
                                      isRunning
                                          ? 'Pause'
                                          : (hasActiveSession
                                                ? 'Resume'
                                                : 'Start first'),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: OutlinedButton(
                                    onPressed: service.resetCurrentSession,
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: Colors.white,
                                      side: const BorderSide(
                                        color: Colors.white,
                                      ),
                                    ),
                                    child: const Text('Reset'),
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                    SizedBox(height: isMobile ? 20 : 28),
                    TextField(
                      controller: _subjectController,
                      decoration: const InputDecoration(
                        labelText: 'Study subject',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    SizedBox(height: isMobile ? 12 : 16),
                    TextField(
                      controller: _durationController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Duration (minutes)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    SizedBox(height: isMobile ? 12 : 16),
                    ElevatedButton.icon(
                      onPressed: _startSession,
                      icon: const Icon(Icons.play_arrow),
                      label: SizedBox(
                        width: double.infinity,
                        child: Center(
                          child: Text(
                            'Start focus session',
                            style: TextStyle(fontSize: isMobile ? 14 : 16),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(height: isMobile ? 20 : 28),
                    Text(
                      'Recent Sessions',
                      style: TextStyle(
                        fontSize: isMobile ? 16 : 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: isMobile ? 8 : 12),
                    if (sessions.isEmpty)
                      const Text('No completed sessions yet.')
                    else
                      ...sessions.map(
                        (session) => ListTile(
                          contentPadding: EdgeInsets.symmetric(
                            vertical: isMobile ? 4 : 8,
                          ),
                          leading: const Icon(Icons.check_circle_outline),
                          title: Text(
                            session.subject,
                            style: TextStyle(fontSize: isMobile ? 14 : 16),
                          ),
                          subtitle: Text(
                            '${session.durationMinutes} min completed',
                            style: TextStyle(fontSize: isMobile ? 12 : 14),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
    );
  }
}
