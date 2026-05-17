import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../../services/firestore_service.dart';
import '../../models/member_model.dart';
import '../../models/gym_model.dart';
import '../owner/notifications_screen.dart';

class MemberHomeScreen extends StatelessWidget {
  const MemberHomeScreen({super.key});

  String _planLabelFromKey(String key) {
    switch (key) {
      case 'monthly':
        return 'MONTHLY';
      case 'threeMonths':
        return '3 MONTHS';
      case 'sixMonths':
        return '6 MONTHS';
      case 'yearly':
        return 'YEARLY';
      default:
        return key.toUpperCase();
    }
  }

  Future<void> _requestPlanChange(
    BuildContext context,
    FirestoreService service,
    MemberModel member,
  ) async {
    final gym = await service.getGym(member.gymId);
    if (!context.mounted) return;
    if (gym == null || gym.planPrices.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to load gym plans right now.')),
      );
      return;
    }

    String selectedPlan = member.plan.name;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setState) => AlertDialog(
            shape: const RoundedRectangleBorder(),
            title: Text('REQUEST RENEWAL', style: AppTextStyles.titleMd),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Select your next plan',
                  style: AppTextStyles.bodyMd.copyWith(
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: selectedPlan,
                    isExpanded: true,
                    items: gym.planPrices.keys.map((key) {
                      final price = gym.planPrices[key] ?? 0.0;
                      return DropdownMenuItem<String>(
                        value: key,
                        child: Text(
                          '${_planLabelFromKey(key)} - ₹${price.toStringAsFixed(0)}',
                        ),
                      );
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => selectedPlan = val);
                    },
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: const Text('CANCEL'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.of(ctx).pop(true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  shape: const RoundedRectangleBorder(),
                ),
                child: const Text('SEND REQUEST'),
              ),
            ],
          ),
        );
      },
    );

    if (confirmed != true) return;

    await service.requestRenewalOrPlanChange(
      memberId: member.id,
      newPlanKey: selectedPlan,
    );

    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Renewal request sent to gym owner.')),
    );
  }

  int _currentStreak(List<DateTime> attendanceDates) {
    final uniqueDays = attendanceDates
        .map((d) => DateTime(d.year, d.month, d.day))
        .toSet();
    var cursor = DateTime.now();
    cursor = DateTime(cursor.year, cursor.month, cursor.day);
    var streak = 0;

    while (uniqueDays.contains(cursor)) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }

  int _maxStreak(List<DateTime> attendanceDates) {
    if (attendanceDates.isEmpty) return 0;
    final unique =
        attendanceDates
            .map((d) => DateTime(d.year, d.month, d.day))
            .toSet()
            .toList()
          ..sort((a, b) => a.compareTo(b));

    var best = 1;
    var current = 1;
    for (var i = 1; i < unique.length; i++) {
      final prev = unique[i - 1];
      final now = unique[i];
      if (now.difference(prev).inDays == 1) {
        current++;
        if (current > best) best = current;
      } else {
        current = 1;
      }
    }
    return best;
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;
    final service = FirestoreService();

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: FutureBuilder<MemberModel?>(
        future: user != null
            ? service.getMemberByUserId(user.uid)
            : Future.value(null),
        builder: (context, snapshot) {
          final member = snapshot.data;

          return CustomScrollView(
            slivers: [
              SliverAppBar(
                floating: true,
                backgroundColor: AppColors.surface,
                elevation: 0,
                scrolledUnderElevation: 0,
                titleSpacing: 0,
                title: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      FutureBuilder<GymModel?>(
                        future: member != null
                            ? service.getGym(member.gymId)
                            : Future.value(null),
                        builder: (context, gymSnapshot) {
                          return Text(
                            gymSnapshot.data?.name.toUpperCase() ?? 'GYMFLOW',
                            style: AppTextStyles.titleMd,
                          );
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.notifications_outlined),
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const NotificationsScreen(),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                bottom: PreferredSize(
                  preferredSize: const Size.fromHeight(1),
                  child: Container(height: 1, color: AppColors.outlineVariant),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 32, 20, 100),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    const SizedBox(height: 8),

                    // Membership card
                    if (snapshot.connectionState == ConnectionState.waiting)
                      Container(
                        height: 180,
                        color: AppColors.surfaceContainerHigh,
                      )
                    else if (member != null) ...[
                      if (member.status == MemberStatus.pending)
                        Container(
                          padding: const EdgeInsets.all(28),
                          color: AppColors.surfaceContainerLow,
                          child: Column(
                            children: [
                              const Icon(
                                Icons.hourglass_empty,
                                size: 48,
                                color: AppColors.onSurfaceVariant,
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'MEMBERSHIP PENDING',
                                style: AppTextStyles.labelLg.copyWith(
                                  color: AppColors.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Your gym owner is reviewing your request. Please wait for approval or complete your payment at the counter.',
                                style: AppTextStyles.bodyMd.copyWith(
                                  color: AppColors.onSurfaceVariant,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        )
                      else ...[
                        Container(
                          padding: const EdgeInsets.all(28),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [AppColors.onSurface, Color(0xFF333333)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'MEMBERSHIP',
                                    style: AppTextStyles.caption.copyWith(
                                      color: AppColors.onPrimary.withValues(
                                        alpha: 0.5,
                                      ),
                                      letterSpacing: 3.0,
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: member.isActive
                                          ? Colors.white
                                          : Colors.transparent,
                                      border: member.isActive
                                          ? null
                                          : Border.all(color: Colors.white30),
                                    ),
                                    child: Text(
                                      member.status.name.toUpperCase(),
                                      style: AppTextStyles.labelSm.copyWith(
                                        color: member.isActive
                                            ? AppColors.onSurface
                                            : Colors.white60,
                                        fontSize: 9,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 28),
                              Text(
                                member.name.toUpperCase(),
                                style: AppTextStyles.headlineMd.copyWith(
                                  color: AppColors.onPrimary,
                                  fontSize: 24,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                member.planLabel.toUpperCase(),
                                style: AppTextStyles.bodyMd.copyWith(
                                  color: AppColors.onPrimary.withValues(
                                    alpha: 0.6,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 28),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'VALID UNTIL',
                                        style: AppTextStyles.caption.copyWith(
                                          color: AppColors.onPrimary.withValues(
                                            alpha: 0.4,
                                          ),
                                          fontSize: 8,
                                        ),
                                      ),
                                      Text(
                                        DateFormat(
                                          'MMM dd, yyyy',
                                        ).format(member.expiryDate),
                                        style: AppTextStyles.labelMd.copyWith(
                                          color: AppColors.onPrimary,
                                        ),
                                      ),
                                    ],
                                  ),
                                  StreamBuilder<List<DateTime>>(
                                    stream: service.attendanceStream(member.id),
                                    builder: (context, attendanceSnap) {
                                      final streak = _currentStreak(
                                        attendanceSnap.data ??
                                            const <DateTime>[],
                                      );
                                      return Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 8,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF1E1E1E),
                                          border: Border.all(
                                            color: Colors.white24,
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Icon(
                                              Icons.local_fire_department,
                                              color: Color(0xFFFFA116),
                                              size: 16,
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              '$streak',
                                              style: AppTextStyles.labelMd
                                                  .copyWith(
                                                    color: AppColors.onPrimary,
                                                  ),
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              'streak',
                                              style: AppTextStyles.labelSm
                                                  .copyWith(
                                                    color: AppColors.onPrimary
                                                        .withValues(
                                                          alpha: 0.65,
                                                        ),
                                                  ),
                                            ),
                                          ],
                                        ),
                                      );
                                    },
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        if (member.isExpired) ...[
                          const SizedBox(height: 20),
                          Container(
                            padding: const EdgeInsets.all(16),
                            color: AppColors.surfaceContainerLow,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'MEMBERSHIP EXPIRED',
                                  style: AppTextStyles.labelMd,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Request renewal and choose your next plan.',
                                  style: AppTextStyles.bodyMd.copyWith(
                                    color: AppColors.onSurfaceVariant,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton(
                                    onPressed: () => _requestPlanChange(
                                      context,
                                      service,
                                      member,
                                    ),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.primary,
                                      foregroundColor: AppColors.onPrimary,
                                      shape: const RoundedRectangleBorder(),
                                      elevation: 0,
                                    ),
                                    child: const Text(
                                      'REQUEST RENEWAL / CHANGE PLAN',
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 18),
                        StreamBuilder<List<DateTime>>(
                          stream: service.attendanceStream(member.id),
                          builder: (context, attendanceSnap) {
                            final dates =
                                attendanceSnap.data ?? const <DateTime>[];
                            return _AttendanceHistoryCard(
                              attendanceDates: dates,
                              maxStreak: _maxStreak(dates),
                            );
                          },
                        ),
                        const SizedBox(height: 32),
                      ],
                    ] else ...[
                      Container(
                        padding: const EdgeInsets.all(28),
                        color: AppColors.surfaceContainerLow,
                        child: Column(
                          children: [
                            const Icon(
                              Icons.fitness_center,
                              size: 48,
                              color: AppColors.onSurfaceVariant,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'NO MEMBERSHIP LINKED',
                              style: AppTextStyles.labelLg.copyWith(
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Ask your gym owner to add you as a member.',
                              style: AppTextStyles.bodyMd.copyWith(
                                color: AppColors.onSurfaceVariant,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ]),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _AttendanceHistoryCard extends StatefulWidget {
  final List<DateTime> attendanceDates;
  final int maxStreak;

  const _AttendanceHistoryCard({
    required this.attendanceDates,
    required this.maxStreak,
  });

  @override
  State<_AttendanceHistoryCard> createState() => _AttendanceHistoryCardState();
}

class _AttendanceHistoryCardState extends State<_AttendanceHistoryCard> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollToCurrentDay();
  }

  @override
  void didUpdateWidget(covariant _AttendanceHistoryCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.attendanceDates.length != widget.attendanceDates.length) {
      _scrollToCurrentDay();
    }
  }

  void _scrollToCurrentDay() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final end = DateTime(today.year, today.month, today.day);
    final start = end.subtract(const Duration(days: 364));

    final attendanceSet = widget.attendanceDates
        .map((d) => DateTime(d.year, d.month, d.day))
        .where((d) => !d.isBefore(start) && !d.isAfter(end))
        .toSet();

    // Build exact month sections over the visible 365-day range.
    final monthStarts = <DateTime>[];
    var monthCursor = DateTime(start.year, start.month, 1);
    while (!monthCursor.isAfter(end)) {
      monthStarts.add(monthCursor);
      monthCursor = DateTime(monthCursor.year, monthCursor.month + 1, 1);
    }

    final monthSections = <_MonthSection>[];
    for (final monthStart in monthStarts) {
      final monthEnd = DateTime(monthStart.year, monthStart.month + 1, 0);
      final visibleStart = monthStart.isBefore(start) ? start : monthStart;
      final visibleEnd = monthEnd.isAfter(end) ? end : monthEnd;
      if (visibleEnd.isBefore(visibleStart)) continue;

      final sectionWeekStart = visibleStart.subtract(
        Duration(days: visibleStart.weekday - 1),
      );
      final sectionWeekEnd = visibleEnd.add(
        Duration(days: 7 - visibleEnd.weekday),
      );
      final sectionDays =
          sectionWeekEnd.difference(sectionWeekStart).inDays + 1;
      final weekCount = (sectionDays / 7).ceil();

      monthSections.add(
        _MonthSection(
          label: DateFormat('MMM').format(monthStart),
          weekStart: sectionWeekStart,
          weekCount: weekCount,
          visibleStart: visibleStart,
          visibleEnd: visibleEnd,
        ),
      );
    }

    const cellSize = 10.0;
    const cellGap = 3.0;
    const monthGap = 12.0;

    final totalActiveDays = attendanceSet.length;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFF111111), width: 1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                'Total active days: $totalActiveDays    Max streak: ${widget.maxStreak}',
                style: AppTextStyles.labelSm.copyWith(
                  color: const Color(0xFF1A1A1A),
                  fontSize: 11,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            controller: _scrollController,
            scrollDirection: Axis.horizontal,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: monthSections.map((section) {
                    final block = Row(
                      children: List.generate(section.weekCount, (week) {
                        final weekStart = section.weekStart.add(
                          Duration(days: week * 7),
                        );
                        return Padding(
                          padding: EdgeInsets.only(
                            right: week == section.weekCount - 1 ? 0 : cellGap,
                          ),
                          child: Column(
                            children: List.generate(7, (day) {
                              final date = weekStart.add(Duration(days: day));
                              final inRange =
                                  !date.isBefore(section.visibleStart) &&
                                  !date.isAfter(section.visibleEnd);
                              final hit =
                                  inRange && attendanceSet.contains(date);
                              return Container(
                                margin: const EdgeInsets.only(bottom: cellGap),
                                width: cellSize,
                                height: cellSize,
                                decoration: BoxDecoration(
                                  color: !inRange
                                      ? Colors.transparent
                                      : (hit
                                            ? const Color(0xFF111111)
                                            : const Color(0xFFE8E8E8)),
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              );
                            }),
                          ),
                        );
                      }),
                    );
                    return Padding(
                      padding: EdgeInsets.only(
                        right: section == monthSections.last ? 0 : monthGap,
                      ),
                      child: block,
                    );
                  }).toList(),
                ),
                const SizedBox(height: 6),
                Row(
                  children: monthSections.map((section) {
                    final width =
                        (section.weekCount * cellSize) +
                        ((section.weekCount - 1) * cellGap);
                    return Padding(
                      padding: EdgeInsets.only(
                        right: section == monthSections.last ? 0 : monthGap,
                      ),
                      child: SizedBox(
                        width: width,
                        child: Text(
                          section.label,
                          style: AppTextStyles.labelSm.copyWith(
                            color: const Color(0xFF3A3A3A),
                            fontSize: 9,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MonthSection {
  final String label;
  final DateTime weekStart;
  final int weekCount;
  final DateTime visibleStart;
  final DateTime visibleEnd;

  _MonthSection({
    required this.label,
    required this.weekStart,
    required this.weekCount,
    required this.visibleStart,
    required this.visibleEnd,
  });
}
