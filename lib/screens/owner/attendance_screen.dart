import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../core/theme/app_theme.dart';
import '../../models/member_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/firestore_service.dart';

class AttendanceScreen extends StatefulWidget {
  const AttendanceScreen({super.key});

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  final FirestoreService _service = FirestoreService();
  DateTime _selectedDate = DateTime.now();
  bool _busy = false;

  DateTime get _selectedDay =>
      DateTime(_selectedDate.year, _selectedDate.month, _selectedDate.day);

  bool get _isToday {
    final now = DateTime.now();
    return _selectedDay == DateTime(now.year, now.month, now.day);
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _refreshDailyQr(String gymId) async {
    setState(() => _busy = true);
    try {
      await _service.createOrRefreshDailyAttendanceQr(
        gymId,
        forceRefresh: true,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Daily attendance QR refreshed')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthProvider>();
    final gymId = auth.user?.gymId ?? '';

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back),
        ),
        title: Text('ATTENDANCE', style: AppTextStyles.titleMd),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: AppColors.outlineVariant),
        ),
      ),
      body: gymId.isEmpty
          ? const Center(child: Text('No gym found'))
          : SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 120),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'DATE',
                        style: AppTextStyles.labelSm.copyWith(
                          letterSpacing: 1.5,
                        ),
                      ),
                      TextButton.icon(
                        onPressed: _pickDate,
                        icon: const Icon(
                          Icons.calendar_today_outlined,
                          size: 16,
                        ),
                        label: Text(
                          DateFormat('dd MMM yyyy').format(_selectedDay),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _QrSection(
                    gymId: gymId,
                    isToday: _isToday,
                    onRefresh: _busy ? null : () => _refreshDailyQr(gymId),
                    service: _service,
                  ),
                  const SizedBox(height: 24),
                  Text('MANUAL MARKING', style: AppTextStyles.headlineMd),
                  const SizedBox(height: 8),
                  Text(
                    'Owner can mark attendance manually for selected date.',
                    style: AppTextStyles.bodyMd.copyWith(
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Check-in time is locked to first mark of the day, even if checkbox is toggled later.',
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _ManualAttendanceList(
                    gymId: gymId,
                    selectedDate: _selectedDay,
                    service: _service,
                  ),
                  const SizedBox(height: 24),
                  Text('DETAILS', style: AppTextStyles.headlineMd),
                  const SizedBox(height: 8),
                  _AttendanceDetails(
                    gymId: gymId,
                    selectedDate: _selectedDay,
                    service: _service,
                  ),
                ],
              ),
            ),
    );
  }
}

class _QrSection extends StatelessWidget {
  final String gymId;
  final bool isToday;
  final VoidCallback? onRefresh;
  final FirestoreService service;

  const _QrSection({
    required this.gymId,
    required this.isToday,
    required this.onRefresh,
    required this.service,
  });

