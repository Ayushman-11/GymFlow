import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../../models/user_model.dart';
import '../../widgets/common/gymflow_button.dart';
import '../../widgets/common/gymflow_text_field.dart';
import '../../models/gym_model.dart';
import '../../models/member_model.dart';
import '../../services/firestore_service.dart';

class SignupScreen extends StatefulWidget {
  final UserRole role;
  const SignupScreen({super.key, required this.role});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _gymNameController = TextEditingController();
  final _gymLocationController = TextEditingController();

  String? _selectedGymId;
  MembershipPlan _selectedPlan = MembershipPlan.monthly;
  List<GymModel> _gyms = [];
  bool _isLoadingGyms = false;

  bool _obscurePassword = true;
  late AnimationController _animController;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _fadeAnim = CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    _animController.forward();

    if (widget.role == UserRole.member) {
      _loadGyms();
    }
  }

  Future<void> _loadGyms() async {
    setState(() => _isLoadingGyms = true);
    try {
      final gyms = await FirestoreService().getAllGyms();
      if (mounted) {
        setState(() {
          _gyms = gyms;
          if (_gyms.isNotEmpty) _selectedGymId = _gyms.first.id;
        });
      }
    } catch (e) {
      debugPrint('Failed to load gyms: $e');
    } finally {
      if (mounted) setState(() => _isLoadingGyms = false);
    }
  }

  @override
  void dispose() {
    _animController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    _phoneController.dispose();
    _gymNameController.dispose();
    _gymLocationController.dispose();
    super.dispose();
  }

  Future<void> _handleSignUp() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final success = await auth.signUp(
      email: _emailController.text.trim(),
      password: _passwordController.text,
      name: _nameController.text.trim(),
      role: widget.role,
      phone: _phoneController.text.trim().isNotEmpty
          ? _phoneController.text.trim()
          : null,
      gymName: widget.role == UserRole.owner
          ? _gymNameController.text.trim()
          : null,
      gymLocation: widget.role == UserRole.owner
          ? _gymLocationController.text.trim()
          : null,
      gymId: widget.role == UserRole.member ? _selectedGymId : null,
      selectedPlan: widget.role == UserRole.member ? _selectedPlan : null,
    );
    if (!success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(auth.errorMessage ?? 'Sign up failed')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final isLoading = auth.status == AuthStatus.loading;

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
        title: Text('GYMFLOW', style: AppTextStyles.titleLg),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: FadeTransition(
            opacity: _fadeAnim,
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 16),
                  Text(
                    widget.role == UserRole.owner
                        ? 'REQUEST ACCESS'
                        : 'JOIN STUDIO',
                    style: AppTextStyles.headlineLg.copyWith(fontSize: 36),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    widget.role == UserRole.owner
                        ? 'Sign up to manage your gym.'
                        : 'Create your athlete profile.',
                    style: AppTextStyles.bodyLg.copyWith(
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 32),

                  // Personal info
                  _buildSectionHeader('00. PERSONAL IDENTITY'),
                  const SizedBox(height: 16),
                  GymFlowTextField(
                    controller: _nameController,
                    label: 'FULL NAME',
                    hint: 'Your full name',
                    validator: (v) =>
                        v == null || v.isEmpty ? 'Name is required' : null,
                  ),
                  const SizedBox(height: 16),
                  GymFlowTextField(
                    controller: _phoneController,
                    label: 'PHONE NUMBER',
                    hint: '+1 (555) 000-0000',
                    keyboardType: TextInputType.phone,
                    prefixIcon: const Icon(Icons.call_outlined, size: 20),
                  ),
                  const SizedBox(height: 32),

                  // Gym info
                  _buildSectionHeader('01. GYM DETAILS'),
                  const SizedBox(height: 16),
                  if (widget.role == UserRole.owner) ...[
                    GymFlowTextField(
                      controller: _gymNameController,
                      label: 'GYM NAME',
                      hint: 'Iron Haven Elite',
                      validator: (v) => v == null || v.isEmpty
                          ? 'Gym name is required'
                          : null,
                    ),
                    const SizedBox(height: 16),
                    GymFlowTextField(
                      controller: _gymLocationController,
                      label: 'GYM LOCATION',
                      hint: 'Downtown, San Francisco',
                      prefixIcon: const Icon(
                        Icons.location_on_outlined,
                        size: 20,
                      ),
                    ),
                  ] else ...[
                    if (_isLoadingGyms)
                      const Center(
                        child: CircularProgressIndicator(
                          color: AppColors.primary,
                        ),
                      )
                    else
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'SELECT YOUR GYM',
                            style: AppTextStyles.labelSm.copyWith(
                              letterSpacing: 1.8,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: AppColors.outlineVariant,
                              ),
                              color: AppColors.surface,
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: _selectedGymId,
                                isExpanded: true,
                                dropdownColor: AppColors.surfaceContainerHigh,
                                icon: const Icon(
                                  Icons.keyboard_arrow_down,
                                  color: AppColors.onSurfaceVariant,
                                ),
                                items: _gyms.map((gym) {
                                  return DropdownMenuItem<String>(
                                    value: gym.id,
                                    child: Text(
                                      gym.name.toUpperCase(),
                                      style: AppTextStyles.bodyLg.copyWith(
                                        color: AppColors.onSurface,
                                      ),
                                    ),
                                  );
                                }).toList(),
                                onChanged: (val) {
                                  setState(() => _selectedGymId = val);
                                },
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'SELECT PLAN',
                            style: AppTextStyles.labelSm.copyWith(
                              letterSpacing: 1.8,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: AppColors.outlineVariant,
                              ),
                              color: AppColors.surface,
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<MembershipPlan>(
                                value: _selectedPlan,
                                isExpanded: true,
                                dropdownColor: AppColors.surfaceContainerHigh,
                                icon: const Icon(
                                  Icons.keyboard_arrow_down,
                                  color: AppColors.onSurfaceVariant,
                                ),
                                items: MembershipPlan.values.map((plan) {
                                  final gym = _gyms.firstWhere(
                                    (g) => g.id == _selectedGymId,
                                    orElse: () => GymModel(
                                      id: '',
                                      name: '',
                                      ownerUid: '',
                                      ownerName: '',
                                      location: '',
                                      planPrices: const {},
                                      communicationSettings: const CommunicationSettings(
                                        automatedWhatsappRemindersEnabled: false,
                                        supportContactNumber: '',
                                        renewalInstructions:
                                            'Renew your membership at the front desk.',
                                        timezone: 'Asia/Kolkata',
                                      ),
                                      createdAt: DateTime.now(),
                                    ),
                                  );
                                  final price =
                                      gym.planPrices[plan.name] ?? 0.0;
                                  final label = switch (plan) {
                                    MembershipPlan.monthly => 'MONTHLY',
                                    MembershipPlan.threeMonths => '3 MONTHS',
                                    MembershipPlan.sixMonths => '6 MONTHS',
                                    MembershipPlan.yearly => 'YEARLY',
                                  };
                                  return DropdownMenuItem<MembershipPlan>(
                                    value: plan,
                                    child: Text(
                                      '$label - ₹${price.toStringAsFixed(0)}',
                                      style: AppTextStyles.bodyLg.copyWith(
                                        color: AppColors.onSurface,
                                      ),
                                    ),
                                  );
                                }).toList(),
                                onChanged: (val) {
                                  if (val != null) {
                                    setState(() => _selectedPlan = val);
                                  }
                                },
                              ),
                            ),
                          ),
                        ],
                      ),
                  ],
                  const SizedBox(height: 32),
                  _buildSectionHeader('02. CREDENTIALS'),
                  const SizedBox(height: 16),
                  GymFlowTextField(
                    controller: _emailController,
                    label: 'EMAIL ADDRESS',
                    hint: 'name@studio.com',
                    keyboardType: TextInputType.emailAddress,
                    suffixIcon: const Icon(Icons.mail_outline, size: 20),
                    validator: (v) {
                      if (v == null || v.isEmpty) return 'Email is required';
                      if (!v.contains('@')) return 'Enter a valid email';
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  GymFlowTextField(
                    controller: _passwordController,
                    label: 'PASSWORD',
                    hint: '••••••••',
                    obscureText: _obscurePassword,
                    suffixIcon: GestureDetector(
                      onTap: () =>
                          setState(() => _obscurePassword = !_obscurePassword),
                      child: Icon(
                        _obscurePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        size: 20,
                      ),
                    ),
                    validator: (v) {
                      if (v == null || v.isEmpty) return 'Password is required';
                      if (v.length < 6) {
                        return 'Password must be at least 6 characters';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 40),
                  GymFlowButton(
                    label: widget.role == UserRole.owner
                        ? 'CREATE GYM ACCOUNT'
                        : 'JOIN AS ATHLETE',
                    isLoading: isLoading,
                    onPressed: _handleSignUp,
                    icon: Icons.person_add_outlined,
                  ),
                  const SizedBox(height: 24),
                  Center(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'ALREADY A MEMBER? ',
                          style: AppTextStyles.labelSm.copyWith(
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                        GestureDetector(
                          onTap: () => context.pop(),
                          child: Text(
                            'SIGN IN',
                            style: AppTextStyles.labelSm.copyWith(
                              decoration: TextDecoration.underline,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 48),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      color: AppColors.primary,
      child: Text(
        text,
        style: AppTextStyles.labelMd.copyWith(color: AppColors.onPrimary),
      ),
    );
  }
}
