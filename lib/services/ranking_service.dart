import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/ranking_entry.dart';

class RankingService {
  RankingService({FirebaseFirestore? firestore, FirebaseAuth? auth})
      : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  static const String _prefGuestIdKey = 'hemeroteca_quiz_guest_id';

  CollectionReference<Map<String, dynamic>> get _rankingCol =>
      _firestore.collection('ranking');

  String accountTagForUser(User? user) {
    if (user == null || user.isAnonymous) return 'INVITADO';
    final providers = user.providerData.map((p) => p.providerId).toList();
    if (providers.contains('google.com')) return 'GOOGLE';
    if (providers.contains('apple.com')) return 'APPLE';
    return 'CUENTA';
  }

  String sessionScopeKey(User? user, String? guestId) {
    if (user != null && !user.isAnonymous) {
      return 'user_${user.uid}';
    }
    final cleanGuest = (guestId ?? '').trim();
    return cleanGuest.isNotEmpty ? 'guest_$cleanGuest' : 'guest_default';
  }

  Future<String> _resolvePlayerName(User user, String scopeKey) async {
    final prefs = await SharedPreferences.getInstance();
    final savedNick = prefs.getString('hemeroteca_nickname_$scopeKey')?.trim();
    if (savedNick != null && savedNick.isNotEmpty) {
      return savedNick;
    }

    if (!user.isAnonymous) {
      try {
        final doc = await _firestore.collection('users').doc(user.uid).get();
        final remoteNick = (doc.data()?['nickname'] ?? '').toString().trim();
        if (remoteNick.isNotEmpty) {
          await prefs.setString('hemeroteca_nickname_$scopeKey', remoteNick);
          return remoteNick;
        }
      } catch (_) {}

      final displayName = user.displayName?.trim();
      if (displayName != null && displayName.isNotEmpty) {
        return displayName;
      }
    }

    final shortId = user.uid.length >= 4 ? user.uid.substring(0, 4) : user.uid;
    return user.isAnonymous ? 'Invitado_$shortId' : 'Jugador_$shortId';
  }

  Future<void> recordAnswerResult({
    required bool isCorrect,
    int pointsPerCorrect = 10,
  }) async {
    final user = _auth.currentUser;
    if (user == null) return;

    final prefs = await SharedPreferences.getInstance();
    final guestId = prefs.getString(_prefGuestIdKey)?.trim();
    final scopeKey = sessionScopeKey(user, guestId);
    final tag = accountTagForUser(user);
    final nick = await _resolvePlayerName(user, scopeKey);

    final earnedPoints = isCorrect ? pointsPerCorrect : 0;
    final earnedCorrect = isCorrect ? 1 : 0;
    final docId = '${scopeKey}_${user.uid}';
    final docRef = _rankingCol.doc(docId);

    await docRef.set({
      'uid': user.uid,
      'sessionScope': scopeKey,
      'nickname': nick,
      'playerName': '$nick · [$tag]',
      'accountTag': tag,
      'isGuest': user.isAnonymous,
      'points': FieldValue.increment(earnedPoints),
      'correctAnswers': FieldValue.increment(earnedCorrect),
      'answeredCount': FieldValue.increment(1),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Stream<List<RankingEntry>> watchTopRanking({int limit = 15}) {
    return _rankingCol
        .orderBy('points', descending: true)
        .limit(limit)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => RankingEntry.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }
}
