import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/ranking_entry.dart';
import '../widgets/app_drawer.dart';
import 'home_shell_screen.dart';

class RankingScreen extends StatefulWidget {
  const RankingScreen({super.key, this.initialCategoryKey = 'all'});

  final String initialCategoryKey;

  @override
  State<RankingScreen> createState() => _RankingScreenState();
}

class _RankingScreenState extends State<RankingScreen> {
  static const String _prefGuestIdKey = 'hemeroteca_quiz_guest_id';

  static const Color _skyBg = Color(0xFFEAF3FF);
  static const Color _skyBar = Color(0xFFDCEBFF);
  static const Color _skyCard = Color(0xFFF4F9FF);
  static const Color _skyAccent = Color(0xFF2563EB);
  static const Color _skyBorder = Color(0xFF93C5FD);
  static const Color _skyInk = Color(0xFF0F2942);
  static const Color _skyMuted = Color(0xFF2B4C6F);

  static const List<({String key, String label})> _tabs = [
    (key: 'all', label: 'Todos (30)'),
    (key: 'multiple_choice', label: 'A, B, C, D'),
    (key: 'true_false', label: 'V / F'),
    (key: 'fill_blank', label: 'Completar'),
  ];

  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  String? _nickname;
  String? _guestId;

  @override
  void initState() {
    super.initState();
    _loadNickname();
  }

  String _formatBadgeLabel(String rawTag, {required bool isGuest}) {
    final cleaned =
        rawTag.replaceAll('[', '').replaceAll(']', '').trim().toLowerCase();
    final source =
        cleaned.isNotEmpty ? cleaned : (isGuest ? 'invitado' : 'google');
    return '${source[0].toUpperCase()}${source.substring(1)}';
  }

  String _accountTag(User? user) {
    if (user == null || user.isAnonymous) return 'Invitado';
    final providers = user.providerData.map((p) => p.providerId).toList();
    if (providers.contains('google.com')) return 'Google';
    if (providers.contains('apple.com')) return 'Apple';
    return 'Cuenta';
  }

  String _sessionScopeKey(User? user, String? guestId) {
    if (user != null && !user.isAnonymous) {
      return 'user_${user.uid}';
    }
    final cleanGuest = (guestId ?? '').trim();
    return cleanGuest.isNotEmpty ? 'guest_$cleanGuest' : 'guest_default';
  }

  String _ownerId(User? user, String? guestId) {
    if (user != null && !user.isAnonymous) {
      return user.uid;
    }
    final cleanGuest = (guestId ?? '').trim();
    return cleanGuest.isNotEmpty ? cleanGuest : 'guest_default';
  }

  Future<void> _loadNickname() async {
    final prefs = await SharedPreferences.getInstance();
    final savedGuestId = prefs.getString(_prefGuestIdKey)?.trim();
    final user = FirebaseAuth.instance.currentUser;
    final scopeKey = _sessionScopeKey(user, savedGuestId);
    final saved = prefs.getString('hemeroteca_nickname_$scopeKey')?.trim();

    if (!mounted) return;
    setState(() {
      _guestId = savedGuestId;
      _nickname = (saved != null && saved.isNotEmpty) ? saved : null;
    });
  }