  @override
  Widget build(BuildContext context) {
    if (!isToday) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        color: AppColors.surfaceContainerLow,
        child: Text(
          'QR is only available for today. Select today to generate and display check-in QR.',
          style: AppTextStyles.bodyMd,
        ),
      );
    }

    return StreamBuilder<Map<String, dynamic>?>(
      stream: service.dailyAttendanceQrStream(gymId),
      builder: (context, snapshot) {
        final data = snapshot.data;
        final dayKey = data?['dayKey'] as String?;
        final token = data?['token'] as String?;
        final validUntilTs = data?['validUntil'] as dynamic;

        final now = DateTime.now();
        final currentDayKey =
            '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
        final hasValidQr =
            token != null &&
            dayKey == currentDayKey &&
            validUntilTs != null &&
            validUntilTs.toDate().isAfter(now);

        final qrPayload = hasValidQr
            ? jsonEncode({
                'type': 'gymflow_attendance',
                'gymId': gymId,
                'dayKey': dayKey,
                'token': token,
              })
            : null;

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.outlineVariant),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('TODAY QR CHECK-IN', style: AppTextStyles.titleMd),
                  OutlinedButton.icon(
                    onPressed: onRefresh,
                    icon: const Icon(Icons.refresh, size: 16),
                    label: const Text('REFRESH'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (qrPayload == null)
                FutureBuilder<String>(
                  future: service.createOrRefreshDailyAttendanceQr(gymId),
                  builder: (context, initialQr) {
                    if (!initialQr.hasData) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 24),
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }
                    return Center(
                      child: QrImageView(
                        data: initialQr.data!,
                        size: 220,
                        backgroundColor: Colors.white,
                      ),
                    );
                  },
                )
              else
                Center(
                  child: QrImageView(
                    data: qrPayload,
                    size: 220,
                    backgroundColor: Colors.white,
                  ),
                ),
              const SizedBox(height: 10),
              Text(
                'Members scan this QR while entering gym. Valid only for today.',
                style: AppTextStyles.bodyMd.copyWith(
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ManualAttendanceList extends StatelessWidget {
  final String gymId;
  final DateTime selectedDate;
  final FirestoreService service;

  const _ManualAttendanceList({
    required this.gymId,
    required this.selectedDate,
    required this.service,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<MemberModel>>(
      stream: service.membersStream(gymId),
      builder: (context, membersSnapshot) {
        final members = membersSnapshot.data ?? const <MemberModel>[];
        if (members.isEmpty) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Text('No members to mark yet.'),
          );
        }

        return StreamBuilder<Set<String>>(
          stream: service.attendanceMemberIdsForDateStream(gymId, selectedDate),
          builder: (context, attendanceSnapshot) {
            final presentIds = attendanceSnapshot.data ?? <String>{};
            return Container(
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.outlineVariant),
              ),
              child: Column(
                children: members.map((member) {
                  final present = presentIds.contains(member.id);
                  return CheckboxListTile(
                    dense: true,
                    value: present,
                    onChanged: member.status == MemberStatus.pending
                        ? null
                        : (v) async {
                            await service.setManualAttendance(
                              gymId: gymId,
                              memberId: member.id,
                              date: selectedDate,
                              present: v ?? false,
                            );
                          },
                    title: Text(member.name, style: AppTextStyles.labelMd),
                    subtitle: Text(member.planLabel),
                    controlAffinity: ListTileControlAffinity.leading,
                  );
                }).toList(),
              ),
            );
          },
        );
      },
    );
  }
}

class _AttendanceDetails extends StatelessWidget {
  final String gymId;
  final DateTime selectedDate;
  final FirestoreService service;

  const _AttendanceDetails({
    required this.gymId,
    required this.selectedDate,
    required this.service,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<MemberModel>>(
      stream: service.membersStream(gymId),
      builder: (context, membersSnapshot) {
        final members = membersSnapshot.data ?? const <MemberModel>[];
        final byId = <String, MemberModel>{for (final m in members) m.id: m};

        return StreamBuilder<List<Map<String, dynamic>>>(
          stream: service.attendanceDetailsForDateStream(gymId, selectedDate),
          builder: (context, detailsSnapshot) {
            final rows = detailsSnapshot.data ?? const <Map<String, dynamic>>[];
            if (rows.isEmpty) {
              return Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                color: AppColors.surfaceContainerLow,
                child: const Text('No attendance records for selected day.'),
              );
            }

            return Container(
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.outlineVariant),
              ),
              child: Column(
                children: rows.map((row) {
                  final memberId = row['memberId'] as String? ?? '';
                  final source = row['source'] as String? ?? 'owner_manual';
                  final checkInTs = row['checkInAt'] as dynamic;
                  final markedAtTs = row['markedAt'] as dynamic;
                  final effectiveTs = checkInTs ?? markedAtTs;
                  final checkInAt = effectiveTs == null
                      ? null
                      : effectiveTs.toDate() as DateTime;
                  final memberName = byId[memberId]?.name ?? memberId;

                  return ListTile(
                    dense: true,
                    leading: Icon(
                      source == 'member_qr'
                          ? Icons.qr_code_scanner
                          : Icons.edit_note,
                      size: 18,
                    ),
                    title: Text(memberName, style: AppTextStyles.labelMd),
                    subtitle: Text(
                      '${source == 'member_qr' ? 'QR Check-in' : 'Manual'} • ${checkInAt != null ? DateFormat('hh:mm a').format(checkInAt) : '--'}',
                    ),
                  );
                }).toList(),
              ),
            );
          },
        );
      },
    );
  }
}
