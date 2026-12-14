import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'home_shell_screen.dart';
import 'login_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  static const Color _skyBg = Color(0xFFEAF3FF);
  static const Color _skyBar = Color(0xFFDCEBFF);
  static const Color _skyAccent = Color(0xFF2563EB);
  static const Color _skyInk = Color(0xFF0F2942);
  static const Color _skyMuted = Color(0xFF2B4C6F);

  late final AnimationController _pulseController;
  late final Animation<double> _pulseAnimation;
  Timer? _navigationTimer;
  bool _hasNavigated = false;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.94, end: 1.06).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _navigationTimer = Timer(const Duration(milliseconds: 1400), _goNext);
  }

  Future<void> _goNext() async {
    if (!mounted || _hasNavigated) return;
    _hasNavigated = true;

    Widget destination = const LoginScreen();
    try {
      final prefs = await SharedPreferences.getInstance();
      final forceLogin = prefs.getBool('hemeroteca_force_login') ?? false;
      final user = FirebaseAuth.instance.currentUser;

      if (!forceLogin && user != null) {
        destination = const HomeShellScreen();
      }
    } catch (_) {
      destination = const LoginScreen();
    }

    if (!mounted) return;
    Navigator.of(context)
        .pushReplacement(MaterialPageRoute<void>(builder: (_) => destination));
  }

  @override
  void dispose() {
    _navigationTimer?.cancel();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _skyBg,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ScaleTransition(
                  scale: _pulseAnimation,
                  child: Container(
                    width: 96,
                    height: 96,
                    decoration: BoxDecoration(
                      color: _skyBar,
                      shape: BoxShape.circle,
                      border: Border.all(color: _skyAccent, width: 2),
                    ),
                    child: const Icon(
                      Icons.sports_soccer,
                      size: 48,
                      color: _skyAccent,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Hemeroteca FC',
                  style: TextStyle(
                    color: _skyInk,
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'v0.1.0',
                  style: TextStyle(
                    color: _skyMuted,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 28),
                const SizedBox(
                  width: 26,
                  height: 26,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.6,
                    color: _skyAccent,
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Consultando la hemeroteca...',
                  style: TextStyle(color: _skyMuted, fontSize: 14),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
