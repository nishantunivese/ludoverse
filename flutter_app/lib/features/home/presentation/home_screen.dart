import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/domain/auth_provider.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(gradient: AppColors.bgGradient),
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(context, auth),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildBanner(),
                      const SizedBox(height: 28),
                      const Text('Choose Game Mode', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
                      const SizedBox(height: 16),
                      _buildGameModeGrid(),
                      const SizedBox(height: 28),
                      _buildQuickStats(auth),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, AuthState auth) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 16, 8),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(gradient: AppColors.primaryGradient, borderRadius: BorderRadius.circular(14)),
            child: const Icon(Icons.casino_rounded, color: Colors.white, size: 24),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('LudoVerse', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.textPrimary)),
              Text('Hello, ${auth.displayName ?? "Player"}!', style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
            ],
          ),
          const Spacer(),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(color: AppColors.secondary.withOpacity(0.15), borderRadius: BorderRadius.circular(10), border: Border.all(color: AppColors.secondary.withOpacity(0.4))),
                child: const Row(children: [
                  Icon(Icons.monetization_on, color: AppColors.secondary, size: 16),
                  SizedBox(width: 4),
                  Text('1500', style: TextStyle(color: AppColors.secondary, fontWeight: FontWeight.w700, fontSize: 13)),
                ]),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () => context.go('/profile'),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.primary.withOpacity(0.4))),
                  child: const Icon(Icons.person, color: AppColors.primaryLight, size: 22),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBanner() {
    return Container(
      height: 130,
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [AppColors.primary.withOpacity(0.85), AppColors.accent.withOpacity(0.6)], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: AppColors.primary.withOpacity(0.3), blurRadius: 20, offset: const Offset(0, 8))],
      ),
      child: Stack(
        children: [
          Positioned(right: -20, bottom: -20, child: Icon(Icons.casino_rounded, size: 150, color: Colors.white.withOpacity(0.08))),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text('🎲 Daily Tournament', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900)),
                const SizedBox(height: 6),
                const Text('Play & Climb the Global Leaderboard!', style: TextStyle(color: Colors.white70, fontSize: 13)),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(color: AppColors.secondary, borderRadius: BorderRadius.circular(20)),
                  child: const Text('Active Now', style: TextStyle(color: Colors.black, fontWeight: FontWeight.w800, fontSize: 12)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGameModeGrid() {
    final modes = [
      const _GameMode('1 vs 1', '⚔️', 'Quick battle against one opponent', AppColors.redPlayer, 'one_vs_one'),
      const _GameMode('2 vs 2', '👥', 'Team up! Red+Yellow vs Blue+Green', AppColors.bluePlayer, 'two_vs_two'),
      const _GameMode('vs Computer', '🤖', 'Challenge the AI - Easy, Medium, Hard', AppColors.greenPlayer, 'vs_computer'),
      const _GameMode('With Friends', '🎮', 'Create private room, invite friends', AppColors.yellowPlayer, 'with_friends'),
      const _GameMode('Online', '🌐', 'Random matchmaking worldwide', AppColors.primary, 'online'),
      const _GameMode('Classic 4P', '🎲', 'All four players, free-for-all', AppColors.accent, 'classic'),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, childAspectRatio: 1.5, crossAxisSpacing: 12, mainAxisSpacing: 12),
      itemCount: modes.length,
      itemBuilder: (ctx, i) => _GameModeCard(mode: modes[i]),
    );
  }

  Widget _buildQuickStats(AuthState auth) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppColors.primary.withOpacity(0.2))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Your Stats', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _StatItem(label: 'Games', value: '${auth.totalGames}', icon: Icons.sports_esports, color: AppColors.primary),
              _StatItem(label: 'Wins', value: '${auth.totalWins}', icon: Icons.emoji_events, color: AppColors.secondary),
              _StatItem(label: 'Win %', value: '${auth.winRate}%', icon: Icons.trending_up, color: AppColors.success),
              _StatItem(label: 'Rank', value: auth.totalWins > 5 ? '#12' : '#—', icon: Icons.leaderboard, color: AppColors.accent),
            ],
          ),
        ],
      ),
    );
  }
}

class _GameMode {
  final String title, emoji, subtitle, mode;
  final Color color;
  const _GameMode(this.title, this.emoji, this.subtitle, this.color, this.mode);
}

class _GameModeCard extends StatelessWidget {
  final _GameMode mode;
  const _GameModeCard({required this.mode});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.go('/game-setup?mode=${mode.mode}'),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: mode.color.withOpacity(0.45), width: 1.5),
          boxShadow: [BoxShadow(color: mode.color.withOpacity(0.1), blurRadius: 12)],
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(mode.emoji, style: const TextStyle(fontSize: 24)),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(mode.title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
                  Text(mode.subtitle, style: const TextStyle(fontSize: 10, color: AppColors.textMuted), maxLines: 1, overflow: TextOverflow.ellipsis),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final String label, value;
  final IconData icon;
  final Color color;
  const _StatItem({required this.label, required this.value, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(color: color.withOpacity(0.15), borderRadius: BorderRadius.circular(12)),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(height: 8),
        Text(value, style: TextStyle(color: color, fontSize: 16, fontWeight: FontWeight.w800)),
        Text(label, style: const TextStyle(color: AppColors.textMuted, fontSize: 11)),
      ],
    );
  }
}
