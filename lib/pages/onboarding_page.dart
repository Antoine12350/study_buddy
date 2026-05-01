import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../app/router/app_routes.dart';

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final PageController _pageController = PageController();
  int _index = 0;

  static const List<({String title, String body, IconData icon})>
  _slides = <({String title, String body, IconData icon})>[
    (
      title: 'Curate your academic journey with intention.',
      body:
          'Organize your semester as chapters, not chaos. Plan priorities and deadlines with clarity.',
      icon: Icons.event_note,
    ),
    (
      title: 'Enter the Atrium of Focus.',
      body:
          'Use guided Pomodoro sessions to study in calm rhythm and build daily momentum.',
      icon: Icons.timer_outlined,
    ),
    (
      title: 'Shared silence, global connection.',
      body:
          'Join rooms, share notes, and focus alongside peers with synchronized study sessions.',
      icon: Icons.groups_2_outlined,
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isLast = _index == _slides.length - 1;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              child: Row(
                children: <Widget>[
                  const Text(
                    'Study Buddy',
                    style: TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF014737),
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () => context.goNamed(AppRoutes.loginName),
                    child: const Text('Skip'),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _slides.length,
                onPageChanged: (value) {
                  setState(() {
                    _index = value;
                  });
                },
                itemBuilder: (context, i) {
                  final slide = _slides[i];
                  return Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Expanded(
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(28),
                              gradient: const LinearGradient(
                                colors: <Color>[
                                  Color(0xFFE9F4ED),
                                  Color(0xFFD4E8DB),
                                ],
                              ),
                            ),
                            child: Center(
                              child: Icon(
                                slide.icon,
                                size: 110,
                                color: const Color(0xFF014737),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 28),
                        Text(
                          slide.title,
                          style: const TextStyle(
                            fontSize: 34,
                            height: 1.1,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0F221C),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          slide.body,
                          style: const TextStyle(
                            fontSize: 18,
                            color: Color(0xFF41504A),
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 22),
              child: Column(
                children: <Widget>[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List<Widget>.generate(_slides.length, (i) {
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 240),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: i == _index ? 24 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: i == _index
                              ? const Color(0xFF01513F)
                              : const Color(0xFFBFD3C8),
                          borderRadius: BorderRadius.circular(16),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF01513F),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      onPressed: () {
                        if (isLast) {
                          context.goNamed(AppRoutes.loginName);
                        } else {
                          _pageController.nextPage(
                            duration: const Duration(milliseconds: 260),
                            curve: Curves.easeOut,
                          );
                        }
                      },
                      child: Text(isLast ? 'Enter Study Buddy' : 'Continue'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
