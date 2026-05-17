import 'package:cloud_firestore/cloud_firestore.dart';

enum ReminderType { dueSoon3d, dueToday, overdue3d }

enum ReminderStatus { queued, sent, failed, skipped }

class ReminderLogModel {
  final String id;
  final String gymId;
  final String memberId;
  final DateTime cycleStartDate;
  final DateTime cycleExpiryDate;
  final ReminderType reminderType;
  final String channel;
  final String providerMessageId;
  final ReminderStatus status;
  final String failureReason;
  final DateTime createdAt;
  final DateTime? sentAt;

  const ReminderLogModel({
    required this.id,
    required this.gymId,
    required this.memberId,
    required this.cycleStartDate,
    required this.cycleExpiryDate,
    required this.reminderType,
    required this.channel,
    required this.providerMessageId,
    required this.status,
    required this.failureReason,
    required this.createdAt,
    required this.sentAt,
  });

  factory ReminderLogModel.fromMap(Map<String, dynamic> map, String id) {
    return ReminderLogModel(
      id: id,
      gymId: map['gymId'] as String? ?? '',
      memberId: map['memberId'] as String? ?? '',
      cycleStartDate:
          (map['cycleStartDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      cycleExpiryDate:
          (map['cycleExpiryDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      reminderType: ReminderType.values.firstWhere(
        (value) => value.name == map['reminderType'],
        orElse: () => ReminderType.dueSoon3d,
      ),
      channel: map['channel'] as String? ?? 'whatsapp',
      providerMessageId: map['providerMessageId'] as String? ?? '',
      status: ReminderStatus.values.firstWhere(
        (value) => value.name == map['status'],
        orElse: () => ReminderStatus.queued,
      ),
      failureReason: map['failureReason'] as String? ?? '',
      createdAt:
          (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      sentAt: (map['sentAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'gymId': gymId,
      'memberId': memberId,
      'cycleStartDate': Timestamp.fromDate(cycleStartDate),
      'cycleExpiryDate': Timestamp.fromDate(cycleExpiryDate),
      'reminderType': reminderType.name,
      'channel': channel,
      'providerMessageId': providerMessageId,
      'status': status.name,
      'failureReason': failureReason,
      'createdAt': Timestamp.fromDate(createdAt),
      'sentAt': sentAt == null ? null : Timestamp.fromDate(sentAt!),
    };
  }
}
