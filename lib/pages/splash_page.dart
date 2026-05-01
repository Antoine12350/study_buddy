import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../app/router/app_routes.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 1400), _handleNavigation);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _handleNavigation() async {
    if (!mounted) {
      return;
    }

    context.goNamed(AppRoutes.loginName);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[Color(0xFF014737), Color(0xFF013428)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: <Widget>[
              const Spacer(),
              Container(
                width: 140,
                height: 140,
                decoration: BoxDecoration(
                  color: const Color(0xFFE5F3EA),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: const Icon(
                  Icons.menu_book_rounded,
                  size: 64,
                  color: Color(0xFF014737),
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'Study Buddy',
                style: TextStyle(
                  fontSize: 44,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFFB9E8CE),
                ),
              ),
              const SizedBox(height: 14),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 24),
                child: Text(
                  'Cultivating a space for deep concentration.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Color(0xFFC2D8CB),
                    fontSize: 18,
                    height: 1.45,
                  ),
                ),
              ),
              const Spacer(),
              const CircularProgressIndicator(
                strokeWidth: 2.4,
                color: Color(0xFFB9E8CE),
              ),
              const Spacer(),
              const Padding(
                padding: EdgeInsets.only(bottom: 18),
                child: Text(
                  'THE SCHOLARLY ATRIUM • EST. 2024',
                  style: TextStyle(
                    color: Color(0xFF7FA799),
                    letterSpacing: 3,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
