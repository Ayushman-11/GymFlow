import 'package:cloud_firestore/cloud_firestore.dart';

enum ChallengeTemplateType { mostCheckIns, hitTargetCheckIns, longestStreak }

enum ChallengeStatus { draft, active, completed, archived }

class ChallengeModel {
  final String id;
  final String gymId;
  final String monthKey;
  final ChallengeTemplateType type;
  final String title;
  final String description;
  final int targetValue;
  final ChallengeStatus status;
  final String rewardText;
  final String createdBy;
  final DateTime createdAt;
  final DateTime updatedAt;

  const ChallengeModel({
    required this.id,
    required this.gymId,
    required this.monthKey,
    required this.type,
    required this.title,
    required this.description,
    required this.targetValue,
    required this.status,
    required this.rewardText,
    required this.createdBy,
    required this.createdAt,
    required this.updatedAt,
  });

  factory ChallengeModel.fromMap(Map<String, dynamic> map, String id) {
    return ChallengeModel(
      id: id,
      gymId: map['gymId'] as String? ?? '',
      monthKey: map['monthKey'] as String? ?? '',
      type: ChallengeTemplateType.values.firstWhere(
        (value) => value.name == map['type'],
        orElse: () => ChallengeTemplateType.mostCheckIns,
      ),
      title: map['title'] as String? ?? '',
      description: map['description'] as String? ?? '',
      targetValue: (map['targetValue'] as num?)?.toInt() ?? 0,
      status: ChallengeStatus.values.firstWhere(
        (value) => value.name == map['status'],
        orElse: () => ChallengeStatus.active,
      ),
      rewardText: map['rewardText'] as String? ?? '',
      createdBy: map['createdBy'] as String? ?? '',
      createdAt:
          (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt:
          (map['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'gymId': gymId,
      'monthKey': monthKey,
      'type': type.name,
      'title': title,
      'description': description,
      'targetValue': targetValue,
      'status': status.name,
      'rewardText': rewardText,
      'createdBy': createdBy,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }
}
