import 'package:cloud_firestore/cloud_firestore.dart';

class LeaderboardEntryModel {
  final String id;
  final String gymId;
  final String memberId;
  final String monthKey;
  final String memberName;
  final int checkInCount;
  final int currentStreakWithinMonth;
  final int bestStreakWithinMonth;
  final int rank;
  final DateTime? lastCheckInAt;
  final Map<String, dynamic> challengeProgress;
  final DateTime updatedAt;

  const LeaderboardEntryModel({
    required this.id,
    required this.gymId,
    required this.memberId,
    required this.monthKey,
    required this.memberName,
    required this.checkInCount,
    required this.currentStreakWithinMonth,
    required this.bestStreakWithinMonth,
    required this.rank,
    required this.lastCheckInAt,
    required this.challengeProgress,
    required this.updatedAt,
  });

  factory LeaderboardEntryModel.fromMap(Map<String, dynamic> map, String id) {
    return LeaderboardEntryModel(
      id: id,
      gymId: map['gymId'] as String? ?? '',
      memberId: map['memberId'] as String? ?? '',
      monthKey: map['monthKey'] as String? ?? '',
      memberName: map['memberName'] as String? ?? '',
      checkInCount: (map['checkInCount'] as num?)?.toInt() ?? 0,
      currentStreakWithinMonth:
          (map['currentStreakWithinMonth'] as num?)?.toInt() ?? 0,
      bestStreakWithinMonth:
          (map['bestStreakWithinMonth'] as num?)?.toInt() ?? 0,
      rank: (map['rank'] as num?)?.toInt() ?? 0,
      lastCheckInAt: (map['lastCheckInAt'] as Timestamp?)?.toDate(),
      challengeProgress:
          Map<String, dynamic>.from(map['challengeProgress'] as Map? ?? {}),
      updatedAt:
          (map['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'gymId': gymId,
      'memberId': memberId,
      'monthKey': monthKey,
      'memberName': memberName,
      'checkInCount': checkInCount,
      'currentStreakWithinMonth': currentStreakWithinMonth,
      'bestStreakWithinMonth': bestStreakWithinMonth,
      'rank': rank,
      'lastCheckInAt': lastCheckInAt == null
          ? null
          : Timestamp.fromDate(lastCheckInAt!),
      'challengeProgress': challengeProgress,
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }
}
