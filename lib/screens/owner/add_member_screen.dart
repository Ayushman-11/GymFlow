import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../../services/firestore_service.dart';
import '../../models/member_model.dart';
import '../../models/gym_model.dart';
import '../../widgets/common/gymflow_button.dart';
import '../../widgets/common/gymflow_text_field.dart';

class AddMemberScreen extends StatefulWidget {
  final String? memberId;
  const AddMemberScreen({super.key, this.memberId});

  @override
  State<AddMemberScreen> createState() => _AddMemberScreenState();
}

class _AddMemberScreenState extends State<AddMemberScreen> {
  final _formKey = GlobalKey<FormState>();
  final FirestoreService _service = FirestoreService();

  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();

  MembershipPlan _plan = MembershipPlan.monthly;
  DateTime _startDate = DateTime.now();
  bool _feesPaid = false;
  String _paymentMethod = 'CASH';
  bool _isLoading = false;
  Map<String, double> _planPrices = {
    'monthly': 1500.0,
    'threeMonths': 4000.0,
    'sixMonths': 7500.0,
    'yearly': 14000.0,
  };
  
  String? _pendingUserId;
  DateTime? _createdAt;

  @override
  void initState() {
    super.initState();
    if (widget.memberId != null) {
      _loadPendingMember();
    }
  }