  Future<void> _changeNickname() async {
    final prefs = await SharedPreferences.getInstance();
    final user = FirebaseAuth.instance.currentUser;
    final isGuest = user == null || user.isAnonymous;
    final guestId = prefs.getString(_prefGuestIdKey)?.trim();
    final scopeKey = _sessionScopeKey(user, guestId);
    final ownerId = _ownerId(user, guestId);
    final tag = _accountTag(user);
    final controller = TextEditingController(text: _nickname ?? '');

    if (!mounted) return;
    final newNick = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _skyCard,
        title: const Text(
          'Apodo para el ranking',
          style: TextStyle(color: _skyInk, fontWeight: FontWeight.bold),
        ),
        content: TextField(
          controller: controller,
          maxLength: 18,
          autofocus: true,
          style: const TextStyle(color: _skyInk),
          decoration: InputDecoration(
            hintText: 'Ej. mochifc',
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: _skyBorder),
            ),
          ),
          onSubmitted: (v) => Navigator.pop(ctx, v.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, null),
            child: const Text('Cancelar', style: TextStyle(color: _skyMuted)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _skyAccent,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Guardar'),
          ),
        ],
      ),
    );

    final clean = newNick?.trim();
    if (clean == null || clean.isEmpty) return;

    await prefs.setString('hemeroteca_nickname_$scopeKey', clean);
    await prefs.setString('hemeroteca_account_tag_$scopeKey', tag);
    if (mounted) {
      setState(() {
        _guestId = guestId;
        _nickname = clean;
      });
    }

    try {
      final snap = await FirebaseFirestore.instance
          .collection('quiz_category_rankings')
          .where('uid', isEqualTo: ownerId)
          .get();
      for (final doc in snap.docs) {
        final docGuest = (doc.data()['isGuest'] as bool?) ?? isGuest;
        if (docGuest == isGuest) {
          await doc.reference.set({
            'nickname': clean,
            'playerName': clean,
            'accountTag': tag,
            'isGuest': isGuest,
          }, SetOptions(merge: true));
        }
      }
    } catch (e) {
      debugPrint('Error actualizando apodo: $e');
    }
  }

  void _selectBottomTab(int index) {
    HomeShellScreen.goToTabFromOutside(context, index);
  }

  Stream<List<RankingEntry>> _watchCategory(String categoryKey) {
    return FirebaseFirestore.instance
        .collection('quiz_category_rankings')
        .where('category', isEqualTo: categoryKey)
        .snapshots()
        .map((snap) {
      final list = snap.docs.map((doc) {
        final entry = RankingEntry.fromMap(doc.id, doc.data());
        final cleanNick = entry.playerName.split(' · ').first.trim();
        final formattedTag = _formatBadgeLabel(
          entry.accountTag,
          isGuest: entry.isGuest,
        );
        return RankingEntry(
          uid: entry.uid,
          playerName: cleanNick.isNotEmpty ? cleanNick : 'Aficionado',
          isGuest: entry.isGuest,
          points: entry.points,
          correctAnswers: entry.correctAnswers,
          answeredCount: entry.answeredCount,
          accountTag: formattedTag,
          updatedAt: entry.updatedAt,
        );
      }).toList();

      list.sort((a, b) {
        final byPts = b.points.compareTo(a.points);
        if (byPts != 0) return byPts;
        return b.correctAnswers.compareTo(a.correctAnswers);
      });
      return list;
    });
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final isGuest = user == null || user.isAnonymous;
    final initialIndex = _tabs.indexWhere(
      (t) => t.key == widget.initialCategoryKey,
    );

    return DefaultTabController(
      length: _tabs.length,
      initialIndex: initialIndex < 0 ? 0 : initialIndex,
      child: Scaffold(
        key: _scaffoldKey,
        backgroundColor: _skyBg,
        drawer: AppDrawer(onOpenQuiz: () => _selectBottomTab(2)),
        appBar: AppBar(
          automaticallyImplyLeading: false,
          backgroundColor: _skyAccent,
          foregroundColor: Colors.white,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.menu, color: Colors.white),
            tooltip: 'Abrir menú',
            onPressed: () => _scaffoldKey.currentState?.openDrawer(),
          ),
          title: const Text(
            'Ranking',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
          actions: [
            if (isGuest)
              TextButton.icon(
                style: TextButton.styleFrom(foregroundColor: Colors.white),
                onPressed: _changeNickname,
                icon: const Icon(Icons.edit, size: 16),
                label: Text(
                  (_nickname != null && _nickname!.isNotEmpty)
                      ? _nickname!
                      : 'Apodo',
                ),
              ),
          ],
          bottom: TabBar(
            isScrollable: true,
            labelColor: Colors.white,
            unselectedLabelColor: _skyBar,
            indicatorColor: Colors.white,
            tabs: [for (final tab in _tabs) Tab(text: tab.label)],
          ),
        ),
        body: TabBarView(
          children: [for (final tab in _tabs) _buildCategoryTab(tab.key)],
        ),
        bottomNavigationBar: NavigationBarTheme(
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
      ),
    );
  }

  Widget _buildCategoryTab(String categoryKey) {
    final currentUser = FirebaseAuth.instance.currentUser;
    final activeOwnerId = _ownerId(currentUser, _guestId);
    final activeIsGuest = currentUser == null || currentUser.isAnonymous;

    return StreamBuilder<List<RankingEntry>>(
      stream: _watchCategory(categoryKey),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Aún no hay resultados',
                style: TextStyle(
                  color: _skyInk,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          );
        }

        final rows = snapshot.data ?? const <RankingEntry>[];
        if (rows.isEmpty) {
          return const Center(
            child: Text(
              'Aún no hay resultados',
              style: TextStyle(
                color: _skyInk,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.all(12),
          itemCount: rows.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final item = rows[index];
            final pos = index + 1;
            final isTop3 = pos <= 3;
            final isCurrentSessionRow =
                item.uid == activeOwnerId && item.isGuest == activeIsGuest;
            final badgeText = _formatBadgeLabel(
              item.accountTag,
              isGuest: item.isGuest,
            );

            return Card(
              color: isCurrentSessionRow ? const Color(0xFFEAF3FF) : _skyCard,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(
                  color: isCurrentSessionRow ? _skyAccent : _skyBorder,
                  width: isCurrentSessionRow ? 1.5 : 1,
                ),
              ),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: isTop3 ? _skyAccent : _skyBar,
                  foregroundColor: isTop3 ? Colors.white : _skyInk,
                  child: Text(
                    '$pos',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                title: Row(
                  children: [
                    Flexible(
                      child: Text(
                        item.playerName,
                        style: const TextStyle(
                          color: _skyInk,
                          fontWeight: FontWeight.bold,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: item.isGuest ? _skyBar : const Color(0xFFDBEAFE),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: item.isGuest ? _skyBorder : _skyAccent,
                          width: 0.8,
                        ),
                      ),
                      child: Text(
                        badgeText,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: item.isGuest ? _skyInk : _skyAccent,
                        ),
                      ),
                    ),
                  ],
                ),
                subtitle: Text(
                  'Aciertos: ${item.correctAnswers}/${item.answeredCount}',
                  style: const TextStyle(color: _skyMuted),
                ),
                trailing: Text(
                  '${item.points} pts',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: _skyAccent,
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
