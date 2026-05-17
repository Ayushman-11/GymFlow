import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_theme.dart';
import '../../services/firestore_service.dart';
import '../../models/member_model.dart';

class MemberDetailsScreen extends StatelessWidget {
  final String memberId;
  const MemberDetailsScreen({super.key, required this.memberId});

  @override
  Widget build(BuildContext context) {
    final service = FirestoreService();

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
        title: Text('GYMFLOW', style: AppTextStyles.titleMd),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: AppColors.outlineVariant),
        ),
      ),
      body: FutureBuilder<MemberModel?>(
        future: service.getMember(memberId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            );
          }
          final member = snapshot.data;
          if (member == null) {
            return Center(
              child: Text('Member not found', style: AppTextStyles.bodyLg),
            );
          }
          return _MemberDetailsBody(member: member, service: service);
        },
      ),
    );
  }
}

class _MemberDetailsBody extends StatelessWidget {
  final MemberModel member;
  final FirestoreService service;
  const _MemberDetailsBody({required this.member, required this.service});

  Future<_ReminderTemplate?> _pickReminderTemplate(BuildContext context) {
    final daysLeft = member.expiryDate.difference(DateTime.now()).inDays;
    final renewalBody = daysLeft < 0
        ? 'Your membership is overdue by ${daysLeft.abs()} day(s). Renew now to restore your active access.'
        : 'Your membership expires in $daysLeft day(s). Renew now to avoid interruption.';

    final options = <_ReminderTemplate>[
      _ReminderTemplate(
        label: 'Renewal Reminder',
        title: 'Renewal Reminder',
        body: renewalBody,
      ),
      const _ReminderTemplate(
        label: 'Payment Pending',
        title: 'Payment Pending',
        body:
            'Your membership payment is pending. Please clear dues at the front desk.',
      ),
      const _ReminderTemplate(
        label: 'Visit Reminder',
        title: 'Visit Reminder',
        body:
            'We miss you at the gym. Check in today and keep your momentum going.',
      ),
    ];

    return showDialog<_ReminderTemplate>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: const RoundedRectangleBorder(),
        title: Text('SELECT REMINDER', style: AppTextStyles.titleMd),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: options
              .map(
                (option) => ListTile(
                  dense: true,
                  title: Text(option.label),
                  subtitle: Text(option.body),
                  onTap: () => Navigator.of(ctx).pop(option),
                ),
              )
              .toList(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 32, 20, 48),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (member.status == MemberStatus.pending) ...[
            _ApproveMemberCard(member: member, service: service),
            const SizedBox(height: 24),
          ],
          // Profile header
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 100,
                height: 100,
                color: AppColors.primary,
                child: Center(
                  child: Text(
                    member.initials,
                    style: AppTextStyles.headlineLg.copyWith(
                      color: AppColors.onPrimary,
                      fontSize: 36,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      member.name.toUpperCase(),
                      style: AppTextStyles.headlineMd.copyWith(fontSize: 26),
                    ),
                    const SizedBox(height: 8),
                    if (member.phone.isNotEmpty)
                      Row(
                        children: [
                          const Icon(Icons.call_outlined, size: 16),
                          const SizedBox(width: 6),
                          Text(member.phone, style: AppTextStyles.bodyMd),
                        ],
                      ),
                    const SizedBox(height: 12),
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
              ),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: FutureBuilder<bool>(
                  future: service.isAttendanceMarkedToday(member.id),
                  builder: (context, snapshot) {
                    final marked = snapshot.data ?? false;
                    return ElevatedButton(
                      onPressed: member.status == MemberStatus.pending
                          ? null
                          : () async {
                              if (marked) {
                                await service.unmarkAttendance(member.id);
                              } else {
                                await service.logAttendance(
                                  member.gymId,
                                  member.id,
                                );
                              }
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      marked
                                          ? 'Attendance unmarked for today'
                                          : 'Attendance marked for today',
                                    ),
                                  ),
                                );
                                context.pushReplacement(
                                  '/owner/members/${member.id}',
                                );
                              }
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        shape: const RoundedRectangleBorder(),
                        elevation: 0,
                      ),
                      child: Text(
                        marked ? 'UNMARK TODAY' : 'MARK PRESENT',
                        style: AppTextStyles.labelSm.copyWith(
                          color: AppColors.onPrimary,
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton(
                  onPressed: () async {
                    final confirmed = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        shape: const RoundedRectangleBorder(),
                        title: Text(
                          'DELETE MEMBER',
                          style: AppTextStyles.titleMd,
                        ),
                        content: Text(
                          'Are you sure you want to remove this member?',
                          style: AppTextStyles.bodyMd,
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => ctx.pop(false),
                            child: const Text('CANCEL'),
                          ),
                          ElevatedButton(
                            onPressed: () => ctx.pop(true),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              shape: const RoundedRectangleBorder(),
                            ),
                            child: const Text('DELETE'),
                          ),
                        ],
                      ),
                    );
                    if (confirmed == true) {
                      await service.deleteMember(member.id);
                      if (context.mounted) context.pop();
                    }
                  },
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppColors.primary),
                    shape: const RoundedRectangleBorder(),
                  ),
                  child: Text('DELETE MEMBER', style: AppTextStyles.labelSm),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: member.status == MemberStatus.pending
                      ? null
                      : () async {
                          final method = await showDialog<String>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              shape: const RoundedRectangleBorder(),
                              title: Text(
                                'RENEW MEMBERSHIP',
                                style: AppTextStyles.titleMd,
                              ),
                              content: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  ListTile(
                                    title: const Text('CASH'),
                                    leading: const Icon(Icons.money),
                                    onTap: () => ctx.pop('CASH'),
                                  ),
                                  ListTile(
                                    title: const Text('ONLINE (UPI/BANK)'),
                                    leading: const Icon(
                                      Icons.account_balance_wallet_outlined,
                                    ),
                                    onTap: () => ctx.pop('ONLINE'),
                                  ),
                                ],
                              ),
                            ),
                          );
                          if (method == null) return;

                          await service.renewMember(
                            memberId: member.id,
                            paymentMethod: method,
                            amount: member.planPrice,
                          );
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Membership renewed successfully',
                                ),
                              ),
                            );
                            context.pushReplacement(
                              '/owner/members/${member.id}',
                            );
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: const RoundedRectangleBorder(),
                    elevation: 0,
                  ),
                  child: Text(
                    'RENEW PLAN',
                    style: AppTextStyles.labelSm.copyWith(
                      color: AppColors.onPrimary,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton(
                  onPressed: member.status == MemberStatus.pending
                      ? null
                      : () async {
                          final reminder = await _pickReminderTemplate(context);
                          if (reminder == null) return;
                          try {
                            await service.sendOwnerSelectedReminder(
                              memberId: member.id,
                              title: reminder.title,
                              body: reminder.body,
                            );
                          } catch (e) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Could not send reminder: $e'),
                                ),
                              );
                            }
                            return;
                          }
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  '${reminder.label} sent to member inbox',
                                ),
                              ),
                            );
                          }
                        },
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppColors.primary),
                    shape: const RoundedRectangleBorder(),
                  ),
                  child: Text('SEND REMINDER', style: AppTextStyles.labelSm),
                ),
              ),
            ],
          ),
          const SizedBox(height: 40),

          // Bento info grid
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(20),
                  color: AppColors.surfaceContainerLow,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'MEMBERSHIP DETAILS',
                        style: AppTextStyles.caption.copyWith(
                          letterSpacing: 2.0,
                        ),
                      ),
                      const SizedBox(height: 20),
                      _InfoRow('CURRENT PLAN', member.planLabel.toUpperCase()),
                      const SizedBox(height: 16),
                      _InfoRow(
                        'PAYMENT STATUS',
                        member.feesPaid ? 'PAID IN FULL' : 'PENDING',
                      ),
                      const SizedBox(height: 16),
                      _InfoRow(
                        'START DATE',
                        DateFormat('MMM dd, yyyy').format(member.startDate),
                      ),
                      const SizedBox(height: 16),
                      _InfoRow(
                        'EXPIRY DATE',
                        DateFormat('MMM dd, yyyy').format(member.expiryDate),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ReminderTemplate {
  final String label;
  final String title;
  final String body;

  const _ReminderTemplate({
    required this.label,
    required this.title,
    required this.body,
  });
}

class _ApproveMemberCard extends StatefulWidget {
  final MemberModel member;
  final FirestoreService service;
  const _ApproveMemberCard({required this.member, required this.service});

  @override
  State<_ApproveMemberCard> createState() => _ApproveMemberCardState();
}

class _ApproveMemberCardState extends State<_ApproveMemberCard> {
  bool _isApproving = false;

  Future<void> _handleApproval() async {
    final method = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: const RoundedRectangleBorder(),
        title: Text('SELECT PAYMENT METHOD', style: AppTextStyles.titleMd),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: const Text('CASH'),
              leading: const Icon(Icons.money),
              onTap: () => ctx.pop('CASH'),
            ),
            ListTile(
              title: const Text('ONLINE (UPI/BANK)'),
              leading: const Icon(Icons.account_balance_wallet_outlined),
              onTap: () => ctx.pop('ONLINE'),
            ),
          ],
        ),
      ),
    );

    if (method != null) {
      setState(() => _isApproving = true);
      try {
        await widget.service.approveMember(
          widget.member.id,
          paymentMethod: method,
          amount: widget.member.planPrice,
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('MEMBER APPROVED SUCCESSFULLY')),
          );
          // Refresh details
          context.pushReplacement('/owner/members/${widget.member.id}');
        }
      } finally {
        if (mounted) setState(() => _isApproving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      color: Colors.amber.withValues(alpha: 0.1),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.info_outline, color: Colors.orange),
              const SizedBox(width: 8),
              Text(
                'PENDING APPROVAL',
                style: AppTextStyles.titleMd.copyWith(color: Colors.orange),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'This user has requested to join your gym under the ${widget.member.planLabel.toUpperCase()} plan. Please confirm if they have paid.',
            style: AppTextStyles.bodyMd,
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isApproving ? null : _handleApproval,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
              ),
              child: _isApproving
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('ACCEPT & MARK PAID'),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  const _InfoRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTextStyles.caption.copyWith(
            color: AppColors.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 2),
        Text(value, style: AppTextStyles.titleMd.copyWith(fontSize: 16)),
      ],
    );
  }
}
