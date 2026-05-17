import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../models/challenge_model.dart';
import '../../models/leaderboard_entry_model.dart';
import '../../models/member_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/firestore_service.dart';

class MemberLeaderboardScreen extends StatelessWidget {
  const MemberLeaderboardScreen({super.key});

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
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (member == null) {
            return const Center(child: Text('No linked member profile found.'));
          }

          return CustomScrollView(
            slivers: [
              SliverAppBar(
                floating: true,
                backgroundColor: AppColors.surface,
                elevation: 0,
                scrolledUnderElevation: 0,
                titleSpacing: 20,
                title: Text('LEADERBOARD', style: AppTextStyles.titleMd),
                bottom: PreferredSize(
                  preferredSize: const Size.fromHeight(1),
                  child: Container(height: 1, color: AppColors.outlineVariant),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 120),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    StreamBuilder<LeaderboardEntryModel?>(
                      stream: service.memberLeaderboardEntryStream(
                        member.gymId,
                        member.id,
                      ),
                      builder: (context, rankSnapshot) {
                        final entry = rankSnapshot.data;
                        return _MyRankCard(entry: entry);
                      },
                    ),
                    const SizedBox(height: 20),
                    StreamBuilder<ChallengeModel?>(
                      stream: service.activeChallengeStream(member.gymId),
                      builder: (context, challengeSnapshot) {
                        final challenge = challengeSnapshot.data;
                        if (challenge == null) {
                          return const SizedBox.shrink();
                        }
                        return StreamBuilder<LeaderboardEntryModel?>(
                          stream: service.memberLeaderboardEntryStream(
                            member.gymId,
                            member.id,
                          ),
                          builder: (context, entrySnapshot) {
                            final progress = service.challengeProgressLabel(
                              challenge,
                              entrySnapshot.data,
                            );
                            return _ChallengeProgressCard(
                              challenge: challenge,
                              progress: progress,
                            );
                          },
                        );
                      },
                    ),
                    const SizedBox(height: 20),
                    StreamBuilder<List<LeaderboardEntryModel>>(
                      stream: service.monthlyLeaderboardStream(
                        member.gymId,
                        limit: 20,
                      ),
                      builder: (context, leaderboardSnapshot) {
                        final rows =
                            leaderboardSnapshot.data ??
                            const <LeaderboardEntryModel>[];
                        if (rows.isEmpty) {
                          return Container(
                            padding: const EdgeInsets.all(20),
                            color: AppColors.surfaceContainerLow,
                            child: Text(
                              'Leaderboard will appear once members start checking in this month.',
                              style: AppTextStyles.bodyMd,
                            ),
                          );
                        }
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('TOP MEMBERS THIS MONTH', style: AppTextStyles.titleMd),
                            const SizedBox(height: 12),
                            Container(
                              decoration: BoxDecoration(
                                border: Border.all(color: AppColors.outlineVariant),
                              ),
                              child: Column(
                                children: rows
                                    .map(
                                      (entry) => _MemberRankRow(
                                        entry: entry,
                                        isCurrentUser: entry.memberId == member.id,
                                      ),
                                    )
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
          );
        },
      ),
    );
  }
}

class _MyRankCard extends StatelessWidget {
  final LeaderboardEntryModel? entry;

  const _MyRankCard({required this.entry});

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
            'YOUR POSITION',
            style: AppTextStyles.caption.copyWith(
              color: AppColors.onPrimary.withValues(alpha: 0.72),
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            entry == null ? 'UNRANKED' : '#${entry!.rank}',
            style: AppTextStyles.display.copyWith(
              color: AppColors.onPrimary,
              fontSize: 42,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            entry == null
                ? 'Check in to enter this month\'s leaderboard.'
                : '${entry!.checkInCount} visits • best streak ${entry!.bestStreakWithinMonth}',
            style: AppTextStyles.bodyMd.copyWith(
              color: AppColors.onPrimary.withValues(alpha: 0.84),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChallengeProgressCard extends StatelessWidget {
  final ChallengeModel challenge;
  final String progress;

  const _ChallengeProgressCard({
    required this.challenge,
    required this.progress,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(border: Border.all(color: AppColors.primary)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('MONTHLY CHALLENGE', style: AppTextStyles.titleMd),
          const SizedBox(height: 8),
          Text(
            challenge.title.toUpperCase(),
            style: AppTextStyles.headlineMd.copyWith(fontSize: 24),
          ),
          const SizedBox(height: 8),
          Text(challenge.description, style: AppTextStyles.bodyMd),
          const SizedBox(height: 12),
          Text(
            progress.toUpperCase(),
            style: AppTextStyles.labelMd.copyWith(color: AppColors.primary),
          ),
        ],
      ),
    );
  }
}

class _MemberRankRow extends StatelessWidget {
  final LeaderboardEntryModel entry;
  final bool isCurrentUser;

  const _MemberRankRow({
    required this.entry,
    required this.isCurrentUser,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: isCurrentUser ? AppColors.surfaceContainerLow : Colors.transparent,
      child: ListTile(
        leading: Container(
          width: 32,
          height: 32,
          color: AppColors.surfaceContainerHigh,
          alignment: Alignment.center,
          child: Text('#${entry.rank}', style: AppTextStyles.labelSm),
        ),
        title: Text(entry.memberName.toUpperCase(), style: AppTextStyles.labelMd),
        subtitle: Text(
          '${entry.checkInCount} visits • streak ${entry.bestStreakWithinMonth}',
        ),
        trailing: isCurrentUser
            ? Text(
                'YOU',
                style: AppTextStyles.labelSm.copyWith(color: AppColors.primary),
              )
            : null,
      ),
    );
  }
}
