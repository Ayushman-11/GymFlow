import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_theme.dart';

class OwnerShell extends StatelessWidget {
  final Widget child;

  const OwnerShell({super.key, required this.child});

  int _getSelectedIndex(BuildContext context) {
    final location = GoRouterState.of(context).matchedLocation;
    if (location.startsWith('/owner/members')) return 1;
    if (location.startsWith('/owner/attendance')) return 2;
    if (location.startsWith('/owner/challenges')) return 3;
    if (location.startsWith('/owner/payments')) return 4;
    if (location.startsWith('/owner/profile')) return 5;
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final selectedIndex = _getSelectedIndex(context);
    return Scaffold(
      backgroundColor: AppColors.surfaceContainerLow,
      body: child,
      bottomNavigationBar: _OwnerBottomNav(
        selectedIndex: selectedIndex,
        onTap: (i) {
          switch (i) {
            case 0:
              context.go('/owner');
              break;
            case 1:
              context.go('/owner/members');
              break;
            case 2:
              context.go('/owner/attendance');
              break;
            case 3:
              context.go('/owner/challenges');
              break;
            case 4:
              context.go('/owner/payments');
              break;
            case 5:
              context.go('/owner/profile');
              break;
          }
        },
      ),
    );
  }
}

class _OwnerBottomNav extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onTap;

  const _OwnerBottomNav({required this.selectedIndex, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final items = [
      const _NavItem(
        icon: Icons.dashboard_outlined,
        activeIcon: Icons.dashboard,
        label: 'INDEX',
      ),
      const _NavItem(
        icon: Icons.group_outlined,
        activeIcon: Icons.group,
        label: 'USERS',
      ),
      const _NavItem(
        icon: Icons.qr_code_scanner_outlined,
        activeIcon: Icons.qr_code_scanner,
        label: 'ATTEND',
      ),
      const _NavItem(
        icon: Icons.emoji_events_outlined,
        activeIcon: Icons.emoji_events,
        label: 'RANK',
      ),
      const _NavItem(
        icon: Icons.payments_outlined,
        activeIcon: Icons.payments,
        label: 'LEDGER',
      ),
      const _NavItem(
        icon: Icons.person_outlined,
        activeIcon: Icons.person,
        label: 'ACCOUNT',
      ),
    ];

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.onSurface, width: 1)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: items.asMap().entries.map((entry) {
              final i = entry.key;
              final item = entry.value;
              final isActive = selectedIndex == i;
              return GestureDetector(
                onTap: () => onTap(i),
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isActive ? item.activeIcon : item.icon,
                        color: isActive
                            ? AppColors.primary
                            : AppColors.onSurfaceVariant,
                        size: 22,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        item.label,
                        style: AppTextStyles.labelSm.copyWith(
                          color: isActive
                              ? AppColors.primary
                              : AppColors.onSurfaceVariant,
                          letterSpacing: 1.5,
                          fontSize: 9,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ),
    );
  }
}

class _NavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });
}
