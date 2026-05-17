import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../models/member_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/firestore_service.dart';

class MembersListScreen extends StatefulWidget {
  const MembersListScreen({super.key});

  @override
  State<MembersListScreen> createState() => _MembersListScreenState();
}

class _MembersListScreenState extends State<MembersListScreen> {
  final FirestoreService _service = FirestoreService();
  String _searchQuery = '';
  MemberStatus? _filterStatus;

  @override
  Widget build(BuildContext context) {
    final user = context.read<AuthProvider>().user;
    final gymId = user?.gymId ?? '';

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text('GYMFLOW', style: AppTextStyles.titleMd),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: AppColors.onSurface),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () {},
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 32, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('MEMBERS', style: AppTextStyles.headlineLg),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        onChanged: (v) => setState(() => _searchQuery = v),
                        style: AppTextStyles.bodyMd,
                        decoration: InputDecoration(
                          hintText: 'Search members...',
                          hintStyle: AppTextStyles.bodyMd.copyWith(
                            color: AppColors.onSurface.withValues(alpha: 0.3),
                          ),
                          prefixIcon: const Icon(Icons.search, size: 20),
                          border: const OutlineInputBorder(
                            borderRadius: BorderRadius.zero,
                          ),
                          enabledBorder: const OutlineInputBorder(
                            borderRadius: BorderRadius.zero,
                            borderSide: BorderSide(
                              color: AppColors.outlineVariant,
                            ),
                          ),
                          focusedBorder: const OutlineInputBorder(
                            borderRadius: BorderRadius.zero,
                            borderSide: BorderSide(color: AppColors.primary),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 14,
                          ),
                          filled: true,
                          fillColor: AppColors.surfaceContainerLow,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _FilterButton(
                      label: 'ALL',
                      active: _filterStatus == null,
                      onTap: () => setState(() => _filterStatus = null),
                    ),
                    const SizedBox(width: 4),
                    _FilterButton(
                      label: 'ACTIVE',
                      active: _filterStatus == MemberStatus.active,
                      onTap: () =>
                          setState(() => _filterStatus = MemberStatus.active),
                    ),
                    const SizedBox(width: 4),
                    _FilterButton(
                      label: 'EXPIRED',
                      active: _filterStatus == MemberStatus.expired,
                      onTap: () =>
                          setState(() => _filterStatus = MemberStatus.expired),
                    ),
                    const SizedBox(width: 4),
                    _FilterButton(
                      label: 'PENDING',
                      active: _filterStatus == MemberStatus.pending,
                      onTap: () =>
                          setState(() => _filterStatus = MemberStatus.pending),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<List<MemberModel>>(
              stream: gymId.isNotEmpty
                  ? _service.membersStream(gymId)
                  : const Stream.empty(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  );
                }

                var members = snapshot.data ?? [];
                if (_filterStatus != null) {
                  members = members
                      .where((m) => m.status == _filterStatus)
                      .toList();
                }
                if (_searchQuery.isNotEmpty) {
                  members = members
                      .where(
                        (m) =>
                            m.name.toLowerCase().contains(
                              _searchQuery.toLowerCase(),
                            ) ||
                            m.phone.contains(_searchQuery),
                      )
                      .toList();
                }

                if (members.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.group_outlined,
                          size: 48,
                          color: AppColors.onSurfaceVariant,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'NO MEMBERS FOUND',
                          style: AppTextStyles.labelLg.copyWith(
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: members.length,
                  separatorBuilder: (context, index) =>
                      const Divider(height: 1, color: AppColors.outlineVariant),
                  itemBuilder: (context, i) {
                    final member = members[i];
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(vertical: 8),
                      leading: Container(
                        width: 52,
                        height: 52,
                        color: AppColors.surfaceContainerHigh,
                        child: Center(
                          child: Text(
                            member.initials,
                            style: AppTextStyles.titleMd,
                          ),
                        ),
                      ),
                      title: Text(
                        member.name.toUpperCase(),
                        style: AppTextStyles.titleMd.copyWith(fontSize: 15),
                      ),
                      subtitle: Text(
                        member.planLabel,
                        style: AppTextStyles.bodyMd.copyWith(
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                      trailing: Container(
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
                      onTap: () => context.push('/owner/members/${member.id}'),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/owner/members/add'),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        shape: const RoundedRectangleBorder(),
        elevation: 2,
        icon: const Icon(Icons.person_add_outlined),
        label: Text(
          'ADD MEMBER',
          style: AppTextStyles.labelMd.copyWith(color: AppColors.onPrimary),
        ),
      ),
    );
  }
}

class _FilterButton extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _FilterButton({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
        color: active ? AppColors.primary : AppColors.surfaceContainerLow,
        child: Text(
          label,
          style: AppTextStyles.labelSm.copyWith(
            color: active ? AppColors.onPrimary : AppColors.onSurfaceVariant,
            fontSize: 9,
          ),
        ),
      ),
    );
  }
}
