import 'package:cloud_firestore/cloud_firestore.dart';

class RankingEntry {
  const RankingEntry({
    required this.uid,
    required this.playerName,
    required this.isGuest,
    required this.points,
    required this.correctAnswers,
    required this.answeredCount,
    this.accountTag = 'CUENTA',
    this.updatedAt,
  });

  final String uid;
  final String playerName;
  final bool isGuest;
  final int points;
  final int correctAnswers;
  final int answeredCount;
  final String accountTag;
  final DateTime? updatedAt;

  factory RankingEntry.fromMap(String docId, Map<String, dynamic> data) {
    final ts = data['updatedAt'];
    final isGuest = (data['isGuest'] as bool?) ?? false;
    final rawTag = (data['accountTag'] as String?)?.trim();
    final resolvedTag = (rawTag != null && rawTag.isNotEmpty)
        ? rawTag
        : (isGuest ? 'INVITADO' : 'CUENTA');

    return RankingEntry(
      uid: (data['uid'] as String?) ?? docId,
      playerName: (data['playerName'] as String?) ?? 'Aficionado',
      isGuest: isGuest,
      points: (data['points'] as num?)?.toInt() ?? 0,
      correctAnswers: (data['correctAnswers'] as num?)?.toInt() ?? 0,
      answeredCount: (data['answeredCount'] as num?)?.toInt() ?? 0,
      accountTag: resolvedTag,
      updatedAt: ts is Timestamp ? ts.toDate() : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'playerName': playerName,
      'isGuest': isGuest,
      'accountTag': accountTag,
      'points': points,
      'correctAnswers': correctAnswers,
      'answeredCount': answeredCount,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }
}
