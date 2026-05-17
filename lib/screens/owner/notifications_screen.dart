import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/notification_provider.dart';
import '../../models/notification_model.dart';
import '../../models/member_model.dart';
import '../../services/firestore_service.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  String _filter = 'all'; // 'all', 'unread', 'read'

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        title: const Text('NOTIFICATIONS'),
        backgroundColor: AppColors.surface,
        elevation: 0,
        actions: [
          TextButton(
            onPressed: () =>
                context.read<NotificationProvider>().markAllAsRead(),
            child: const Text('MARK ALL READ'),
          ),
        ],
      ),
      body: Column(
        children: [
          _buildFilterBar(),
          const Divider(),
          Expanded(
            child: Consumer<NotificationProvider>(
              builder: (context, provider, child) {
                var notifications = provider.notifications;

                if (_filter == 'unread') {
                  notifications = notifications
                      .where((n) => !n.isRead)
                      .toList();
                } else if (_filter == 'read') {
                  notifications = notifications.where((n) => n.isRead).toList();
                }

                if (provider.isLoading && notifications.isEmpty) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (notifications.isEmpty) {
                  return _buildEmptyState();
                }

                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: notifications.length,
                  separatorBuilder: (context, index) =>
                      const Divider(height: 32),
                  itemBuilder: (context, index) {
                    final notif = notifications[index];
                    return _NotificationItem(notification: notif);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterBar() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          _FilterChip(
            label: 'ALL',
            isSelected: _filter == 'all',
            onTap: () => setState(() => _filter = 'all'),
          ),
          const SizedBox(width: 8),
          _FilterChip(
            label: 'UNREAD',
            isSelected: _filter == 'unread',
            onTap: () => setState(() => _filter = 'unread'),
          ),
          const SizedBox(width: 8),
          _FilterChip(
            label: 'READ',
            isSelected: _filter == 'read',
            onTap: () => setState(() => _filter = 'read'),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.notifications_off_outlined,
            size: 64,
            color: AppColors.outline,
          ),
          const SizedBox(height: 16),
          Text(
            _filter == 'unread'
                ? 'NO UNREAD NOTIFICATIONS'
                : 'NO NOTIFICATIONS',
            style: AppTextStyles.labelLg,
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : Colors.transparent,
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.outlineVariant,
          ),
        ),
        child: Text(
          label,
          style: AppTextStyles.labelSm.copyWith(
            color: isSelected
                ? AppColors.onPrimary
                : AppColors.onSurfaceVariant,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}

class _NotificationItem extends StatelessWidget {
  final NotificationModel notification;
  final FirestoreService _service = FirestoreService();

  _NotificationItem({required this.notification});

  bool get _isJoinRequest =>
      notification.type == NotificationType.newMemberRequest;

  bool get _isRenewalRequest {
    final title = notification.title.toLowerCase();
    return title.contains('renewal request');
  }

  Future<String?> _pickPaymentMethod(BuildContext context, String title) {
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: const RoundedRectangleBorder(),
        title: Text(title.toUpperCase(), style: AppTextStyles.titleMd),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: const Text('CASH'),
              leading: const Icon(Icons.money),
              onTap: () => Navigator.of(ctx).pop('CASH'),
            ),
            ListTile(
              title: const Text('ONLINE (UPI/BANK)'),
              leading: const Icon(Icons.account_balance_wallet_outlined),
              onTap: () => Navigator.of(ctx).pop('ONLINE'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _onTap(BuildContext context) async {
    final provider = context.read<NotificationProvider>();
    await provider.markAsRead(notification.id);

    if (!_isJoinRequest && !_isRenewalRequest) {
      return;
    }

    final memberId = notification.data?['memberId'] as String?;
    if (memberId == null || memberId.isEmpty) return;

    if (!context.mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      builder: (ctx) {
        return _OwnerRequestActionSheet(
          notification: notification,
          memberId: memberId,
          isJoinRequest: _isJoinRequest,
          onPickPaymentMethod: (title) => _pickPaymentMethod(ctx, title),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final requestMemberId = notification.data?['memberId'] as String?;
    final isActionableRequest =
        (_isJoinRequest || _isRenewalRequest) &&
        requestMemberId != null &&
        requestMemberId.isNotEmpty;

    return InkWell(
      onTap: () => _onTap(context),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 8,
            height: 8,
            margin: const EdgeInsets.only(top: 6, right: 12),
            decoration: BoxDecoration(
              color: notification.isRead
                  ? Colors.transparent
                  : AppColors.primary,
              shape: BoxShape.circle,
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  notification.title.toUpperCase(),
                  style: AppTextStyles.titleMd.copyWith(
                    fontWeight: notification.isRead
                        ? FontWeight.normal
                        : FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  notification.body,
                  style: AppTextStyles.bodyMd.copyWith(
                    color: notification.isRead
                        ? AppColors.onSurfaceVariant
                        : AppColors.onSurface,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  DateFormat('MMM dd, hh:mm a').format(notification.createdAt),
                  style: AppTextStyles.caption,
                ),
              ],
            ),
          ),
          if (!isActionableRequest)
            IconButton(
              icon: const Icon(Icons.delete_outline, size: 20),
              onPressed: () => context
                  .read<NotificationProvider>()
                  .deleteNotification(notification.id),
            )
          else
            FutureBuilder<MemberModel?>(
              future: _service.getMember(requestMemberId),
              builder: (context, snapshot) {
                final member = snapshot.data;
                final pending = member?.status == MemberStatus.pending;

                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const SizedBox(
                    width: 40,
                    height: 40,
                    child: Center(
                      child: SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                  );
                }

                if (pending) {
                  return IconButton(
                    icon: const Icon(Icons.lock_outline, size: 20),
                    tooltip: 'Pending request must be accepted or declined.',
                    onPressed: null,
                  );
                }

                return IconButton(
                  icon: const Icon(Icons.delete_outline, size: 20),
                  onPressed: () => context
                      .read<NotificationProvider>()
                      .deleteNotification(notification.id),
                );
              },
            ),
        ],
      ),
    );
  }
}

class _OwnerRequestActionSheet extends StatefulWidget {
  final NotificationModel notification;
  final String memberId;
  final bool isJoinRequest;
  final Future<String?> Function(String title) onPickPaymentMethod;

  const _OwnerRequestActionSheet({
    required this.notification,
    required this.memberId,
    required this.isJoinRequest,
    required this.onPickPaymentMethod,
  });

  @override
  State<_OwnerRequestActionSheet> createState() =>
      _OwnerRequestActionSheetState();
}

class _OwnerRequestActionSheetState extends State<_OwnerRequestActionSheet> {
  final FirestoreService _service = FirestoreService();
  bool _isSubmitting = false;

  Future<void> _handlePrimaryAction(MemberModel member) async {
    final actionTitle = widget.isJoinRequest
        ? 'Approve Join Request'
        : 'Accept Renewal Request';
    final method = await widget.onPickPaymentMethod(actionTitle);
    if (method == null || !mounted) return;

    setState(() => _isSubmitting = true);
    try {
      if (widget.isJoinRequest) {
        await _service.approveMember(
          member.id,
          paymentMethod: method,
          amount: member.planPrice,
        );
      } else {
        await _service.renewMember(
          memberId: member.id,
          paymentMethod: method,
          amount: member.planPrice,
        );
      }
      await _service.notifyMembershipDecision(
        member: member,
        approved: true,
        isJoinRequest: widget.isJoinRequest,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.isJoinRequest
                ? 'Member added successfully.'
                : 'Renewal accepted successfully.',
          ),
        ),
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Action failed: $e')));
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  Future<void> _dismissRequest(MemberModel member) async {
    setState(() => _isSubmitting = true);
    try {
      await _service.updateMember(member.id, {
        'status': MemberStatus.expired.name,
      });
      await _service.notifyMembershipDecision(
        member: member,
        approved: false,
        isJoinRequest: widget.isJoinRequest,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Request dismissed.')));
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Could not dismiss request: $e')));
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
        child: FutureBuilder<MemberModel?>(
          future: _service.getMember(widget.memberId),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const SizedBox(
                height: 220,
                child: Center(child: CircularProgressIndicator()),
              );
            }

            final member = snapshot.data;
            if (member == null) {
              return const SizedBox(
                height: 220,
                child: Center(
                  child: Text('Member not found for this request.'),
                ),
              );
            }

            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.notification.title.toUpperCase(),
                  style: AppTextStyles.titleMd,
                ),
                const SizedBox(height: 6),
                Text(widget.notification.body, style: AppTextStyles.bodyMd),
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    border: Border.all(color: AppColors.outlineVariant),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        member.name.toUpperCase(),
                        style: AppTextStyles.titleMd,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Plan: ${member.planLabel}',
                        style: AppTextStyles.bodyMd,
                      ),
                      Text(
                        'Amount: INR ${member.planPrice.toStringAsFixed(0)}',
                        style: AppTextStyles.bodyMd,
                      ),
                      Text(
                        'Phone: ${member.phone.isEmpty ? '-' : member.phone}',
                        style: AppTextStyles.bodyMd,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                if (member.status != MemberStatus.pending)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Text(
                      'This request is already processed. You can delete this notification.',
                      style: AppTextStyles.caption,
                    ),
                  ),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed:
                            _isSubmitting ||
                                member.status != MemberStatus.pending
                            ? null
                            : () => _dismissRequest(member),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: AppColors.outline),
                          shape: const RoundedRectangleBorder(),
                        ),
                        child: const Text('DISMISS'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        onPressed:
                            _isSubmitting ||
                                member.status != MemberStatus.pending
                            ? null
                            : () => _handlePrimaryAction(member),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          shape: const RoundedRectangleBorder(),
                          elevation: 0,
                        ),
                        child: Text(
                          _isSubmitting
                              ? 'PROCESSING...'
                              : (widget.isJoinRequest
                                    ? 'ADD MEMBER'
                                    : 'ACCEPT RENEWAL'),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
