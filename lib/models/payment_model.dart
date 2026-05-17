import 'package:cloud_firestore/cloud_firestore.dart';

enum PaymentStatus { settled, pending, failed }

class PaymentModel {
  final String id;
  final String gymId;
  final String memberId;
  final String memberName;
  final String planLabel;
  final double amount;
  final PaymentStatus status;
  final DateTime date;
  final String method; // 'CASH', 'ONLINE', etc.

  PaymentModel({
    required this.id,
    required this.gymId,
    required this.memberId,
    required this.memberName,
    required this.planLabel,
    required this.amount,
    required this.status,
    required this.date,
    required this.method,
  });

  factory PaymentModel.fromMap(Map<String, dynamic> map, String id) {
    return PaymentModel(
      id: id,
      gymId: map['gymId'] ?? '',
      memberId: map['memberId'] ?? '',
      memberName: map['memberName'] ?? '',
      planLabel: map['planLabel'] ?? '',
      amount: (map['amount'] ?? 0.0).toDouble(),
      status: PaymentStatus.values.firstWhere(
        (s) => s.name == map['status'],
        orElse: () => PaymentStatus.pending,
      ),
      date: (map['date'] as Timestamp?)?.toDate() ?? DateTime.now(),
      method: map['method'] ?? 'ONLINE',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'gymId': gymId,
      'memberId': memberId,
      'memberName': memberName,
      'planLabel': planLabel,
      'amount': amount,
      'status': status.name,
      'date': Timestamp.fromDate(date),
      'method': method,
    };
  }
}
