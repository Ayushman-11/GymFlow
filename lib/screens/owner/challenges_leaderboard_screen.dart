import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../models/challenge_model.dart';
import '../../models/leaderboard_entry_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/firestore_service.dart';

class ChallengesLeaderboardScreen extends StatelessWidget {
  const ChallengesLeaderboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final gymId = auth.user?.gymId ?? '';
    final userId = auth.user?.uid ?? '';
    final service = FirestoreService();

    if (gymId.isEmpty) {
      return const Scaffold(body: Center(child: Text('No gym found.')));
    }

    final monthKey = service.monthKeyFor(DateTime.now());

    return Scaffold(
      backgroundColor: AppColors.surface,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showCreateChallengeSheet(
          context,
          service: service,
          gymId: gymId,
          userId: userId,
        ),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        label: const Text('NEW CHALLENGE'),
        icon: const Icon(Icons.emoji_events_outlined),
      ),
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            floating: true,
            backgroundColor: AppColors.surface,
            elevation: 0,
            scrolledUnderElevation: 0,
            titleSpacing: 20,
            title: Text('CHALLENGES', style: AppTextStyles.titleMd),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(1),
              child: Container(height: 1, color: AppColors.outlineVariant),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 120),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                Text(
                  monthKey.toUpperCase(),
                  style: AppTextStyles.caption.copyWith(letterSpacing: 2.4),
                ),
                const SizedBox(height: 8),
                Text(
                  'LEADERBOARD & MONTHLY CHALLENGE',
                  style: AppTextStyles.headlineMd.copyWith(fontSize: 28),
                ),
                const SizedBox(height: 20),
                StreamBuilder<ChallengeModel?>(
                  stream: service.activeChallengeStream(gymId),
                  builder: (context, snapshot) {
                    final challenge = snapshot.data;
                    if (challenge == null) {
                      return Container(
                        padding: const EdgeInsets.all(20),
                        color: AppColors.surfaceContainerLow,
                        child: Text(
                          'No active monthly challenge yet. Create one to drive attendance.',
                          style: AppTextStyles.bodyMd,
                        ),
                      );
                    }
                    return _ChallengeCard(
                      challenge: challenge,
                      subtitle: 'Active this month',
                    );
                  },
                ),
                const SizedBox(height: 24),
                StreamBuilder<List<LeaderboardEntryModel>>(
                  stream: service.monthlyLeaderboardStream(gymId, limit: 20),
                  builder: (context, snapshot) {
                    final rows = snapshot.data ?? const <LeaderboardEntryModel>[];
                    if (rows.isEmpty) {
                      return Container(
                        padding: const EdgeInsets.all(20),
                        color: AppColors.surfaceContainerLow,
                        child: Text(
                          'Leaderboard will appear after members check in.',
                          style: AppTextStyles.bodyMd,
                        ),
                      );
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('CURRENT STANDINGS', style: AppTextStyles.titleMd),
                        const SizedBox(height: 12),
                        Container(
                          decoration: BoxDecoration(
                            border: Border.all(color: AppColors.outlineVariant),
                          ),
                          child: Column(
                            children: rows
                                .map((entry) => _LeaderboardRow(entry: entry))
                                .toList(),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showCreateChallengeSheet(
    BuildContext context, {
    required FirestoreService service,
    required String gymId,
    required String userId,
  }) async {
    final formKey = GlobalKey<FormState>();
    var selectedType = ChallengeTemplateType.hitTargetCheckIns;
    final targetController = TextEditingController(text: '12');
    final titleController = TextEditingController();
    final rewardController = TextEditingController();

    String descriptionFor(ChallengeTemplateType type, int target) {
      switch (type) {
        case ChallengeTemplateType.mostCheckIns:
          return 'Highest total gym check-ins wins the month.';
        case ChallengeTemplateType.hitTargetCheckIns:
          return 'Hit $target check-ins this month to complete the challenge.';
        case ChallengeTemplateType.longestStreak:
          return 'Build a streak of $target consecutive check-in days this month.';
      }
    }

    String titleFor(ChallengeTemplateType type, int target) {
      switch (type) {
        case ChallengeTemplateType.mostCheckIns:
          return 'Most Check-ins This Month';
        case ChallengeTemplateType.hitTargetCheckIns:
          return 'Hit $target Check-ins';
        case ChallengeTemplateType.longestStreak:
          return 'Reach a $target-Day Streak';
      }
    }

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      showDragHandle: true,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (sheetContext, setState) {
            final target = int.tryParse(targetController.text) ?? 0;
            titleController.text = titleController.text.isEmpty
                ? titleFor(selectedType, target)
                : titleController.text;
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                12,
                20,
                MediaQuery.of(sheetContext).viewInsets.bottom + 24,
              ),
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('CREATE CHALLENGE', style: AppTextStyles.titleMd),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<ChallengeTemplateType>(
                      value: selectedType,
                      items: ChallengeTemplateType.values
                          .map(
                            (type) => DropdownMenuItem(
                              value: type,
                              child: Text(_templateLabel(type)),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        if (value == null) return;
                        setState(() {
                          selectedType = value;
                          titleController.text =
                              titleFor(value, int.tryParse(targetController.text) ?? 0);
                        });
                      },
                      decoration: const InputDecoration(labelText: 'Template'),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: targetController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Target'),
                      validator: (value) {
                        final parsed = int.tryParse(value ?? '');
                        if (parsed == null || parsed <= 0) {
                          return 'Enter a valid target';
                        }
                        return null;
                      },
                      onChanged: (_) => setState(() {
                        titleController.text = titleFor(
                          selectedType,
                          int.tryParse(targetController.text) ?? 0,
                        );
                      }),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: titleController,
                      decoration: const InputDecoration(labelText: 'Title'),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                              ? 'Title is required'
                              : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: rewardController,
                      decoration: const InputDecoration(
                        labelText: 'Reward text',
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      descriptionFor(selectedType, target),
                      style: AppTextStyles.bodyMd.copyWith(
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () async {
                          if (!formKey.currentState!.validate()) return;
                          final target = int.parse(targetController.text);
                          await service.saveMonthlyChallenge(
                            gymId: gymId,
                            createdBy: userId,
                            type: selectedType,
                            targetValue: target,
                            title: titleController.text.trim(),
                            description: descriptionFor(selectedType, target),
                            rewardText: rewardController.text.trim(),
                          );
                          if (sheetContext.mounted) {
                            Navigator.of(sheetContext).pop();
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: AppColors.onPrimary,
                          shape: const RoundedRectangleBorder(),
                        ),
                        child: const Text('SAVE CHALLENGE'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  static String _templateLabel(ChallengeTemplateType type) {
    switch (type) {
      case ChallengeTemplateType.mostCheckIns:
        return 'Most Check-ins This Month';
      case ChallengeTemplateType.hitTargetCheckIns:
        return 'Hit N Check-ins This Month';
      case ChallengeTemplateType.longestStreak:
        return 'Longest Streak This Month';
    }
  }
}

class _ChallengeCard extends StatelessWidget {
  final ChallengeModel challenge;
  final String subtitle;

  const _ChallengeCard({required this.challenge, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      color: AppColors.primary,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            subtitle.toUpperCase(),
            style: AppTextStyles.caption.copyWith(
              color: AppColors.onPrimary.withValues(alpha: 0.7),
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            challenge.title.toUpperCase(),
            style: AppTextStyles.headlineMd.copyWith(
              color: AppColors.onPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            challenge.description,
            style: AppTextStyles.bodyMd.copyWith(
              color: AppColors.onPrimary.withValues(alpha: 0.82),
            ),
          ),
          if (challenge.rewardText.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              'Reward: ${challenge.rewardText}',
              style: AppTextStyles.labelMd.copyWith(
                color: AppColors.onPrimary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _LeaderboardRow extends StatelessWidget {
  final LeaderboardEntryModel entry;

  const _LeaderboardRow({required this.entry});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Container(
        width: 32,
        height: 32,
        color: AppColors.surfaceContainerHigh,
        alignment: Alignment.center,
        child: Text('#${entry.rank}', style: AppTextStyles.labelSm),
      ),
      title: Text(entry.memberName.toUpperCase(), style: AppTextStyles.labelMd),
      subtitle: Text(
        '${entry.checkInCount} visits • best streak ${entry.bestStreakWithinMonth}',
      ),
    );
  }
}
