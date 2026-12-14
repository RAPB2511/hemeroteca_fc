import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../screens/home_shell_screen.dart';
import '../screens/login_screen.dart';
import '../screens/ranking_screen.dart';
import '../screens/user_profile_screen.dart';

class AppDrawer extends StatefulWidget {
  const AppDrawer({super.key, this.onOpenQuiz});

  final VoidCallback? onOpenQuiz;

  static const Color _skyBg = Color(0xFFEAF3FF);
  static const Color _skyBar = Color(0xFFDCEBFF);
  static const Color _skyCard = Color(0xFFF4F9FF);
  static const Color _skyAccent = Color(0xFF2563EB);
  static const Color _skyBorder = Color(0xFF93C5FD);
  static const Color _skyInk = Color(0xFF0F2942);
  static const Color _skyMuted = Color(0xFF2B4C6F);

  @override
  State<AppDrawer> createState() => _AppDrawerState();
}

class _AppDrawerState extends State<AppDrawer> {
  String? _resolvedNickname;

  @override
  void initState() {
    super.initState();
    _loadHeaderNickname();
  }

  Future<void> _loadHeaderNickname() async {
    final user = FirebaseAuth.instance.currentUser;
    final prefs = await SharedPreferences.getInstance();
    final guestId = prefs.getString('hemeroteca_quiz_guest_id')?.trim();
    final sessionId = (user != null && !user.isAnonymous)
        ? user.uid
        : (guestId != null && guestId.isNotEmpty ? guestId : 'guest');

    String? nick = prefs.getString('hemeroteca_nickname_$sessionId')?.trim();

    if ((nick == null || nick.isEmpty) && user != null && !user.isAnonymous) {
      try {
        final doc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();
        final remoteNick = (doc.data()?['nickname'] ?? '').toString().trim();
        if (remoteNick.isNotEmpty) {
          nick = remoteNick;
          await prefs.setString('hemeroteca_nickname_$sessionId', nick);
        }
      } catch (_) {}
    }

    if (!mounted) return;
    setState(() {
      _resolvedNickname = (nick != null && nick.isNotEmpty) ? nick : null;
    });
  }

