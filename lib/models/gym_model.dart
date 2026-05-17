import 'package:cloud_firestore/cloud_firestore.dart';

class CommunicationSettings {
  final bool automatedWhatsappRemindersEnabled;
  final String supportContactNumber;
  final String renewalInstructions;
  final String timezone;

  const CommunicationSettings({
    required this.automatedWhatsappRemindersEnabled,
    required this.supportContactNumber,
    required this.renewalInstructions,
    required this.timezone,
  });

  factory CommunicationSettings.fromMap(Map<String, dynamic>? map) {
    final data = map ?? const <String, dynamic>{};
    return CommunicationSettings(
      automatedWhatsappRemindersEnabled:
          data['automatedWhatsappRemindersEnabled'] as bool? ?? false,
      supportContactNumber: data['supportContactNumber'] as String? ?? '',
      renewalInstructions:
          data['renewalInstructions'] as String? ??
          'Renew your membership at the front desk.',
      timezone: data['timezone'] as String? ?? 'Asia/Kolkata',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'automatedWhatsappRemindersEnabled': automatedWhatsappRemindersEnabled,
      'supportContactNumber': supportContactNumber,
      'renewalInstructions': renewalInstructions,
      'timezone': timezone,
    };
  }

  CommunicationSettings copyWith({
    bool? automatedWhatsappRemindersEnabled,
    String? supportContactNumber,
    String? renewalInstructions,
    String? timezone,
  }) {
    return CommunicationSettings(
      automatedWhatsappRemindersEnabled:
          automatedWhatsappRemindersEnabled ??
          this.automatedWhatsappRemindersEnabled,
      supportContactNumber: supportContactNumber ?? this.supportContactNumber,
      renewalInstructions: renewalInstructions ?? this.renewalInstructions,
      timezone: timezone ?? this.timezone,
    );
  }
}

class GymModel {
  final String id;
  final String name;
  final String ownerUid;
  final String ownerName;
  final String location;
  final String? logoUrl;
  final Map<String, double> planPrices;
  final CommunicationSettings communicationSettings;
  final DateTime createdAt;

  GymModel({
    required this.id,
    required this.name,
    required this.ownerUid,
    required this.ownerName,
    required this.location,
    this.logoUrl,
    required this.planPrices,
    required this.communicationSettings,
    required this.createdAt,
  });

  factory GymModel.fromMap(Map<String, dynamic> map, String id) {
    return GymModel(
      id: id,
      name: map['name'] ?? '',
      ownerUid: map['ownerUid'] ?? '',
      ownerName: map['ownerName'] ?? '',
      location: map['location'] ?? '',
      logoUrl: map['logoUrl'],
      planPrices: map['planPrices'] != null 
          ? Map<String, double>.from((map['planPrices'] as Map).cast<String, dynamic>().map((k, v) => MapEntry(k, (v as num).toDouble())))
          : {
              'monthly': 1500.0,
              'threeMonths': 4000.0,
              'sixMonths': 7500.0,
              'yearly': 14000.0,
            },
      communicationSettings: CommunicationSettings.fromMap(
        map['communicationSettings'] as Map<String, dynamic>?,
      ),
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'ownerUid': ownerUid,
      'ownerName': ownerName,
      'location': location,
      'logoUrl': logoUrl,
      'planPrices': planPrices,
      'communicationSettings': communicationSettings.toMap(),
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}
