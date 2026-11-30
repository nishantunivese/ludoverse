import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ludoverse/core/theme/app_theme.dart';
import 'package:ludoverse/core/widgets/royal_ludo_background.dart';
import 'package:ludoverse/features/auth/domain/auth_provider.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    final size = MediaQuery.of(context).size;

    return Scaffold(
      body: RoyalLudoBackground(
        child: SafeArea(
          child: Column(
            children: [
              // ── Top Bar ──────────────────────────────────────────
              _TopBar(user: auth),
              // ── Crown Logo ───────────────────────────────────────
              const SizedBox(height: 8),
              const LudoVerseCrownLogo(size: 0.9),
              const SizedBox(height: 10),
              // ── Main Buttons (3-col: ONLINE, TEAM UP, FRIENDS) ───
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    _BigModeButton(
                      icon: Icons.wifi_rounded,
                      label: 'ONLINE',
                      players: '148,695',
                      badge: 'PLAY NOW',
                      badgeColor: const Color(0xFFE53935),
                      onTap: () => context.push('/matchmaking'),
                    ),
                    const SizedBox(width: 8),
                    _BigModeButton(
                      icon: Icons.group_rounded,
                      label: 'TEAM UP',
                      players: '2,648',
                      onTap: () => context.push('/game-setup', extra: {'mode': 'team'}),
                    ),
                    const SizedBox(width: 8),
                    _BigModeButton(
                      icon: Icons.favorite_rounded,
                      label: 'FRIENDS',
                      players: '14,468',
                      iconColor: const Color(0xFFE91E63),
                      onTap: () => context.push('/room'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              // ── Secondary Buttons (COMPUTER, PASS N PLAY) ────────
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    _SmallModeButton(
                      leftIcon: Icons.person_rounded,
                      rightIcon: Icons.computer_rounded,
                      label: 'COMPUTER',
                      onTap: () => context.push('/game-setup', extra: {'mode': 'computer'}),
                    ),
                    const SizedBox(width: 10),
                    _SmallModeButton(
                      leftIcon: Icons.person_rounded,
                      rightIcon: Icons.person_outline_rounded,
                      label: 'PASS N PLAY',
                      onTap: () => context.push('/game-setup', extra: {'mode': 'local'}),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              // ── Tournament Banner ────────────────────────────────
              _TournamentBanner(),
              const Spacer(),
              // ── Bottom Nav ───────────────────────────────────────
              _BottomNav(onProfile: () => context.push('/profile')),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Top Bar ──────────────────────────────────────────────────────────────────
class _TopBar extends StatelessWidget {
  final dynamic user;
  const _TopBar({this.user});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Row(
        children: [
          // Avatar
          GestureDetector(
            onTap: () => context.push('/profile'),
            child: Container(
              width: 42, height: 42,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: AppTheme.gold, width: 2),
                color: AppTheme.royalBlueLight,
              ),
              child: const Icon(Icons.person_rounded, color: AppTheme.gold, size: 24),
            ),
          ),
          const SizedBox(width: 8),
          // Settings & mail
          GestureDetector(
            onTap: () {},
            child: const Icon(Icons.settings_rounded, color: AppTheme.offWhite, size: 22),
          ),
          const SizedBox(width: 8),
          const Icon(Icons.mail_outline_rounded, color: AppTheme.offWhite, size: 22),
          const Spacer(),
          // Coins
          _CurrencyChip(icon: Icons.circle, iconColor: const Color(0xFF4CAF50), value: '50', onAdd: () {}),
          const SizedBox(width: 8),
          _CurrencyChip(icon: Icons.circle, iconColor: AppTheme.gold, value: '2,250', onAdd: () {}),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: AppTheme.royalBlueLight,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppTheme.gold, width: 1),
            ),
            child: const Icon(Icons.shopping_cart_outlined, color: AppTheme.gold, size: 18),
          ),
        ],
      ),
    );
  }
}

class _CurrencyChip extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String value;
  final VoidCallback onAdd;
  const _CurrencyChip({required this.icon, required this.iconColor, required this.value, required this.onAdd});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppTheme.royalBlueLight,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.gold, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: iconColor, size: 14),
          const SizedBox(width: 4),
          Text(value, style: const TextStyle(color: AppTheme.white, fontSize: 12, fontWeight: FontWeight.w700)),
          const SizedBox(width: 4),
          GestureDetector(
            onTap: onAdd,
            child: const Icon(Icons.add_circle_rounded, color: AppTheme.gold, size: 16),
          ),
        ],
      ),
    );
  }
}

