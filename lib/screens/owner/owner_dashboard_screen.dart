import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/notification_provider.dart';
import '../../services/firestore_service.dart';
import '../../models/member_model.dart';
import '../../models/gym_model.dart';

class OwnerDashboardScreen extends StatefulWidget {
  const OwnerDashboardScreen({super.key});

  @override
  State<OwnerDashboardScreen> createState() => _OwnerDashboardScreenState();
}

class _OwnerDashboardScreenState extends State<OwnerDashboardScreen> {
  final FirestoreService _service = FirestoreService();
  Map<String, int> _stats = {};
  Map<String, int> _dues = {};
  double _monthlyRevenue = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    final auth = context.read<AuthProvider>();
    final gymId = auth.user?.gymId;
    if (gymId == null) return;
    final stats = await _service.getMemberStats(gymId);
    final dues = await _service.getDuesSnapshot(gymId);
    final revenue = await _service.getMonthlyRevenue(gymId);
    if (mounted) {
      setState(() {
        _stats = stats;
        _dues = dues;
        _monthlyRevenue = revenue;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;
    final gymId = user?.gymId ?? '';

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _loadStats,
        child: CustomScrollView(
          slivers: [
            // AppBar
            SliverAppBar(
              floating: true,
              backgroundColor: AppColors.surface,
              elevation: 0,
              scrolledUnderElevation: 0,
              pinned: false,
              titleSpacing: 0,
              title: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: const BoxDecoration(
                            color: AppColors.primary,
                            shape: BoxShape.rectangle,
                          ),
                          child: Center(
                            child: Text(
                              user?.name.substring(0, 2).toUpperCase() ?? 'GY',
                              style: AppTextStyles.labelMd.copyWith(
                                color: AppColors.onPrimary,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        FutureBuilder<GymModel?>(
                          future: gymId.isNotEmpty
                              ? _service.getGym(gymId)
                              : Future.value(null),
                          builder: (context, snapshot) {
                            return Text(
                              snapshot.data?.name.toUpperCase() ?? 'GYMFLOW',
                              style: AppTextStyles.titleMd,
                            );
                          },
                        ),
                      ],
                    ),
                    Consumer<NotificationProvider>(
                      builder: (context, notifProvider, child) {
                        final unreadCount = notifProvider.unreadCount;
                        return Stack(
                          clipBehavior: Clip.none,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.notifications_outlined),
                              onPressed: () =>
                                  context.push('/owner/notifications'),
                            ),
                            if (unreadCount > 0)
                              Positioned(
                                right: 8,
                                top: 8,
                                child: Container(
                                  padding: const EdgeInsets.all(2),
                                  decoration: const BoxDecoration(
                                    color: AppColors.primary,
                                    shape: BoxShape.circle,
                                  ),
                                  constraints: const BoxConstraints(
                                    minWidth: 16,
                                    minHeight: 16,
                                  ),
                                  child: Text(
                                    unreadCount > 9 ? '9+' : '$unreadCount',
                                    style: const TextStyle(
                                      color: AppColors.onPrimary,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(1),
                child: Container(height: 1, color: AppColors.onSurface),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.all(20),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  // Greeting
                  const SizedBox(height: 32),
                  Text(
                    'HELLO, ${(user?.name.split(' ').first ?? 'THERE').toUpperCase()}.',
                    style: AppTextStyles.headlineLg.copyWith(fontSize: 40),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Your daily gym report.',
                    style: AppTextStyles.bodyLg.copyWith(
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => context.go('/owner/members'),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: AppColors.primary),
                            shape: const RoundedRectangleBorder(),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          child: Text(
                            'VIEW MEMBERS',
                            style: AppTextStyles.labelMd.copyWith(
                              letterSpacing: 1.5,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () => context.push('/owner/members/add'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            shape: const RoundedRectangleBorder(),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            elevation: 0,
                          ),
                          child: Text(
                            'ADD MEMBER',
                            style: AppTextStyles.labelMd.copyWith(
                              color: AppColors.onPrimary,
                              letterSpacing: 1.5,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 40),

                  // Stats bento grid
                  _StatsGrid(
                    stats: _stats,
                    dues: _dues,
                    revenue: _monthlyRevenue,
                    loading: _loading,
                  ),
                  const SizedBox(height: 14),
                  StreamBuilder<Set<String>>(
                    stream: gymId.isNotEmpty
                        ? _service.todayAttendanceMemberIdsStream(gymId)
                        : const Stream.empty(),
                    builder: (context, snapshot) {
                      final checkedIn = snapshot.data?.length ?? 0;
                      return Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        color: AppColors.surfaceContainerLow,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'TODAY CHECK-INS: $checkedIn',
                              style: AppTextStyles.labelMd,
                            ),
                            Text(
                              'DUE SOON: ${_dues['dueSoon'] ?? 0}',
                              style: AppTextStyles.labelMd,
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 40),

                  // Recent members
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'RECENT ACTIVITY',
                        style: AppTextStyles.headlineMd.copyWith(fontSize: 24),
                      ),
                      TextButton(
                        onPressed: () => context.go('/owner/members'),
                        child: Text(
                          'VIEW ALL',
                          style: AppTextStyles.labelSm.copyWith(
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Container(height: 1, color: AppColors.onSurface),
                  const SizedBox(height: 8),

                  StreamBuilder<List<MemberModel>>(
                    stream: gymId.isNotEmpty
                        ? _service.membersStream(gymId)
                        : const Stream.empty(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const _MemberSkeleton();
                      }
                      final members = snapshot.data?.take(5).toList() ?? [];
                      if (members.isEmpty) {
                        return _EmptyMembersState(
                          onAdd: () => context.push('/owner/members/add'),
                        );
                      }
                      return Column(
                        children: members
                            .map(
                              (m) => _MemberRow(
                                member: m,
                                onTap: () =>
                                    context.push('/owner/members/${m.id}'),
                              ),
                            )
                            .toList(),
                      );
                    },
                  ),
                  const SizedBox(height: 100),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatsGrid extends StatelessWidget {
  final Map<String, int> stats;
  final Map<String, int> dues;
  final double revenue;
  final bool loading;

  const _StatsGrid({
    required this.stats,
    required this.dues,
    required this.revenue,
    required this.loading,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(border: Border.all(color: AppColors.onSurface)),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _StatCell(
                  icon: Icons.groups_outlined,
                  label: 'TOTAL MEMBERS',
                  value: loading ? '–' : '${stats['total'] ?? 0}',
                ),
              ),
              Container(width: 1, color: AppColors.onSurface, height: 120),
              Expanded(
                child: _StatCell(
                  icon: Icons.bolt_outlined,
                  label: 'ACTIVE MEMBERS',
                  value: loading ? '–' : '${stats['active'] ?? 0}',
                ),
              ),
            ],
          ),
          Container(height: 1, color: AppColors.onSurface),
          Row(
            children: [
              Expanded(
                child: _StatCell(
                  icon: Icons.event_available_outlined,
                  label: 'DUE TODAY',
                  value: loading ? '–' : '${dues['dueToday'] ?? 0}',
                ),
              ),
              Container(width: 1, color: AppColors.onSurface, height: 120),
              Expanded(
                child: _StatCell(
                  icon: Icons.event_busy_outlined,
                  label: 'OVERDUE',
                  value: loading ? '–' : '${dues['overdue'] ?? 0}',
                ),
              ),
            ],
          ),
          Container(height: 1, color: AppColors.onSurface),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            color: AppColors.surface,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'MONTHLY REVENUE',
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.onSurfaceVariant,
                    fontSize: 10,
                  ),
                ),
                Text(
                  loading ? '–' : '₹${revenue.toStringAsFixed(0)}',
                  style: AppTextStyles.titleMd,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCell extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _StatCell({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      height: 120,
      color: AppColors.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(children: [Icon(icon, size: 22, color: AppColors.onSurface)]),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.onSurfaceVariant,
                  fontSize: 9,
                ),
              ),
              Text(value, style: AppTextStyles.display.copyWith(fontSize: 32)),
            ],
          ),
        ],
      ),
    );
  }
}

class _MemberRow extends StatelessWidget {
  final MemberModel member;
  final VoidCallback onTap;

  const _MemberRow({required this.member, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: AppColors.outlineVariant)),
        ),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              color: AppColors.surfaceContainerHigh,
              child: Center(
                child: Text(member.initials, style: AppTextStyles.titleMd),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    member.name.toUpperCase(),
                    style: AppTextStyles.titleMd.copyWith(fontSize: 16),
                  ),
                  Text(
                    member.planLabel,
                    style: AppTextStyles.bodyMd.copyWith(
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: member.isActive
                        ? AppColors.primary
                        : Colors.transparent,
                    border: member.isActive
                        ? null
                        : Border.all(color: AppColors.primary),
                  ),
                  child: Text(
                    member.status.name.toUpperCase(),
                    style: AppTextStyles.labelSm.copyWith(
                      color: member.isActive
                          ? AppColors.onPrimary
                          : AppColors.primary,
                      fontSize: 9,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MemberSkeleton extends StatelessWidget {
  const _MemberSkeleton();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(
        3,
        (_) => Container(
          margin: const EdgeInsets.symmetric(vertical: 8),
          height: 72,
          color: AppColors.surfaceContainerHigh,
        ),
      ),
    );
  }
}

class _EmptyMembersState extends StatelessWidget {
  final VoidCallback onAdd;
  const _EmptyMembersState({required this.onAdd});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48),
      child: Column(
        children: [
          Icon(
            Icons.group_outlined,
            size: 48,
            color: AppColors.onSurfaceVariant,
          ),
          const SizedBox(height: 16),
          Text(
            'NO MEMBERS YET',
            style: AppTextStyles.labelLg.copyWith(
              color: AppColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 24),
          TextButton(
            onPressed: onAdd,
            child: Text(
              'ADD FIRST MEMBER →',
              style: AppTextStyles.labelMd.copyWith(
                decoration: TextDecoration.underline,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
