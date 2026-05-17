import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/challenge_model.dart';
import '../models/leaderboard_entry_model.dart';
import '../models/member_model.dart';
import '../models/payment_model.dart';
import '../models/gym_model.dart';
import '../models/reminder_log_model.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final Uuid _uuid = const Uuid();

  DateTime _startOfDay(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  String _dayKey(DateTime date) {
    final d = _startOfDay(date);
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  String monthKeyFor(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}';

  String _gymDayKey(String gymId, DateTime date) => '${gymId}_${_dayKey(date)}';

  String normalizePhone(String value) {
    final digits = value.replaceAll(RegExp(r'[^0-9+]'), '');
    if (digits.isEmpty) return '';
    if (digits.startsWith('+')) return digits;
    if (digits.length == 10) return '+91$digits';
    return '+$digits';
  }

  DocumentReference<Map<String, dynamic>> _attendanceQrDoc(String gymId) {
    return _db
        .collection('gyms')
        .doc(gymId)
        .collection('meta')
        .doc('attendance_qr');
  }

  CollectionReference<Map<String, dynamic>> _challengeCollection(String gymId) {
    return _db.collection('gyms').doc(gymId).collection('challenges');
  }

  CollectionReference<Map<String, dynamic>> _leaderboardEntries(String gymId) {
    return _db.collection('gyms').doc(gymId).collection('leaderboard_entries');
  }

  CollectionReference<Map<String, dynamic>> _reminderLogs(String gymId) {
    return _db.collection('gyms').doc(gymId).collection('reminder_logs');
  }

  // ── GYM ──────────────────────────────────────────────────────────────────
  Future<GymModel?> getGym(String gymId) async {
    final doc = await _db.collection('gyms').doc(gymId).get();
    if (!doc.exists) return null;
    return GymModel.fromMap(doc.data()!, doc.id);
  }

  Stream<GymModel?> gymStream(String gymId) {
    return _db.collection('gyms').doc(gymId).snapshots().map((doc) {
      if (!doc.exists) return null;
      return GymModel.fromMap(doc.data()!, doc.id);
    });
  }

  Future<void> updateGym(String gymId, Map<String, dynamic> data) {
    return _db.collection('gyms').doc(gymId).update(data);
  }

  Future<void> updateCommunicationSettings(
    String gymId,
    CommunicationSettings settings,
  ) {
    return updateGym(gymId, {'communicationSettings': settings.toMap()});
  }

  Future<List<GymModel>> getAllGyms() async {
    final snap = await _db.collection('gyms').get();
    return snap.docs
        .map((doc) => GymModel.fromMap(doc.data(), doc.id))
        .toList();
  }

  // ── MEMBERS ───────────────────────────────────────────────────────────────
  Stream<List<MemberModel>> membersStream(String gymId) {
    return _db
        .collection('members')
        .where('gymId', isEqualTo: gymId)
        .snapshots()
        .map((snap) {
          final list = snap.docs
              .map((d) => MemberModel.fromMap(d.data(), d.id))
              .toList();
          list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          return list;
        });
  }

  Future<MemberModel?> getMember(String memberId) async {
    final doc = await _db.collection('members').doc(memberId).get();
    if (!doc.exists) return null;
    return MemberModel.fromMap(doc.data()!, doc.id);
  }

  Future<MemberModel?> getMemberByUserId(String userId) async {
    final snap = await _db
        .collection('members')
        .where('userId', isEqualTo: userId)
        .limit(1)
        .get();
    if (snap.docs.isEmpty) return null;
    return MemberModel.fromMap(snap.docs.first.data(), snap.docs.first.id);
  }

  Future<String> addMember(
    MemberModel member, {
    String paymentMethod = 'CASH',
  }) async {
    final ref = await _db.collection('members').add(member.toMap());
    // Record initial payment
    if (member.feesPaid) {
      await recordPayment(
        PaymentModel(
          id: '',
          gymId: member.gymId,
          memberId: ref.id,
          memberName: member.name,
          planLabel: member.planLabel,
          amount: member.planPrice,
          status: PaymentStatus.settled,
          date: DateTime.now(),
          method: paymentMethod,
        ),
      );
    }
    return ref.id;
  }

  Future<void> updateMember(String memberId, Map<String, dynamic> data) {
    if (data.containsKey('phone') && !data.containsKey('normalizedPhone')) {
      data['normalizedPhone'] = normalizePhone(
        (data['phone'] as String?) ?? '',
      );
    }
    return _db.collection('members').doc(memberId).update(data);
  }

  Future<void> deleteMember(String memberId) {
    return _db.collection('members').doc(memberId).delete();
  }

  // ── ATTENDANCE ────────────────────────────────────────────────────────────
  Future<void> logAttendance(String gymId, String memberId) async {
    await logAttendanceForDate(
      gymId: gymId,
      memberId: memberId,
      date: DateTime.now(),
    );
  }

  Future<void> logAttendanceForDate({
    required String gymId,
    required String memberId,
    required DateTime date,
    String source = 'owner_manual',
  }) async {
    final dayStr = _dayKey(date);
    final normalizedDate = _startOfDay(date);
    final now = DateTime.now();
    final docRef = _db.collection('attendance').doc('${memberId}_$dayStr');

    await _db.runTransaction((tx) async {
      final snap = await tx.get(docRef);
      Timestamp? checkInAt;
      var effectiveSource = source;

      if (snap.exists) {
        final existing = snap.data() as Map<String, dynamic>;
        checkInAt =
            (existing['checkInAt'] as Timestamp?) ??
            (existing['markedAt'] as Timestamp?);
        final existingSource = existing['source'] as String?;
        if (existingSource == 'member_qr') {
          // Preserve stronger provenance when the first check-in came via QR.
          effectiveSource = 'member_qr';
        }
      }

      final stableCheckIn = checkInAt ?? Timestamp.fromDate(now);
      tx.set(docRef, {
        'gymId': gymId,
        'memberId': memberId,
        'date': Timestamp.fromDate(normalizedDate),
        'dayKey': dayStr,
        'monthKey': monthKeyFor(date),
        'gymDayKey': _gymDayKey(gymId, date),
        'source': effectiveSource,
        'present': true,
        'checkInAt': stableCheckIn,
        // Backward-compatible field used by older UI blocks.
        'markedAt': stableCheckIn,
        'updatedAt': Timestamp.fromDate(now),
        'uncheckedAt': FieldValue.delete(),
      }, SetOptions(merge: true));
    });
  }

  Future<void> unmarkAttendance(String memberId, {DateTime? day}) async {
    final dateStr = _dayKey(day ?? DateTime.now());
    final docRef = _db.collection('attendance').doc('${memberId}_$dateStr');
    final existing = await docRef.get();
    if (!existing.exists) return;

    await docRef.set({
      'present': false,
      'monthKey': monthKeyFor(day ?? DateTime.now()),
      'updatedAt': Timestamp.fromDate(DateTime.now()),
      'uncheckedAt': Timestamp.fromDate(DateTime.now()),
      'source': 'owner_manual',
    }, SetOptions(merge: true));
  }

  Future<bool> isAttendanceMarkedToday(String memberId) async {
    final dateStr = _dayKey(DateTime.now());
    final doc = await _db
        .collection('attendance')
        .doc('${memberId}_$dateStr')
        .get();
    if (!doc.exists) return false;
    return (doc.data()?['present'] as bool?) ?? true;
  }

  Stream<Set<String>> todayAttendanceMemberIdsStream(String gymId) {
    final todayGymKey = _gymDayKey(gymId, DateTime.now());
    return _db
        .collection('attendance')
        .where('gymDayKey', isEqualTo: todayGymKey)
        .snapshots()
        .map((snap) {
          final ids = <String>{};
          for (final d in snap.docs) {
            final data = d.data();
            final present = (data['present'] as bool?) ?? true;
            if (!present) continue;
            final memberId = data['memberId'] as String?;
            if (memberId != null && memberId.isNotEmpty) {
              ids.add(memberId);
            }
          }
          return ids;
        });
  }

  Stream<Set<String>> attendanceMemberIdsForDateStream(
    String gymId,
    DateTime date,
  ) {
    final key = _gymDayKey(gymId, date);
    return _db
        .collection('attendance')
        .where('gymDayKey', isEqualTo: key)
        .snapshots()
        .map((snap) {
          final ids = <String>{};
          for (final d in snap.docs) {
            final data = d.data();
            final present = (data['present'] as bool?) ?? true;
            if (!present) continue;
            final memberId = data['memberId'] as String?;
            if (memberId != null && memberId.isNotEmpty) {
              ids.add(memberId);
            }
          }
          return ids;
        });
  }

  Stream<List<Map<String, dynamic>>> attendanceDetailsForDateStream(
    String gymId,
    DateTime date,
  ) {
    final key = _gymDayKey(gymId, date);
    return _db
        .collection('attendance')
        .where('gymDayKey', isEqualTo: key)
        .snapshots()
        .map((snap) {
          final rows = snap.docs
              .map((d) => d.data())
              .where((row) => ((row['present'] as bool?) ?? true))
              .toList();
          rows.sort((a, b) {
            final aMarked =
                (a['checkInAt'] as Timestamp?)?.toDate() ??
                (a['markedAt'] as Timestamp?)?.toDate() ??
                DateTime.fromMillisecondsSinceEpoch(0);
            final bMarked =
                (b['checkInAt'] as Timestamp?)?.toDate() ??
                (b['markedAt'] as Timestamp?)?.toDate() ??
                DateTime.fromMillisecondsSinceEpoch(0);
            return bMarked.compareTo(aMarked);
          });
          return rows;
        });
  }

  Future<String> createOrRefreshDailyAttendanceQr(
    String gymId, {
    bool forceRefresh = false,
  }) async {
    final now = DateTime.now();
    final todayKey = _dayKey(now);
    final validUntil = DateTime(now.year, now.month, now.day, 23, 59, 59, 999);
    final docRef = _attendanceQrDoc(gymId);
    final existing = await docRef.get();
    final existingData = existing.data();

    final hasValidExisting =
        existingData != null &&
        existingData['dayKey'] == todayKey &&
        (existingData['validUntil'] as Timestamp?)?.toDate().isAfter(now) ==
            true;

    final token = (!forceRefresh && hasValidExisting)
        ? (existingData['token'] as String? ?? _uuid.v4())
        : _uuid.v4();

    await docRef.set({
      'gymId': gymId,
      'dayKey': todayKey,
      'token': token,
      'validUntil': Timestamp.fromDate(validUntil),
      'updatedAt': Timestamp.fromDate(now),
    }, SetOptions(merge: true));

    return jsonEncode({
      'type': 'gymflow_attendance',
      'gymId': gymId,
      'dayKey': todayKey,
      'token': token,
    });
  }

  Stream<Map<String, dynamic>?> dailyAttendanceQrStream(String gymId) {
    return _attendanceQrDoc(gymId).snapshots().map((doc) => doc.data());
  }

  Future<void> checkInWithQr({
    required String memberId,
    required String memberGymId,
    required String rawQr,
  }) async {
    Map<String, dynamic> payload;
    try {
      payload = jsonDecode(rawQr) as Map<String, dynamic>;
    } catch (_) {
      throw Exception(
        'Invalid QR format. Please scan a GymFlow attendance QR.',
      );
    }

    if (payload['type'] != 'gymflow_attendance') {
      throw Exception('Unsupported QR type.');
    }

    final gymId = payload['gymId'] as String?;
    final dayKey = payload['dayKey'] as String?;
    final token = payload['token'] as String?;

    if (gymId == null || dayKey == null || token == null) {
      throw Exception('Invalid attendance QR payload.');
    }

    if (gymId != memberGymId) {
      throw Exception('This QR belongs to another gym.');
    }

    final todayKey = _dayKey(DateTime.now());
    if (dayKey != todayKey) {
      throw Exception('This QR is not valid for today.');
    }

    final qrDoc = await _attendanceQrDoc(gymId).get();
    final qrData = qrDoc.data();
    if (qrData == null) {
      throw Exception('Attendance QR is not active.');
    }

    final storedToken = qrData['token'] as String?;
    final storedDayKey = qrData['dayKey'] as String?;
    final validUntil = (qrData['validUntil'] as Timestamp?)?.toDate();
    final now = DateTime.now();

    if (storedToken != token || storedDayKey != dayKey) {
      throw Exception('QR does not match active daily attendance.');
    }
    if (validUntil == null || validUntil.isBefore(now)) {
      throw Exception('This QR has expired.');
    }

    await logAttendanceForDate(
      gymId: gymId,
      memberId: memberId,
      date: now,
      source: 'member_qr',
    );
  }

  Future<void> setManualAttendance({
    required String gymId,
    required String memberId,
    required DateTime date,
    required bool present,
  }) async {
    if (present) {
      await logAttendanceForDate(
        gymId: gymId,
        memberId: memberId,
        date: date,
        source: 'owner_manual',
      );
      return;
    }
    await unmarkAttendance(memberId, day: date);
  }

  Stream<List<DateTime>> attendanceStream(String memberId) {
    final yearAgo = DateTime.now().subtract(const Duration(days: 365));
    return _db
        .collection('attendance')
        .where('memberId', isEqualTo: memberId)
        .snapshots()
        .map((snap) {
          final dates = snap.docs
              .where((d) => ((d.data()['present'] as bool?) ?? true))
              .map((d) => (d.data()['date'] as Timestamp).toDate())
              .where((d) => d.isAfter(yearAgo))
              .toList();
          dates.sort((a, b) => b.compareTo(a));
          return dates;
        });
  }

  // ── PAYMENTS ──────────────────────────────────────────────────────────────
  Stream<List<PaymentModel>> paymentsStream(String gymId) {
    return _db
        .collection('payments')
        .where('gymId', isEqualTo: gymId)
        .snapshots()
        .map((snap) {
          final list = snap.docs
              .map((d) => PaymentModel.fromMap(d.data(), d.id))
              .toList();
          list.sort((a, b) => b.date.compareTo(a.date));
          return list;
        });
  }

  Future<void> recordPayment(PaymentModel payment) {
    return _db.collection('payments').add(payment.toMap());
  }

  // ── STATS ─────────────────────────────────────────────────────────────────
  Future<Map<String, int>> getMemberStats(String gymId) async {
    final snap = await _db
        .collection('members')
        .where('gymId', isEqualTo: gymId)
        .get();
    final total = snap.docs.length;
    final active = snap.docs
        .where((d) => d.data()['status'] == 'active')
        .length;
    final expired = snap.docs
        .where((d) => d.data()['status'] == 'expired')
        .length;
    final pending = snap.docs
        .where((d) => d.data()['status'] == 'pending')
        .length;
    return {
      'total': total,
      'active': active,
      'expired': expired,
      'pending': pending,
    };
  }

  Future<Map<String, int>> getDuesSnapshot(
    String gymId, {
    int dueSoonWindowDays = 3,
  }) async {
    final now = _startOfDay(DateTime.now());
    final dueSoonCutoff = now.add(Duration(days: dueSoonWindowDays));
    final snap = await _db
        .collection('members')
        .where('gymId', isEqualTo: gymId)
        .get();

    int dueToday = 0;
    int dueSoon = 0;
    int overdue = 0;

    for (final doc in snap.docs) {
      final data = doc.data();
      final status = data['status'] as String? ?? 'pending';
      if (status == 'pending') continue;
      final expiry = (data['expiryDate'] as Timestamp?)?.toDate();
      if (expiry == null) continue;
      final expiryDay = _startOfDay(expiry);

      if (expiryDay.isBefore(now)) {
        overdue++;
      } else if (expiryDay == now) {
        dueToday++;
      } else if (expiryDay.isBefore(dueSoonCutoff) ||
          expiryDay == dueSoonCutoff) {
        dueSoon++;
      }
    }

    return {'dueToday': dueToday, 'dueSoon': dueSoon, 'overdue': overdue};
  }

  Future<void> sendPaymentReminder(
    String memberId, {
    String? customMessage,
  }) async {
    final member = await getMember(memberId);
    if (member == null) return;
    final recipientUid = await _resolveMemberRecipientUid(member);
    if (recipientUid == null) return;

    final dueIn = member.expiryDate.difference(DateTime.now()).inDays;
    final body =
        customMessage ??
        (dueIn < 0
            ? 'Your membership is overdue. Please renew at your gym front desk.'
            : 'Your membership expires in $dueIn day(s). Please renew to keep your streak active.');

    await createNotification(
      recipientUid: recipientUid,
      title: dueIn < 0 ? 'Membership Overdue' : 'Renewal Reminder',
      body: body,
      sendPush: true,
      data: {'memberId': member.id, 'gymId': member.gymId},
    );
  }

  Future<void> sendOwnerSelectedReminder({
    required String memberId,
    required String title,
    required String body,
  }) async {
    final member = await getMember(memberId);
    if (member == null) {
      throw Exception('Member not found.');
    }

    final recipientUid = await _resolveMemberRecipientUid(member);
    if (recipientUid == null || recipientUid.isEmpty) {
      throw Exception('Member app account is not linked yet.');
    }

    await createNotification(
      recipientUid: recipientUid,
      title: title,
      body: body,
      data: {'memberId': member.id, 'gymId': member.gymId},
    );
  }

  Future<String?> _resolveMemberRecipientUid(MemberModel member) async {
    final existingUid = member.userId;
    if (existingUid != null && existingUid.isNotEmpty) {
      return existingUid;
    }

    if (member.email.isEmpty) return null;

    final userSnap = await _db
        .collection('users')
        .where('email', isEqualTo: member.email)
        .limit(1)
        .get();

    if (userSnap.docs.isEmpty) return null;

    final resolvedUid = userSnap.docs.first.id;
    await _db.collection('members').doc(member.id).update({
      'userId': resolvedUid,
    });
    return resolvedUid;
  }

  Future<void> createNotification({
    required String recipientUid,
    required String title,
    required String body,
    String type = 'general',
    Map<String, dynamic>? data,
    bool sendPush = false,
  }) async {
    await _db.collection('notifications').add({
      'recipientUid': recipientUid,
      'title': title,
      'body': body,
      'type': type,
      'data': data,
      'isRead': false,
      'createdAt': Timestamp.fromDate(DateTime.now()),
    });

    if (sendPush) {
      await _triggerPushNotification(
        recipientUid: recipientUid,
        title: title,
        body: body,
        data: data,
      );
    }
  }

  Map<String, String> _stringifyData(Map<String, dynamic>? data) {
    if (data == null) return {};
    final payload = <String, String>{};
    data.forEach((key, value) {
      if (value == null) return;
      payload[key] = value.toString();
    });
    return payload;
  }

  Future<void> _triggerPushNotification({
    required String recipientUid,
    required String title,
    required String body,
    Map<String, dynamic>? data,
  }) async {
    try {
      final response = await Supabase.instance.client.functions.invoke(
        'send_push',
        body: {
          'recipientUid': recipientUid,
          'title': title,
          'body': body,
          'data': _stringifyData(data),
        },
      );

      if (response.status != 200) {
        debugPrint('Push invoke failed: ${response.status} ${response.data}');
      }
    } catch (e) {
      debugPrint('Push invoke error: $e');
    }
  }

  Future<void> notifyMembershipDecision({
    required MemberModel member,
    required bool approved,
    required bool isJoinRequest,
  }) async {
    final uid = await _resolveMemberRecipientUid(member);
    if (uid == null || uid.isEmpty) return;

    final title = approved
        ? (isJoinRequest ? 'Join Request Approved' : 'Renewal Approved')
        : (isJoinRequest ? 'Join Request Declined' : 'Renewal Declined');

    final body = approved
        ? (isJoinRequest
              ? 'Your join request has been accepted. Your membership is now active.'
              : 'Your renewal request has been accepted. Your membership is now active.')
        : (isJoinRequest
              ? 'Your join request was declined. Please contact your gym owner for details.'
              : 'Your renewal request was declined. Please contact your gym owner for details.');

    await createNotification(
      recipientUid: uid,
      title: title,
      body: body,
      sendPush: true,
      data: {'memberId': member.id, 'gymId': member.gymId},
    );
  }

  Future<double> _resolvePlanPrice(
    MemberModel member, {
    double? requestedAmount,
  }) async {
    if (requestedAmount != null && requestedAmount > 0) return requestedAmount;
    if (member.planPrice > 0) return member.planPrice;
    final gym = await getGym(member.gymId);
    return gym?.planPrices[member.plan.name] ?? 0.0;
  }

  Future<double> getMonthlyRevenue(String gymId) async {
    final now = DateTime.now();
    final startOfMonth = DateTime(now.year, now.month, 1);
    final snap = await _db
        .collection('payments')
        .where('gymId', isEqualTo: gymId)
        .get();

    final settledThisMonth = snap.docs.where((d) {
      final docData = d.data();
      if (docData['status'] != 'settled') return false;
      final date = (docData['date'] as Timestamp).toDate();
      return date.isAfter(startOfMonth) || date.isAtSameMomentAs(startOfMonth);
    });

    return settledThisMonth.fold<double>(
      0.0,
      (acc, d) => acc + ((d.data()['amount'] ?? 0.0) as num).toDouble(),
    );
  }

  Future<void> approveMember(
    String memberId, {
    required String paymentMethod,
    required double amount,
  }) async {
    final member = await getMember(memberId);
    if (member == null) return;
    final paidAmount = await _resolvePlanPrice(member, requestedAmount: amount);

    final now = DateTime.now();
    final expiry = now.add(Duration(days: member.membershipDays));

    await _db.collection('members').doc(memberId).update({
      'status': 'active',
      'feesPaid': true,
      'planPrice': paidAmount,
      'normalizedPhone': normalizePhone(member.phone),
      'whatsappOptIn': member.whatsappOptIn,
      'preferredChannel': member.preferredChannel,
      'startDate': Timestamp.fromDate(now),
      'expiryDate': Timestamp.fromDate(expiry),
    });

    // Record the payment
    await recordPayment(
      PaymentModel(
        id: '',
        gymId: member.gymId,
        memberId: member.id,
        memberName: member.name,
        planLabel: member.planLabel,
        amount: paidAmount,
        status: PaymentStatus.settled,
        date: now,
        method: paymentMethod,
      ),
    );
  }

  Future<void> renewMember({
    required String memberId,
    required String paymentMethod,
    double? amount,
  }) async {
    final member = await getMember(memberId);
    if (member == null) return;

    final now = DateTime.now();
    final startAt = member.expiryDate.isAfter(now) ? member.expiryDate : now;
    final expiry = startAt.add(Duration(days: member.membershipDays));
    final paidAmount = await _resolvePlanPrice(member, requestedAmount: amount);

    await _db.collection('members').doc(memberId).update({
      'status': MemberStatus.active.name,
      'feesPaid': true,
      'planPrice': paidAmount,
      'normalizedPhone': normalizePhone(member.phone),
      'whatsappOptIn': member.whatsappOptIn,
      'preferredChannel': member.preferredChannel,
      'startDate': Timestamp.fromDate(startAt),
      'expiryDate': Timestamp.fromDate(expiry),
    });

    await recordPayment(
      PaymentModel(
        id: '',
        gymId: member.gymId,
        memberId: member.id,
        memberName: member.name,
        planLabel: member.planLabel,
        amount: paidAmount,
        status: PaymentStatus.settled,
        date: now,
        method: paymentMethod,
      ),
    );

    await sendPaymentReminder(
      memberId,
      customMessage:
          'Renewal successful. Your membership is now valid until ${expiry.day}/${expiry.month}/${expiry.year}.',
    );
  }

  Future<void> requestRenewalOrPlanChange({
    required String memberId,
    required String newPlanKey,
  }) async {
    final member = await getMember(memberId);
    if (member == null) return;
    final gym = await getGym(member.gymId);
    final planPrice = gym?.planPrices[newPlanKey] ?? member.planPrice;

    await _db.collection('members').doc(memberId).update({
      'plan': newPlanKey,
      'planPrice': planPrice,
      'status': MemberStatus.pending.name,
      'feesPaid': false,
      'renewalRequestedAt': Timestamp.fromDate(DateTime.now()),
    });

    final ownerUid = gym?.ownerUid;
    if (ownerUid != null && ownerUid.isNotEmpty) {
      await createNotification(
        recipientUid: ownerUid,
        title: 'Renewal Request',
        body:
            '${member.name} requested ${newPlanKey.toUpperCase()} plan renewal.',
        data: {'memberId': member.id, 'gymId': member.gymId},
      );
    }
  }

  int challengeMetricValue(
    LeaderboardEntryModel entry,
    ChallengeTemplateType type,
  ) {
    switch (type) {
      case ChallengeTemplateType.longestStreak:
        return entry.bestStreakWithinMonth;
      case ChallengeTemplateType.mostCheckIns:
      case ChallengeTemplateType.hitTargetCheckIns:
        return entry.checkInCount;
    }
  }

  String challengeProgressLabel(
    ChallengeModel challenge,
    LeaderboardEntryModel? entry,
  ) {
    final current = entry == null
        ? 0
        : challengeMetricValue(entry, challenge.type);
    if (challenge.type == ChallengeTemplateType.mostCheckIns) {
      return current == 0
          ? 'Start checking in to join the board.'
          : '$current visits logged';
    }
    if (current >= challenge.targetValue) {
      return 'Challenge completed';
    }
    return '${challenge.targetValue - current} away';
  }

  Stream<List<ChallengeModel>> challengesStream(String gymId) {
    return _challengeCollection(gymId).snapshots().map((snap) {
      final list = snap.docs
          .map((doc) => ChallengeModel.fromMap(doc.data(), doc.id))
          .toList();
      list.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      return list;
    });
  }

  Stream<ChallengeModel?> activeChallengeStream(
    String gymId, {
    String? monthKey,
  }) {
    final key = monthKey ?? monthKeyFor(DateTime.now());
    return _challengeCollection(gymId)
        .where('monthKey', isEqualTo: key)
        .where('status', isEqualTo: ChallengeStatus.active.name)
        .limit(1)
        .snapshots()
        .map((snap) {
          if (snap.docs.isEmpty) return null;
          return ChallengeModel.fromMap(
            snap.docs.first.data(),
            snap.docs.first.id,
          );
        });
  }

  Future<void> saveMonthlyChallenge({
    required String gymId,
    required String createdBy,
    required ChallengeTemplateType type,
    required int targetValue,
    required String title,
    required String description,
    required String rewardText,
    String? challengeId,
    String? monthKey,
  }) async {
    final now = DateTime.now();
    final activeMonth = monthKey ?? monthKeyFor(now);
    final collection = _challengeCollection(gymId);
    final ref = challengeId == null
        ? collection.doc()
        : collection.doc(challengeId);

    final existingActive = await collection
        .where('monthKey', isEqualTo: activeMonth)
        .where('status', isEqualTo: ChallengeStatus.active.name)
        .get();

    final batch = _db.batch();
    for (final doc in existingActive.docs) {
      if (doc.id == ref.id) continue;
      batch.update(doc.reference, {
        'status': ChallengeStatus.archived.name,
        'updatedAt': Timestamp.fromDate(now),
      });
    }

    batch.set(
      ref,
      ChallengeModel(
        id: ref.id,
        gymId: gymId,
        monthKey: activeMonth,
        type: type,
        title: title,
        description: description,
        targetValue: targetValue,
        status: ChallengeStatus.active,
        rewardText: rewardText,
        createdBy: createdBy,
        createdAt: now,
        updatedAt: now,
      ).toMap(),
      SetOptions(merge: true),
    );

    await batch.commit();
  }

  Stream<List<LeaderboardEntryModel>> monthlyLeaderboardStream(
    String gymId, {
    String? monthKey,
    int limit = 10,
  }) {
    final key = monthKey ?? monthKeyFor(DateTime.now());
    return _db
        .collection('attendance')
        .where('gymId', isEqualTo: gymId)
        .snapshots()
        .asyncMap(
          (snap) async => _buildMonthlyLeaderboardEntries(
            gymId: gymId,
            monthKey: key,
            attendanceDocs: snap.docs,
            limit: limit,
          ),
        );
  }

  Stream<LeaderboardEntryModel?> memberLeaderboardEntryStream(
    String gymId,
    String memberId, {
    String? monthKey,
  }) {
    final key = monthKey ?? monthKeyFor(DateTime.now());
    return _db
        .collection('attendance')
        .where('gymId', isEqualTo: gymId)
        .snapshots()
        .asyncMap((snap) async {
          final entries = await _buildMonthlyLeaderboardEntries(
            gymId: gymId,
            monthKey: key,
            attendanceDocs: snap.docs,
          );
          for (final entry in entries) {
            if (entry.memberId == memberId) return entry;
          }
          return null;
        });
  }

  Stream<List<ReminderLogModel>> reminderLogsStream(String gymId) {
    return _reminderLogs(gymId)
        .orderBy('createdAt', descending: true)
        .limit(50)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((doc) => ReminderLogModel.fromMap(doc.data(), doc.id))
              .toList(),
        );
  }

  Future<List<LeaderboardEntryModel>> _buildMonthlyLeaderboardEntries({
    required String gymId,
    required String monthKey,
    required List<QueryDocumentSnapshot<Map<String, dynamic>>> attendanceDocs,
    int? limit,
  }) async {
    final membersSnap = await _db
        .collection('members')
        .where('gymId', isEqualTo: gymId)
        .get();
    final memberById = {
      for (final doc in membersSnap.docs)
        doc.id: MemberModel.fromMap(doc.data(), doc.id),
    };

    final grouped = <String, List<DateTime>>{};

    for (final doc in attendanceDocs) {
      final data = doc.data();
      if ((data['present'] as bool?) == false) continue;
      final docMonthKey =
          data['monthKey'] as String? ??
          monthKeyFor((data['date'] as Timestamp).toDate());
      if (docMonthKey != monthKey) continue;

      final memberId = data['memberId'] as String? ?? '';
      final member = memberById[memberId];
      if (member == null || member.status == MemberStatus.pending) continue;

      grouped
          .putIfAbsent(memberId, () => <DateTime>[])
          .add((data['date'] as Timestamp).toDate());
    }

    final entries = <LeaderboardEntryModel>[];
    for (final row in grouped.entries) {
      final member = memberById[row.key];
      if (member == null) continue;
      final days =
          row.value
              .map((date) => DateTime(date.year, date.month, date.day))
              .toSet()
              .toList()
            ..sort((a, b) => a.compareTo(b));

      var bestStreak = 0;
      var currentStreak = 0;
      DateTime? previous;
      for (final day in days) {
        if (previous != null && day.difference(previous).inDays == 1) {
          currentStreak += 1;
        } else {
          currentStreak = 1;
        }
        if (currentStreak > bestStreak) bestStreak = currentStreak;
        previous = day;
      }

      entries.add(
        LeaderboardEntryModel(
          id: row.key,
          gymId: gymId,
          memberId: row.key,
          monthKey: monthKey,
          memberName: member.name,
          checkInCount: days.length,
          currentStreakWithinMonth: currentStreak,
          bestStreakWithinMonth: bestStreak,
          rank: 0,
          lastCheckInAt: days.isEmpty ? null : days.last,
          challengeProgress: const {},
          updatedAt: DateTime.now(),
        ),
      );
    }

    entries.sort((a, b) {
      if (b.checkInCount != a.checkInCount) {
        return b.checkInCount.compareTo(a.checkInCount);
      }
      if (b.bestStreakWithinMonth != a.bestStreakWithinMonth) {
        return b.bestStreakWithinMonth.compareTo(a.bestStreakWithinMonth);
      }
      final aTime =
          a.lastCheckInAt?.millisecondsSinceEpoch ??
          DateTime.now().millisecondsSinceEpoch;
      final bTime =
          b.lastCheckInAt?.millisecondsSinceEpoch ??
          DateTime.now().millisecondsSinceEpoch;
      return aTime.compareTo(bTime);
    });

    final ranked = entries
        .asMap()
        .entries
        .map(
          (entry) => LeaderboardEntryModel(
            id: entry.value.id,
            gymId: entry.value.gymId,
            memberId: entry.value.memberId,
            monthKey: entry.value.monthKey,
            memberName: entry.value.memberName,
            checkInCount: entry.value.checkInCount,
            currentStreakWithinMonth: entry.value.currentStreakWithinMonth,
            bestStreakWithinMonth: entry.value.bestStreakWithinMonth,
            rank: entry.key + 1,
            lastCheckInAt: entry.value.lastCheckInAt,
            challengeProgress: entry.value.challengeProgress,
            updatedAt: entry.value.updatedAt,
          ),
        )
        .toList();

    if (limit == null || ranked.length <= limit) return ranked;
    return ranked.take(limit).toList();
  }
}