// ── Big Mode Button (ONLINE / TEAM UP / FRIENDS) ─────────────────────────────
class _BigModeButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final String players;
  final String? badge;
  final Color? badgeColor;
  final Color? iconColor;
  final VoidCallback onTap;

  const _BigModeButton({
    required this.icon,
    required this.label,
    required this.players,
    required this.onTap,
    this.badge,
    this.badgeColor,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 100,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft, end: Alignment.bottomRight,
              colors: [Color(0xFF1A3F8F), Color(0xFF0A2560)],
            ),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppTheme.gold, width: 2),
            boxShadow: [
              BoxShadow(color: AppTheme.gold.withOpacity(0.2), blurRadius: 10, spreadRadius: 1),
            ],
          ),
          child: Stack(
            children: [
              Positioned.fill(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(icon, color: iconColor ?? AppTheme.gold, size: 28),
                    const SizedBox(height: 4),
                    Text(label, style: const TextStyle(color: AppTheme.gold, fontSize: 12, fontWeight: FontWeight.w900, letterSpacing: 0.5)),
                    const SizedBox(height: 2),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(width: 6, height: 6, decoration: const BoxDecoration(color: AppTheme.successGreen, shape: BoxShape.circle)),
                        const SizedBox(width: 3),
                        Text('Players: $players', style: const TextStyle(color: AppTheme.successGreen, fontSize: 8, fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ],
                ),
              ),
              if (badge != null)
                Positioned(
                  top: 0, left: 0, right: 0,
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    decoration: BoxDecoration(
                      color: badgeColor ?? AppTheme.gold,
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                    ),
                    child: Text(
                      badge!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Small Mode Button (COMPUTER / PASS N PLAY) ───────────────────────────────
class _SmallModeButton extends StatelessWidget {
  final IconData leftIcon;
  final IconData rightIcon;
  final String label;
  final VoidCallback onTap;

  const _SmallModeButton({
    required this.leftIcon, required this.rightIcon,
    required this.label, required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 70,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft, end: Alignment.bottomRight,
              colors: [Color(0xFF1A3F8F), Color(0xFF0A2560)],
            ),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppTheme.gold, width: 2),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(leftIcon, color: AppTheme.gold, size: 20),
                  const Text('  VS  ', style: TextStyle(color: AppTheme.offWhite, fontSize: 10, fontWeight: FontWeight.w700)),
                  Icon(rightIcon, color: AppTheme.gold, size: 20),
                ],
              ),
              const SizedBox(height: 4),
              Text(label, style: const TextStyle(color: AppTheme.gold, fontSize: 11, fontWeight: FontWeight.w900)),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Tournament Banner ─────────────────────────────────────────────────────────
class _TournamentBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          // Left icon
          Container(
            width: 48, height: 48,
            decoration: BoxDecoration(
              color: AppTheme.royalBlueLight,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppTheme.gold, width: 1.5),
            ),
            child: const Icon(Icons.casino_rounded, color: AppTheme.gold, size: 28),
          ),
          const SizedBox(width: 10),
          // Tournament button
          Expanded(
            child: GestureDetector(
              onTap: () {},
              child: Container(
                height: 48,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFB8860B), Color(0xFFFFD700), Color(0xFFB8860B)],
                  ),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [BoxShadow(color: AppTheme.gold.withOpacity(0.4), blurRadius: 10, spreadRadius: 2)],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: const [
                    Icon(Icons.emoji_events_rounded, color: AppTheme.royalBlue, size: 22),
                    SizedBox(width: 6),
                    Text('TOURNAMENT', style: TextStyle(color: AppTheme.royalBlue, fontSize: 16, fontWeight: FontWeight.w900, letterSpacing: 2)),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          // Right icon
          Container(
            width: 48, height: 48,
            decoration: BoxDecoration(
              color: AppTheme.royalBlueLight,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppTheme.gold, width: 1.5),
            ),
            child: const Icon(Icons.card_giftcard_rounded, color: AppTheme.gold, size: 28),
          ),
        ],
      ),
    );
  }
}

// ── Bottom Navigation Bar ─────────────────────────────────────────────────────
class _BottomNav extends StatelessWidget {
  final VoidCallback onProfile;
  const _BottomNav({required this.onProfile});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.royalBlueMid,
        border: const Border(top: BorderSide(color: AppTheme.gold, width: 1.5)),
      ),
      child: Row(
        children: [
          _NavItem(icon: Icons.home_rounded, label: 'HOME', selected: true, onTap: () {}),
          _NavItem(icon: Icons.event_rounded, label: 'EVENT', onTap: () {}),
          _NavItem(icon: Icons.mic_rounded, label: 'ADDA', badge: 'NEW', onTap: () {}),
          _NavItem(icon: Icons.inventory_2_rounded, label: 'INVENTORY', onTap: () {}),
          _NavItem(icon: Icons.chat_bubble_rounded, label: 'SOCIAL', onTap: onProfile),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final String? badge;
  final VoidCallback onTap;

  const _NavItem({required this.icon, required this.label, required this.onTap, this.selected = false, this.badge});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            border: selected ? const Border(top: BorderSide(color: AppTheme.gold, width: 3)) : null,
          ),
          child: Stack(
            alignment: Alignment.topCenter,
            children: [
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, color: selected ? AppTheme.gold : AppTheme.offWhite, size: 22),
                  const SizedBox(height: 2),
                  Text(
                    label,
                    style: TextStyle(
                      color: selected ? AppTheme.gold : AppTheme.offWhite,
                      fontSize: 9, fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              if (badge != null)
                Positioned(
                  right: 4, top: 0,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                    decoration: BoxDecoration(
                      color: AppTheme.errorRed,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(badge!, style: const TextStyle(color: Colors.white, fontSize: 7, fontWeight: FontWeight.w900)),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
