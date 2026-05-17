import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../../services/firestore_service.dart';
import '../../models/payment_model.dart';

class PaymentsScreen extends StatelessWidget {
  const PaymentsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.read<AuthProvider>().user;
    final gymId = user?.gymId ?? '';
    final service = FirestoreService();

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text('GYMFLOW', style: AppTextStyles.titleMd),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: AppColors.outlineVariant),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () {},
          ),
        ],
      ),
      body: StreamBuilder<List<PaymentModel>>(
        stream: gymId.isNotEmpty
            ? service.paymentsStream(gymId)
            : const Stream.empty(),
        builder: (context, snapshot) {
          final payments = snapshot.data ?? [];
          final settled = payments
              .where((p) => p.status == PaymentStatus.settled)
              .toList();
          final totalRevenue = settled.fold<double>(0, (s, p) => s + p.amount);

          return CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 32, 20, 0),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'REVENUE STREAMS',
                        style: AppTextStyles.headlineLg.copyWith(fontSize: 36),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Overview of club growth and member contributions.',
                        style: AppTextStyles.bodyLg.copyWith(
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 32),

                      // Revenue bento grid
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          border: Border.all(color: AppColors.onSurface),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'MONTHLY REVENUE',
                                  style: AppTextStyles.caption.copyWith(
                                    letterSpacing: 2.0,
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    border: Border.all(
                                      color: AppColors.onSurface,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.trending_up, size: 14),
                                      const SizedBox(width: 4),
                                      Text(
                                        '+12.5%',
                                        style: AppTextStyles.labelSm.copyWith(
                                          fontSize: 10,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Text(
                              '₹${totalRevenue.toStringAsFixed(2)}',
                              style: AppTextStyles.display.copyWith(
                                fontSize: 40,
                                letterSpacing: -1,
                              ),
                            ),
                            const SizedBox(height: 16),
                            LinearProgressIndicator(
                              value: payments.isEmpty
                                  ? 0
                                  : settled.length / payments.length,
                              backgroundColor: AppColors.surfaceContainerHigh,
                              valueColor: const AlwaysStoppedAnimation<Color>(
                                AppColors.primary,
                              ),
                              minHeight: 4,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 40),

                      // Transaction header
                      Text(
                        'RECENT TRANSACTIONS',
                        style: AppTextStyles.caption.copyWith(
                          letterSpacing: 2.0,
                        ),
                      ),
                      Container(
                        height: 1,
                        color: AppColors.onSurface,
                        margin: const EdgeInsets.only(top: 12),
                      ),
                    ],
                  ),
                ),
              ),
              if (payments.isEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(48),
                    child: Center(
                      child: Column(
                        children: [
                          const Icon(
                            Icons.payments_outlined,
                            size: 48,
                            color: AppColors.onSurfaceVariant,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'NO TRANSACTIONS YET',
                            style: AppTextStyles.labelLg.copyWith(
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate((context, i) {
                      final p = payments[i];
                      return _TransactionRow(payment: p);
                    }, childCount: payments.length),
                  ),
                ),
              const SliverPadding(padding: EdgeInsets.only(bottom: 100)),
            ],
          );
        },
      ),
    );
  }
}

class _TransactionRow extends StatelessWidget {
  final PaymentModel payment;
  const _TransactionRow({required this.payment});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 4),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.outlineVariant)),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.outlineVariant),
            ),
            child: const Icon(Icons.credit_card_outlined, size: 20),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  payment.memberName.toUpperCase(),
                  style: AppTextStyles.titleMd.copyWith(fontSize: 16),
                ),
                Text(
                  '${payment.planLabel} • ${DateFormat('MMM dd, yyyy').format(payment.date)}',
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
              Text(
                '₹${payment.amount.toStringAsFixed(2)}',
                style: AppTextStyles.headlineMd.copyWith(fontSize: 20),
              ),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                color: payment.status == PaymentStatus.settled
                    ? AppColors.primary
                    : AppColors.surfaceContainerHigh,
                child: Text(
                  payment.status == PaymentStatus.settled
                      ? 'SETTLED'
                      : 'PENDING',
                  style: AppTextStyles.labelSm.copyWith(
                    color: payment.status == PaymentStatus.settled
                        ? AppColors.onPrimary
                        : AppColors.onSurface,
                    fontSize: 9,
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