  void _openRankingScreen(BuildContext context) {
    final scaffoldState = HomeShellScreen.scaffoldKey.currentState;
    if (scaffoldState != null && scaffoldState.isDrawerOpen) {
      Navigator.of(context).pop();
    } else if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final nav = Navigator.of(context, rootNavigator: true);
      nav.push(
        MaterialPageRoute<void>(
          builder: (_) => const RankingScreen(initialCategoryKey: 'all'),
        ),
      );
    });
  }

  void _openUserProfileScreen(BuildContext context) {
    final scaffoldState = HomeShellScreen.scaffoldKey.currentState;
    if (scaffoldState != null && scaffoldState.isDrawerOpen) {
      Navigator.of(context).pop();
    } else if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final nav = Navigator.of(context, rootNavigator: true);
      nav
          .push(
            MaterialPageRoute<void>(builder: (_) => const UserProfileScreen()),
          )
          .then((_) => _loadHeaderNickname());
    });
  }

  void _openLicensesScreen(BuildContext context) {
    final rootNavigator = Navigator.of(context, rootNavigator: true);
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      rootNavigator.push(
        MaterialPageRoute<void>(builder: (_) => const _AppLicensesScreen()),
      );
    });
  }

  Future<void> _signOutAndReturnToLogin(
    BuildContext context,
    bool isGuest,
  ) async {
    final navigator = Navigator.of(context, rootNavigator: true);
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }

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

    navigator.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  String _providerSubtitle(User? user, bool isGuest) {
    if (isGuest) return 'Sesión de invitado';
    final providers = user!.providerData.map((p) => p.providerId).toList();
    if (providers.contains('google.com')) return 'Cuenta de Google';
    if (providers.contains('apple.com')) return 'Cuenta de Apple';
    return 'Cuenta activa';
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final bool isGuest = user == null || user.isAnonymous;
    final String displayName = _resolvedNickname ??
        (isGuest
            ? 'Invitado'
            : (user.displayName?.trim().isNotEmpty == true
                ? user.displayName!.trim()
                : 'Usuario'));
    final String displaySubtitle = _providerSubtitle(user, isGuest);

    return Drawer(
      backgroundColor: AppDrawer._skyBar,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: AppDrawer._skyBg,
            padding: EdgeInsets.only(
              top: MediaQuery.of(context).padding.top + 20,
              left: 20,
              right: 20,
              bottom: 20,
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: AppDrawer._skyBar,
                  child: Icon(
                    isGuest ? Icons.person_outline : Icons.sports_soccer,
                    color: AppDrawer._skyAccent,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppDrawer._skyInk,
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        displaySubtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppDrawer._skyMuted,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(color: AppDrawer._skyBorder, height: 1),
          Expanded(
            child: Container(
              color: AppDrawer._skyBar,
              child: SafeArea(
                top: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 8),
                    ListTile(
                      leading: const Icon(
                        Icons.person,
                        color: AppDrawer._skyAccent,
                      ),
                      title: const Text(
                        'Usuario',
                        style: TextStyle(
                          color: AppDrawer._skyInk,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(
                        isGuest
                            ? 'Invitado · Configurar nombre o apodo'
                            : 'Ver perfil y nombre o apodo',
                        style: const TextStyle(
                          color: AppDrawer._skyMuted,
                          fontSize: 12,
                        ),
                      ),
                      onTap: () => _openUserProfileScreen(context),
                    ),
                    ListTile(
                      leading: const Icon(
                        Icons.emoji_events,
                        color: AppDrawer._skyAccent,
                      ),
                      title: const Text(
                        'Ranking del quiz',
                        style: TextStyle(
                          color: AppDrawer._skyInk,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: const Text(
                        'Ver ranking por apartados',
                        style: TextStyle(
                          color: AppDrawer._skyMuted,
                          fontSize: 12,
                        ),
                      ),
                      onTap: () => _openRankingScreen(context),
                    ),
                    ListTile(
                      leading: const Icon(
                        Icons.description_outlined,
                        color: AppDrawer._skyAccent,
                      ),
                      title: const Text(
                        'Sobre la app y licencias',
                        style: TextStyle(
                          color: AppDrawer._skyInk,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: const Text(
                        'Ver licencias de código abierto',
                        style: TextStyle(
                          color: AppDrawer._skyMuted,
                          fontSize: 12,
                        ),
                      ),
                      onTap: () => _openLicensesScreen(context),
                    ),
                    const Spacer(),
                    const Divider(color: AppDrawer._skyBorder, height: 1),
                    ListTile(
                      tileColor: AppDrawer._skyCard.withValues(alpha: 0.6),
                      leading: Icon(
                        isGuest ? Icons.login : Icons.logout,
                        color: AppDrawer._skyAccent,
                      ),
                      title: Text(
                        isGuest ? 'Cambiar método de entrada' : 'Cerrar sesión',
                        style: const TextStyle(
                          color: AppDrawer._skyInk,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: const Text(
                        'Volver a la pantalla de inicio de sesión',
                        style: TextStyle(
                          color: AppDrawer._skyMuted,
                          fontSize: 12,
                        ),
                      ),
                      onTap: () => _signOutAndReturnToLogin(context, isGuest),
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PackageLicenseSummary {
  const _PackageLicenseSummary({
    required this.packageName,
    required this.entries,
  });

  final String packageName;
  final List<LicenseEntry> entries;
}

class _AppLicensesScreen extends StatefulWidget {
  const _AppLicensesScreen();

  @override
  State<_AppLicensesScreen> createState() => _AppLicensesScreenState();
}

class _AppLicensesScreenState extends State<_AppLicensesScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  late final Future<List<_PackageLicenseSummary>> _licensesFuture;

  @override
  void initState() {
    super.initState();
    _licensesFuture = _loadLicenses();
  }

  Future<List<_PackageLicenseSummary>> _loadLicenses() async {
    final grouped = <String, List<LicenseEntry>>{};
    await for (final entry in LicenseRegistry.licenses) {
      final pkg =
          entry.packages.isNotEmpty ? entry.packages.join(', ') : 'General';
      grouped.putIfAbsent(pkg, () => <LicenseEntry>[]).add(entry);
    }

    final list = grouped.entries
        .map(
          (e) => _PackageLicenseSummary(packageName: e.key, entries: e.value),
        )
        .toList()
      ..sort(
        (a, b) => a.packageName.toLowerCase().compareTo(
              b.packageName.toLowerCase(),
            ),
      );
    return list;
  }

  void _showPackageDetail(_PackageLicenseSummary pkg) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppDrawer._skyCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: AppDrawer._skyBorder),
        ),
        title: Text(
          pkg.packageName,
          style: const TextStyle(
            color: AppDrawer._skyInk,
            fontWeight: FontWeight.bold,
            fontSize: 17,
          ),
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final entry in pkg.entries) ...[
                  for (final paragraph in entry.paragraphs)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Text(
                        paragraph.text,
                        style: const TextStyle(
                          color: AppDrawer._skyInk,
                          fontSize: 12.5,
                          fontStyle: FontStyle.normal,
                        ),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppDrawer._skyAccent,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: AppDrawer._skyBg,
      drawer: AppDrawer(
        onOpenQuiz: () => HomeShellScreen.goToTabFromOutside(context, 2),
      ),
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: AppDrawer._skyBar,
        foregroundColor: AppDrawer._skyInk,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.menu, color: AppDrawer._skyInk),
          tooltip: 'Abrir menú',
          onPressed: () => _scaffoldKey.currentState?.openDrawer(),
        ),
        title: const Text(
          'Licencias',
          style: TextStyle(
            color: AppDrawer._skyInk,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: FutureBuilder<List<_PackageLicenseSummary>>(
        future: _licensesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final packages = snapshot.data ?? const <_PackageLicenseSummary>[];
          return ListView.separated(
            padding: const EdgeInsets.all(14),
            itemCount: packages.length + 1,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              if (index == 0) {
                return Card(
                  color: AppDrawer._skyCard,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: const BorderSide(color: AppDrawer._skyBorder),
                  ),
                  child: const Padding(
                    padding: EdgeInsets.all(16),
                    child: Column(
                      children: [
                        Icon(
                          Icons.sports_soccer,
                          size: 44,
                          color: AppDrawer._skyAccent,
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Hemeroteca FC',
                          style: TextStyle(
                            color: AppDrawer._skyInk,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'v0.1.0',
                          style: TextStyle(
                            color: AppDrawer._skyMuted,
                            fontSize: 13,
                          ),
                        ),
                        SizedBox(height: 6),
                        Text(
                          'Powered by Flutter',
                          style: TextStyle(
                            color: AppDrawer._skyAccent,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }

              final pkg = packages[index - 1];
              final count = pkg.entries.length;
              return Card(
                color: AppDrawer._skyCard,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: const BorderSide(color: AppDrawer._skyBorder),
                ),
                child: ListTile(
                  title: Text(
                    pkg.packageName,
                    style: const TextStyle(
                      color: AppDrawer._skyInk,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    count == 1 ? '1 licencia' : '$count licencias',
                    style: const TextStyle(
                      color: AppDrawer._skyMuted,
                      fontSize: 12.5,
                    ),
                  ),
                  trailing: const Icon(
                    Icons.chevron_right,
                    color: AppDrawer._skyAccent,
                  ),
                  onTap: () => _showPackageDetail(pkg),
                ),
              );
            },
          );
        },
      ),
      bottomNavigationBar: Container(
        color: AppDrawer._skyBar,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: SizedBox(
              height: 48,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppDrawer._skyAccent,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () => HomeShellScreen.goToTabFromOutside(context, 0),
                icon: const Icon(Icons.home),
                label: const Text(
                  'Inicio',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
