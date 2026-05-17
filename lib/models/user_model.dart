import 'package:cloud_firestore/cloud_firestore.dart';

enum UserRole { owner, member }

class GymFlowUser {
  final String uid;
  final String email;
  final String name;
  final UserRole role;
  final String? photoUrl;
  final String? gymId; // for owners: their gym id; for members: the gym they belong to
  final String? phone;
  final String? fcmToken;
  final DateTime createdAt;

  GymFlowUser({
    required this.uid,
    required this.email,
    required this.name,
    required this.role,
    this.photoUrl,
    this.gymId,
    this.phone,
    this.fcmToken,
    required this.createdAt,
  });

  bool get isOwner => role == UserRole.owner;
  bool get isMember => role == UserRole.member;

  factory GymFlowUser.fromMap(Map<String, dynamic> map, String uid) {
    return GymFlowUser(
      uid: uid,
      email: map['email'] ?? '',
      name: map['name'] ?? '',
      role: map['role'] == 'owner' ? UserRole.owner : UserRole.member,
      photoUrl: map['photoUrl'],
      gymId: map['gymId'],
      phone: map['phone'],
      fcmToken: map['fcmToken'],
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'email': email,
      'name': name,
      'role': role == UserRole.owner ? 'owner' : 'member',
      'photoUrl': photoUrl,
      'gymId': gymId,
      'phone': phone,
      'fcmToken': fcmToken,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  GymFlowUser copyWith({
    String? name,
    String? photoUrl,
    String? gymId,
    String? phone,
    String? fcmToken,
  }) {
    return GymFlowUser(
      uid: uid,
      email: email,
      name: name ?? this.name,
      role: role,
      photoUrl: photoUrl ?? this.photoUrl,
      gymId: gymId ?? this.gymId,
      phone: phone ?? this.phone,
      fcmToken: fcmToken ?? this.fcmToken,
      createdAt: createdAt,
    );
  }
}
