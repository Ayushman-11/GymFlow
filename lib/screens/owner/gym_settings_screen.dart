import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../../services/firestore_service.dart';
import '../../models/gym_model.dart';

class GymSettingsScreen extends StatelessWidget {
  const GymSettingsScreen({super.key});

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
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
        title: Text('GYM SETTINGS', style: AppTextStyles.titleMd),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: AppColors.outlineVariant),
        ),
      ),
      body: gymId.isEmpty
          ? const Center(child: Text('No gym found.'))
          : StreamBuilder<GymModel?>(
              stream: service.gymStream(gymId),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final gym = snapshot.data;
                if (gym == null) {
                  return const Center(child: Text('Could not load gym data.'));
                }
                return _PricingEditor(gym: gym, service: service);
              },
            ),
    );
  }
}

class _PricingEditor extends StatefulWidget {
  final GymModel gym;
  final FirestoreService service;

  const _PricingEditor({required this.gym, required this.service});

  @override
  State<_PricingEditor> createState() => _PricingEditorState();
}

class _PricingEditorState extends State<_PricingEditor> {
  late Map<String, TextEditingController> _controllers;
  late TextEditingController _supportContactController;
  late TextEditingController _renewalInstructionsController;
  late TextEditingController _timezoneController;
  late bool _automatedRemindersEnabled;
  bool _isSaving = false;

  static const _planMeta = [
    {'key': 'monthly',      'label': 'MONTHLY',      'duration': '30 days'},
    {'key': 'threeMonths',  'label': '3 MONTHS',     'duration': '90 days'},
    {'key': 'sixMonths',    'label': '6 MONTHS',     'duration': '180 days'},
    {'key': 'yearly',       'label': 'YEARLY',       'duration': '365 days'},
  ];

  @override
  void initState() {
    super.initState();
    _controllers = {};
    for (final meta in _planMeta) {
      final key = meta['key']!;
      final price = widget.gym.planPrices[key] ?? 0.0;
      _controllers[key] = TextEditingController(text: price.toStringAsFixed(0));
    }
    _supportContactController = TextEditingController(
      text: widget.gym.communicationSettings.supportContactNumber,
    );
    _renewalInstructionsController = TextEditingController(
      text: widget.gym.communicationSettings.renewalInstructions,
    );
    _timezoneController = TextEditingController(
      text: widget.gym.communicationSettings.timezone,
    );
    _automatedRemindersEnabled =
        widget.gym.communicationSettings.automatedWhatsappRemindersEnabled;
  }

  @override
  void dispose() {
    for (final ctrl in _controllers.values) { ctrl.dispose(); }
    _supportContactController.dispose();
    _renewalInstructionsController.dispose();
    _timezoneController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);
    try {
      final updated = <String, double>{};
      for (final key in _controllers.keys) {
        updated[key] = double.tryParse(_controllers[key]!.text) ?? 0.0;
      }
      await widget.service.updateGym(widget.gym.id, {
        'planPrices': updated,
        'communicationSettings': CommunicationSettings(
          automatedWhatsappRemindersEnabled: _automatedRemindersEnabled,
          supportContactNumber: _supportContactController.text.trim(),
          renewalInstructions: _renewalInstructionsController.text.trim(),
          timezone: _timezoneController.text.trim().isEmpty
              ? 'Asia/Kolkata'
              : _timezoneController.text.trim(),
        ).toMap(),
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Pricing updated successfully')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 32, 20, 120),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('PRICING PLANS', style: AppTextStyles.headlineLg.copyWith(fontSize: 36)),
          const SizedBox(height: 8),
          Text(
            'Set the fee for each membership plan. Changes apply immediately.',
            style: AppTextStyles.bodyLg.copyWith(color: AppColors.onSurfaceVariant),
          ),
          const SizedBox(height: 32),

          Container(
            decoration: BoxDecoration(border: Border.all(color: AppColors.onSurface)),
            child: Column(
              children: _planMeta.asMap().entries.map((entry) {
                final i = entry.key;
                final meta = entry.value;
                final key = meta['key']!;
                final isLast = i == _planMeta.length - 1;
                return Container(
                  decoration: BoxDecoration(
                    border: isLast ? null : const Border(
                      bottom: BorderSide(color: AppColors.outlineVariant),
                    ),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(meta['label']!, style: AppTextStyles.labelLg.copyWith(letterSpacing: 1.0)),
                            const SizedBox(height: 2),
                            Text(
                              meta['duration']!,
                              style: AppTextStyles.bodyMd.copyWith(color: AppColors.onSurfaceVariant, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(
                        width: 140,
                        child: TextField(
                          controller: _controllers[key],
                          keyboardType: TextInputType.number,
                          textAlign: TextAlign.right,
                          style: AppTextStyles.headlineMd.copyWith(fontSize: 22),
                          decoration: InputDecoration(
                            prefixText: '₹',
                            prefixStyle: AppTextStyles.headlineMd.copyWith(fontSize: 22),
                            border: InputBorder.none,
                            isDense: true,
                            contentPadding: EdgeInsets.zero,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),

          const SizedBox(height: 12),
          Text(
            'Prices shown in Indian Rupees (₹). These are reflected immediately in the Add Member screen.',
            style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceVariant),
          ),
          const SizedBox(height: 40),
          Text('COMMUNICATION SETTINGS', style: AppTextStyles.headlineMd),
          const SizedBox(height: 8),
          Text(
            'Configure automated WhatsApp reminders and renewal support details.',
            style: AppTextStyles.bodyMd.copyWith(
              color: AppColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          SwitchListTile(
            value: _automatedRemindersEnabled,
            contentPadding: EdgeInsets.zero,
            onChanged: (value) =>
                setState(() => _automatedRemindersEnabled = value),
            title: Text(
              'AUTOMATED WHATSAPP REMINDERS',
              style: AppTextStyles.labelMd,
            ),
            subtitle: Text(
              'Send reminders before expiry, on the due date, and after overdue.',
              style: AppTextStyles.bodyMd.copyWith(
                color: AppColors.onSurfaceVariant,
                fontSize: 12,
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _supportContactController,
            decoration: const InputDecoration(
              labelText: 'Support / renewal contact number',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _timezoneController,
            decoration: const InputDecoration(
              labelText: 'Timezone',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _renewalInstructionsController,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Renewal instructions',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 40),

          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isSaving ? null : _save,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.onPrimary,
                elevation: 0,
                shape: const RoundedRectangleBorder(),
                padding: const EdgeInsets.symmetric(vertical: 18),
              ),
              child: _isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : Text(
                      'SAVE PRICING',
                      style: AppTextStyles.labelLg.copyWith(letterSpacing: 1.5),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
