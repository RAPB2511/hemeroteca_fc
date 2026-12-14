import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' hide EmailAuthProvider;
import 'package:firebase_ui_auth/firebase_ui_auth.dart';
import 'package:firebase_ui_oauth_apple/firebase_ui_oauth_apple.dart';
import 'package:firebase_ui_oauth_google/firebase_ui_oauth_google.dart';
import 'package:flutter/material.dart';

import 'home_shell_screen.dart';
import 'user_profile_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.onLoginSuccess});

  final VoidCallback? onLoginSuccess;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  static const String _webClientId =
      '1076389352297-lq5s579kqmek2m3t4r73smqse8q30o23.apps.googleusercontent.com';

  static const Color _skyBg = Color(0xFFEAF3FF);
  static const Color _skyField = Color(0xFFF4F9FF);
  static const Color _skyAccent = Color(0xFF2563EB);
  static const Color _skyBorder = Color(0xFF93C5FD);
  static const Color _skyInk = Color(0xFF0F2942);
  static const Color _skyMuted = Color(0xFF2B4C6F);

  bool _isGuestLoading = false;
  bool _handlingAuthResult = false;

  void _goHomeDirect() {
    if (!mounted) return;
    if (widget.onLoginSuccess != null) {
      widget.onLoginSuccess!();
      return;
    }
    Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const HomeShellScreen()),
      (route) => false,
    );
  }

  Future<void> _onAuthenticatedUser() async {
    if (!mounted || _handlingAuthResult) return;
    _handlingAuthResult = true;

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null && !user.isAnonymous) {
        final doc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();
        final nick = (doc.data()?['nickname'] ?? '').toString().trim();

        if (!mounted) return;
        if (nick.isEmpty) {
          Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
            MaterialPageRoute(
              builder: (_) =>
                  const UserProfileScreen(requireNicknameSetup: true),
            ),
            (route) => false,
          );
          return;
        }
      }
      _goHomeDirect();
    } catch (e) {
      debugPrint('Error comprobando apodo de usuario: $e');
      _goHomeDirect();
    } finally {
      _handlingAuthResult = false;
    }
  }

  Future<void> _signInAsGuest() async {
    debugPrint('>>> Pulsado Entrar como invitado');
    if (_isGuestLoading) return;
    setState(() => _isGuestLoading = true);

    try {
      await FirebaseAuth.instance.signInAnonymously().timeout(
        const Duration(seconds: 3),
      );
      debugPrint('>>> signInAnonymously completado');
    } catch (e) {
      debugPrint('>>> signInAnonymously omitido/fallido en entorno: $e');
    } finally {
      if (mounted) {
        setState(() => _isGuestLoading = false);
      }
    }

    _goHomeDirect();
  }

  @override
  Widget build(BuildContext context) {
    final baseTheme = Theme.of(context);

    return Theme(
      data: baseTheme.copyWith(
        brightness: Brightness.light,
        scaffoldBackgroundColor: _skyBg,
        canvasColor: _skyBg,
        colorScheme: baseTheme.colorScheme.copyWith(
          brightness: Brightness.light,
          primary: _skyAccent,
          onPrimary: Colors.white,
          surface: _skyBg,
          onSurface: _skyInk,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: _skyField,
          labelStyle: const TextStyle(color: _skyMuted),
          hintStyle: const TextStyle(color: _skyMuted),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: _skyBorder),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: _skyBorder),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: _skyAccent, width: 1.8),
          ),
        ),
      ),
      child: Scaffold(
        backgroundColor: _skyBg,
        resizeToAvoidBottomInset: true,
        body: SignInScreen(
          providers: [
            EmailAuthProvider(),
            GoogleProvider(clientId: _webClientId),
            AppleProvider(),
          ],
          actions: [
            AuthStateChangeAction<SignedIn>((context, state) {
              _onAuthenticatedUser();
            }),
            AuthStateChangeAction<UserCreated>((context, state) {
              _onAuthenticatedUser();
            }),
            AuthStateChangeAction<AuthFailed>((context, state) {
              debugPrint('Error de autenticación: ${state.exception}');
              if (mounted) {
                setState(() {
                  _isGuestLoading = false;
                  _handlingAuthResult = false;
                });
              }
            }),
          ],
          headerBuilder: (context, constraints, shrinkOffset) {
            return Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
              color: _skyBg,
              child: const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.sports_soccer, size: 46, color: _skyAccent),
                  SizedBox(height: 8),
                  Text(
                    'Hemeroteca FC',
                    style: TextStyle(
                      color: _skyInk,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Inicia sesión o entra como invitado',
                    style: TextStyle(color: _skyMuted, fontSize: 13),
                  ),
                ],
              ),
            );
          },
          footerBuilder: (context, action) {
            return Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Row(
                    children: [
                      Expanded(child: Divider(color: _skyBorder)),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 10),
                        child: Text(
                          'O BIEN',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: _skyMuted,
                          ),
                        ),
                      ),
                      Expanded(child: Divider(color: _skyBorder)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: OutlinedButton.icon(
                      onPressed: _isGuestLoading ? null : _signInAsGuest,
                      style: OutlinedButton.styleFrom(
                        backgroundColor: _skyField,
                        foregroundColor: _skyInk,
                        side: const BorderSide(color: _skyAccent),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: _isGuestLoading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: _skyAccent,
                              ),
                            )
                          : const Icon(Icons.person_outline, color: _skyAccent),
                      label: Text(
                        _isGuestLoading
                            ? 'Entrando como invitado...'
                            : 'Entrar como invitado',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          color: _skyInk,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