  Future<void> _loadPendingMember() async {
    setState(() => _isLoading = true);
    try {
      final doc = await FirebaseFirestore.instance.collection('members').doc(widget.memberId).get();
      if (doc.exists && doc.data() != null) {
        final data = doc.data()!;
        if (mounted) {
          setState(() {
            _nameController.text = data['name'] ?? '';
            _phoneController.text = data['phone'] ?? '';
            _emailController.text = data['email'] ?? '';
            _pendingUserId = data['userId'];
            _createdAt = (data['createdAt'] as Timestamp?)?.toDate();
          });
        }
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  DateTime _calcExpiry(DateTime start, MembershipPlan plan) {
    switch (plan) {
      case MembershipPlan.monthly: return start.add(const Duration(days: 30));
      case MembershipPlan.threeMonths: return start.add(const Duration(days: 90));
      case MembershipPlan.sixMonths: return start.add(const Duration(days: 180));
      case MembershipPlan.yearly: return start.add(const Duration(days: 365));
    }
  }

  String _normalizePhone(String value) {
    final digits = value.replaceAll(RegExp(r'[^0-9+]'), '');
    if (digits.isEmpty) return '';
    if (digits.startsWith('+')) return digits;
    if (digits.length == 10) return '+91$digits';
    return '+$digits';
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    final user = context.read<AuthProvider>().user;
    final gymId = user?.gymId ?? '';
    final expiryDate = _calcExpiry(_startDate, _plan);

    final member = MemberModel(
      id: widget.memberId ?? '',
      gymId: gymId,
      name: _nameController.text.trim(),
      phone: _phoneController.text.trim(),
      email: _emailController.text.trim(),
      plan: _plan,
      planPrice: _planPrices[_plan.name] ?? 0.0,
      status: _feesPaid ? MemberStatus.active : MemberStatus.pending,
      startDate: _startDate,
      expiryDate: expiryDate,
      feesPaid: _feesPaid,
      userId: _pendingUserId,
      normalizedPhone: _normalizePhone(_phoneController.text.trim()),
      whatsappOptIn: true,
      preferredChannel: 'whatsapp',
      createdAt: _createdAt ?? DateTime.now(),
    );

    try {
      if (widget.memberId != null) {
        await _service.updateMember(widget.memberId!, member.toMap());
        if (_feesPaid) {
          await _service.approveMember(
            widget.memberId!,
            paymentMethod: _paymentMethod,
            amount: member.planPrice,
          );
        }
      } else {
        await _service.addMember(member, paymentMethod: _paymentMethod);
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Member added successfully')),
        );
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (context, child) => Theme(
        data: ThemeData(
          colorScheme: const ColorScheme.light(
            primary: AppColors.primary,
            onPrimary: AppColors.onPrimary,
            surface: AppColors.surface,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _startDate = picked);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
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
      body: StreamBuilder<GymModel?>(
        stream: context.read<AuthProvider>().user?.gymId != null 
            ? _service.gymStream(context.read<AuthProvider>().user!.gymId!) 
            : const Stream.empty(),
        builder: (context, snapshot) {
          final gym = snapshot.data;
          final planPrices = gym?.planPrices ?? {
            'monthly': 1500.0,
            'threeMonths': 4000.0,
            'sixMonths': 7500.0,
            'yearly': 14000.0,
          };
          // Keep state in sync so _handleSave can access current prices
          if (_planPrices != planPrices) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) setState(() => _planPrices = planPrices);
            });
          }
          
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 32, 20, 120),
            child: Form(
              key: _formKey,
              child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.memberId != null ? 'APPROVE MEMBER' : 'ADD NEW MEMBER', style: AppTextStyles.headlineLg.copyWith(fontSize: 36)),
              const SizedBox(height: 8),
              Text(
                widget.memberId != null ? 'Review and approve member request.' : 'Add a new member to the gym.',
                style: AppTextStyles.bodyLg.copyWith(color: AppColors.onSurfaceVariant),
              ),
              const SizedBox(height: 40),

              // Section 01
              _SectionHeader(number: '01', label: 'PERSONAL IDENTITY'),
              const SizedBox(height: 20),
              GymFlowTextField(
                controller: _nameController,
                label: 'FULL NAME',
                hint: 'JULIAN CASABLANCAS',
                validator: (v) => v == null || v.isEmpty ? 'Name is required' : null,
              ),
              const SizedBox(height: 16),
              GymFlowTextField(
                controller: _phoneController,
                label: 'PHONE NUMBER',
                hint: '+1 (555) 000-0000',
                keyboardType: TextInputType.phone,
                prefixIcon: const Icon(Icons.call_outlined, size: 20),
              ),
              const SizedBox(height: 16),
              GymFlowTextField(
                controller: _emailController,
                label: 'EMAIL (OPTIONAL)',
                hint: 'member@email.com',
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 36),

              // Section 02
              _SectionHeader(number: '02', label: 'MEMBERSHIP TIER'),
              const SizedBox(height: 20),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('SELECT PLAN', style: AppTextStyles.labelSm.copyWith(letterSpacing: 1.8)),
                  const SizedBox(height: 8),
                  Container(
                    decoration: BoxDecoration(
                      border: Border.all(color: AppColors.onSurface),
                    ),
                    child: Column(
                      children: MembershipPlan.values.map((plan) {
                        final isSelected = _plan == plan;
                        final price = planPrices[plan.name] ?? 0.0;
                        return GestureDetector(
                          onTap: () => setState(() => _plan = plan),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                            color: isSelected ? AppColors.primary : AppColors.surface,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  plan.name.toUpperCase(),
                                  style: AppTextStyles.labelLg.copyWith(
                                    color: isSelected ? AppColors.onPrimary : AppColors.onSurface,
                                  ),
                                ),
                                Text(
                                  '₹${price.toStringAsFixed(0)}',
                                  style: AppTextStyles.titleMd.copyWith(
                                    color: isSelected ? AppColors.onPrimary : AppColors.onSurface,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              GestureDetector(
                onTap: _selectDate,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('START DATE', style: AppTextStyles.labelSm.copyWith(letterSpacing: 1.8)),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                      decoration: BoxDecoration(border: Border.all(color: AppColors.onSurface)),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            DateFormat('MMM dd, yyyy').format(_startDate),
                            style: AppTextStyles.bodyMd,
                          ),
                          const Icon(Icons.calendar_today_outlined, size: 18),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 36),

              // Section 03
              _SectionHeader(number: '03', label: 'FINANCIAL STATUS'),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(border: Border.all(color: AppColors.onSurface)),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(border: Border.all(color: AppColors.onSurface)),
                      child: const Icon(Icons.receipt_long_outlined),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('FEES PAID', style: AppTextStyles.labelMd),
                          Text(
                            'CURRENT CYCLE PAYMENT RECEIVED',
                            style: AppTextStyles.labelSm.copyWith(
                              color: AppColors.onSurfaceVariant,
                              fontSize: 9,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: _feesPaid,
                      onChanged: (v) => setState(() => _feesPaid = v),
                      activeThumbColor: AppColors.primary,
                    trackColor: WidgetStateProperty.resolveWith((states) {
                      if (states.contains(WidgetState.selected)) return AppColors.primary;
                      return AppColors.surfaceContainerHigh;
                    }),
                    ),
                  ],
                ),
              ),
              if (_feesPaid) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(border: Border.all(color: AppColors.onSurface)),
                  child: Row(
                    children: [
                      _MethodButton(
                        label: 'CASH',
                        isSelected: _paymentMethod == 'CASH',
                        onTap: () => setState(() => _paymentMethod = 'CASH'),
                      ),
                      const SizedBox(width: 12),
                      _MethodButton(
                        label: 'ONLINE',
                        isSelected: _paymentMethod == 'ONLINE',
                        onTap: () => setState(() => _paymentMethod = 'ONLINE'),
                      ),
                    ],
                  ),
                ),
              ],
              ],
            ),
          ),
        );
        },
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.outlineVariant)),
        ),
        child: GymFlowButton(
          label: 'SAVE MEMBER',
          isLoading: _isLoading,
          onPressed: _handleSave,
          icon: Icons.person_add_outlined,
        ),
      ),
    );
  }
}

class _MethodButton extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _MethodButton({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primary : Colors.transparent,
            border: Border.all(
              color: isSelected ? AppColors.primary : AppColors.onSurface,
            ),
          ),
          child: Center(
            child: Text(
              label,
              style: AppTextStyles.labelSm.copyWith(
                color: isSelected ? AppColors.onPrimary : AppColors.onSurface,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String number;
  final String label;
  const _SectionHeader({required this.number, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      color: AppColors.primary,
      child: Text(
        '$number. $label',
        style: AppTextStyles.labelMd.copyWith(color: AppColors.onPrimary),
      ),
    );
  }
}
