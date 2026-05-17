import 'package:cloud_firestore/cloud_firestore.dart';

enum MembershipPlan { monthly, threeMonths, sixMonths, yearly }

enum MemberStatus { active, expired, pending }

class MemberModel {
  final String id;
  final String gymId;
  final String name;
  final String phone;
  final String email;
  final MembershipPlan plan;
  final double
  planPrice; // stored price from gym settings at time of enrollment
  final MemberStatus status;
  final DateTime startDate;
  final DateTime expiryDate;
  final bool feesPaid;
  final String? photoUrl;
  final String? userId; // linked auth user if member has app access
  final String normalizedPhone;
  final bool whatsappOptIn;
  final String preferredChannel;
  final DateTime createdAt;

  MemberModel({
    required this.id,
    required this.gymId,
    required this.name,
    required this.phone,
    required this.email,
    required this.plan,
    required this.planPrice,
    required this.status,
    required this.startDate,
    required this.expiryDate,
    required this.feesPaid,
    this.photoUrl,
    this.userId,
    required this.normalizedPhone,
    required this.whatsappOptIn,
    required this.preferredChannel,
    required this.createdAt,
  });

  String get planLabel {
    switch (plan) {
      case MembershipPlan.monthly:
        return 'Monthly';
      case MembershipPlan.threeMonths:
        return '3 Months';
      case MembershipPlan.sixMonths:
        return '6 Months';
      case MembershipPlan.yearly:
        return 'Yearly Elite';
    }
  }

  String get initials {
    final parts = name.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
    }
    return name.substring(0, 2).toUpperCase();
  }

  bool get isActive => status == MemberStatus.active;
  bool get isExpired => status == MemberStatus.expired;
  int get membershipDays {
    switch (plan) {
      case MembershipPlan.monthly:
        return 30;
      case MembershipPlan.threeMonths:
        return 90;
      case MembershipPlan.sixMonths:
        return 180;
      case MembershipPlan.yearly:
        return 365;
    }
  }

  factory MemberModel.fromMap(Map<String, dynamic> map, String id) {
    return MemberModel(
      id: id,
      gymId: map['gymId'] ?? '',
      name: map['name'] ?? '',
      phone: map['phone'] ?? '',
      email: map['email'] ?? '',
      plan: MembershipPlan.values.firstWhere(
        (p) => p.name == map['plan'],
        orElse: () => MembershipPlan.monthly,
      ),
      planPrice: (map['planPrice'] as num?)?.toDouble() ?? 0.0,
      status: MemberStatus.values.firstWhere(
        (s) => s.name == map['status'],
        orElse: () => MemberStatus.pending,
      ),
      startDate: (map['startDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      expiryDate: (map['expiryDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      feesPaid: map['feesPaid'] ?? false,
      photoUrl: map['photoUrl'],
      userId: map['userId'],
      normalizedPhone: map['normalizedPhone'] ?? '',
      whatsappOptIn: map['whatsappOptIn'] ?? true,
      preferredChannel: map['preferredChannel'] ?? 'whatsapp',
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'gymId': gymId,
      'name': name,
      'phone': phone,
      'email': email,
      'plan': plan.name,
      'planPrice': planPrice,
      'status': status.name,
      'startDate': Timestamp.fromDate(startDate),
      'expiryDate': Timestamp.fromDate(expiryDate),
      'feesPaid': feesPaid,
      'photoUrl': photoUrl,
      'userId': userId,
      'normalizedPhone': normalizedPhone,
      'whatsappOptIn': whatsappOptIn,
      'preferredChannel': preferredChannel,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  MemberModel copyWith({
    String? name,
    String? phone,
    String? email,
    MembershipPlan? plan,
    double? planPrice,
    MemberStatus? status,
    DateTime? startDate,
    DateTime? expiryDate,
    bool? feesPaid,
    String? photoUrl,
    String? normalizedPhone,
    bool? whatsappOptIn,
    String? preferredChannel,
  }) {
    return MemberModel(
      id: id,
      gymId: gymId,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      plan: plan ?? this.plan,
      planPrice: planPrice ?? this.planPrice,
      status: status ?? this.status,
      startDate: startDate ?? this.startDate,
      expiryDate: expiryDate ?? this.expiryDate,
      feesPaid: feesPaid ?? this.feesPaid,
      photoUrl: photoUrl ?? this.photoUrl,
      userId: userId,
      normalizedPhone: normalizedPhone ?? this.normalizedPhone,
      whatsappOptIn: whatsappOptIn ?? this.whatsappOptIn,
      preferredChannel: preferredChannel ?? this.preferredChannel,
      createdAt: createdAt,
    );
  }
}
