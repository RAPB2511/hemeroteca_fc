import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../widgets/app_drawer.dart';
import 'home_shell_screen.dart';
import 'login_screen.dart';

class UserProfileScreen extends StatefulWidget {
  const UserProfileScreen({super.key, bool? requireNicknameSetup})
      : requireNicknameSetup = requireNicknameSetup ?? false;

  final bool requireNicknameSetup;

  @override
  State<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends State<UserProfileScreen> {
  static const String _prefGuestIdKey = 'hemeroteca_quiz_guest_id';

  static const Color _skyBg = Color(0xFFEAF3FF);
  static const Color _skyBar = Color(0xFFDCEBFF);
  static const Color _skyCard = Color(0xFFF4F9FF);
  static const Color _skyAccent = Color(0xFF2563EB);
  static const Color _skyBorder = Color(0xFF93C5FD);
  static const Color _skyInk = Color(0xFF0F2942);
  static const Color _skyMuted = Color(0xFF2B4C6F);

  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final TextEditingController _nicknameCtrl = TextEditingController();

  String? _guestId;
  String? _previousNormalizedNick;
  bool _loadingPrefs = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  @override
  void dispose() {
    _nicknameCtrl.dispose();
    super.dispose();
  }

  String _sessionKey(User? user, String? guestId) {
    if (user != null && !user.isAnonymous) return user.uid;
    if (guestId != null && guestId.isNotEmpty) return guestId;
    return 'guest';
  }

  String _normalizeUsername(String raw) {
    return raw.trim().toLowerCase().replaceAll(RegExp(r'\s+'), '');
  }

  Future<void> _loadUserData() async {
    final prefs = await SharedPreferences.getInstance();
    final savedGuestId = prefs.getString(_prefGuestIdKey)?.trim();
    final authUser = FirebaseAuth.instance.currentUser;
    final key = _sessionKey(authUser, savedGuestId);

    String? savedNick = prefs.getString('hemeroteca_nickname_$key')?.trim();

    if ((savedNick == null || savedNick.isEmpty) &&
        authUser != null &&
        !authUser.isAnonymous) {
      try {
        final doc = await FirebaseFirestore.instance
            .collection('users')
            .doc(authUser.uid)
            .get();
        final remoteNick = (doc.data()?['nickname'] ?? '').toString().trim();
        if (remoteNick.isNotEmpty) {
          savedNick = remoteNick;
          await prefs.setString('hemeroteca_nickname_$key', savedNick);
        }
      } catch (_) {}
    }

    if (!mounted) return;
    _nicknameCtrl.text = savedNick ?? '';
    _previousNormalizedNick = (savedNick != null && savedNick.isNotEmpty)
        ? _normalizeUsername(savedNick)
        : null;

    setState(() {
      _guestId = savedGuestId;
      _loadingPrefs = false;
    });
  }

  String _authMethodLabel(User? user) {
    if (user == null || user.isAnonymous) {
      return 'Invitado';
    }
    final providerIds = user.providerData.map((p) => p.providerId).toList();
    if (providerIds.contains('google.com')) {
      return 'Cuenta de Google';
    }
    if (providerIds.contains('apple.com')) {
      return 'Cuenta de Apple';
    }
    return 'Cuenta autenticada';
  }

  Future<void> _saveNickname() async {
    final clean = _nicknameCtrl.text.trim();
    final normalized = _normalizeUsername(clean);

    if (clean.length < 3 || normalized.length < 3) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Elige un nombre o apodo de al menos 3 caracteres.'),
        ),
      );
      return;
    }

    setState(() => _saving = true);

    try {
      final authUser = FirebaseAuth.instance.currentUser;
      final bool isSocialAccount = authUser != null && !authUser.isAnonymous;
      final ownerId = isSocialAccount
          ? authUser.uid
          : ((_guestId != null && _guestId!.isNotEmpty) ? _guestId! : 'guest');

      final firestore = FirebaseFirestore.instance;
      final usernameRef = firestore.collection('usernames').doc(normalized);

      bool nickTaken = false;
      await firestore.runTransaction((tx) async {
        final snap = await tx.get(usernameRef);
        if (snap.exists) {
          final existingUid = (snap.data()?['uid'] ?? '').toString();
          if (existingUid.isNotEmpty && existingUid != ownerId) {
            nickTaken = true;
            return;
          }
        }

        if (_previousNormalizedNick != null &&
            _previousNormalizedNick!.isNotEmpty &&
            _previousNormalizedNick != normalized) {
          final oldRef =
              firestore.collection('usernames').doc(_previousNormalizedNick);
          final oldSnap = await tx.get(oldRef);
          if (oldSnap.exists &&
              (oldSnap.data()?['uid'] ?? '').toString() == ownerId) {
            tx.delete(oldRef);
          }
        }

        tx.set(usernameRef, {
          'uid': ownerId,
          'displayName': clean,
          'normalized': normalized,
          'updatedAt': FieldValue.serverTimestamp(),
        });

        if (isSocialAccount) {
          tx.set(
              firestore.collection('users').doc(authUser.uid),
              {
                'nickname': clean,
                'normalizedNickname': normalized,
                'updatedAt': FieldValue.serverTimestamp(),
              },
              SetOptions(merge: true));
        }
      });

      if (nickTaken) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Ese apodo ya está en uso (sin diferenciar mayúsculas o minúsculas).',
            ),
          ),
        );
        return;
      }

      final prefs = await SharedPreferences.getInstance();
      final key = _sessionKey(authUser, _guestId);
      await prefs.setString('hemeroteca_nickname_$key', clean);
      _previousNormalizedNick = normalized;

      if (isSocialAccount) {
        try {
          await authUser.updateDisplayName(clean);
        } catch (e) {
          debugPrint('No se pudo actualizar displayName en Auth: $e');
        }
      }

      try {
        final snap = await firestore
            .collection('quiz_category_rankings')
            .where('uid', isEqualTo: ownerId)
            .get();
        for (final doc in snap.docs) {
          await doc.reference.set({
            'playerName': clean,
          }, SetOptions(merge: true));
        }
      } catch (e) {
        debugPrint('Error sincronizando apodo en Firestore: $e');
      }

      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Nombre / apodo guardado.')));

      if (widget.requireNicknameSetup) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(builder: (_) => const HomeShellScreen()),
        );
      }
    } catch (e) {
      debugPrint('Error validando apodo único: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No se pudo comprobar o guardar el apodo.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  void _selectBottomTab(int index) {
    HomeShellScreen.goToTabFromOutside(context, index);
  }

  Future<void> _goToLogin(bool isGuest) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('hemeroteca_force_login', true);
    } catch (_) {}

    try {
      await GoogleSignIn().signOut();
    } catch (_) {}

    if (!isGuest || FirebaseAuth.instance.currentUser != null) {
      try {
        await FirebaseAuth.instance.signOut();
      } catch (e) {
        debugPrint('Error al cerrar sesión: $e');
      }
    }
    if (!mounted) return;
    Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final bool isGuest = user == null || user.isAnonymous;
    final String authLabel = _authMethodLabel(user);
    final String activeNick = _nicknameCtrl.text.trim();

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: _skyBg,
      drawer: widget.requireNicknameSetup
          ? null
          : AppDrawer(onOpenQuiz: () => _selectBottomTab(2)),
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: _skyAccent,
        foregroundColor: Colors.white,
        elevation: 0,
        leading: widget.requireNicknameSetup
            ? null
            : IconButton(
                icon: const Icon(Icons.menu, color: Colors.white),
                tooltip: 'Abrir menú',
                onPressed: () => _scaffoldKey.currentState?.openDrawer(),
              ),
        title: Text(
          widget.requireNicknameSetup ? 'Elige tu apodo' : 'Usuario',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: _loadingPrefs
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(14),
              children: [
                Card(
                  color: _skyCard,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: const BorderSide(color: _skyBorder),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 28,
                          backgroundColor: _skyBar,
                          child: Icon(
                            isGuest ? Icons.person_outline : Icons.person,
                            color: _skyAccent,
                            size: 30,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                activeNick.isNotEmpty
                                    ? activeNick
                                    : (isGuest ? 'Invitado' : 'Usuario'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: _skyInk,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                authLabel,
                                style: const TextStyle(
                                  color: _skyAccent,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Card(
                  color: _skyCard,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: const BorderSide(color: _skyBorder),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'Nombre o apodo',
                          style: TextStyle(
                            color: _skyInk,
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Se comprobará que no exista otro igual aunque cambies mayúsculas o minúsculas.',
                          style: TextStyle(color: _skyMuted, fontSize: 12.5),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _nicknameCtrl,
                          maxLength: 18,
                          style: const TextStyle(color: _skyInk),
                          decoration: InputDecoration(
                            hintText: 'Ej. mochifc',
                            filled: true,
                            fillColor: Colors.white,
                            counterStyle: const TextStyle(color: _skyMuted),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: const BorderSide(color: _skyBorder),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: const BorderSide(color: _skyBorder),
                            ),
                          ),
                          onChanged: (_) => setState(() {}),
                          onSubmitted: (_) => _saveNickname(),
                        ),
                        const SizedBox(height: 8),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _skyAccent,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          onPressed: _saving ? null : _saveNickname,
                          icon: _saving
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.save_outlined),
                          label: Text(
                            _saving ? 'Guardando...' : 'Guardar nombre o apodo',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Card(
                  color: _skyCard,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: const BorderSide(color: _skyBorder),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Detalles de sesión',
                          style: TextStyle(
                            color: _skyInk,
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Tipo de acceso: $authLabel',
                          style: const TextStyle(color: _skyInk, fontSize: 13),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'ID de sesión: ${user?.uid ?? _guestId ?? 'Local'}',
                          style: const TextStyle(
                            color: _skyMuted,
                            fontSize: 12.5,
                          ),
                        ),
                        const SizedBox(height: 14),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: _skyInk,
                              side: const BorderSide(color: _skyBorder),
                              padding: const EdgeInsets.symmetric(vertical: 11),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            onPressed: () => _goToLogin(isGuest),
                            icon: Icon(isGuest ? Icons.login : Icons.logout),
                            label: Text(
                              isGuest
                                  ? 'Cambiar método de entrada'
                                  : 'Cerrar sesión',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
      bottomNavigationBar: widget.requireNicknameSetup
          ? null
          : NavigationBarTheme(
              data: NavigationBarThemeData(
                height: 68,
                backgroundColor: _skyBar,
                indicatorColor: _skyAccent,
                labelTextStyle: WidgetStateProperty.resolveWith((states) {
                  final selected = states.contains(WidgetState.selected);
                  return TextStyle(
                    color: _skyInk,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                    fontSize: 12,
                  );
                }),
                iconTheme: WidgetStateProperty.resolveWith((states) {
                  final selected = states.contains(WidgetState.selected);
                  return IconThemeData(
                    size: 24,
                    color: selected ? Colors.white : _skyInk,
                  );
                }),
              ),
              child: NavigationBar(
                selectedIndex: 2,
                onDestinationSelected: _selectBottomTab,
                destinations: const [
                  NavigationDestination(
                    icon: Icon(Icons.home_outlined),
                    selectedIcon: Icon(Icons.home),
                    label: 'Inicio',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.favorite_border),
                    selectedIcon: Icon(Icons.favorite),
                    label: 'Favoritos',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.quiz_outlined),
                    selectedIcon: Icon(Icons.quiz),
                    label: 'Quiz',
                  ),
                ],
              ),
            ),
    );
  }
}
