import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';

class GameSetupScreen extends ConsumerWidget {
  final String mode;
  const GameSetupScreen({super.key, required this.mode});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(gradient: AppColors.bgGradient),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    IconButton(icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary), onPressed: () => context.go('/home')),
                    Text(_modeTitle, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
                  ],
                ),
                const SizedBox(height: 32),
                Expanded(
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_modeEmoji, style: const TextStyle(fontSize: 72)),
                        const SizedBox(height: 20),
                        Text(_modeTitle, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: AppColors.textPrimary)),
                        const SizedBox(height: 10),
                        Text(_modeDesc, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textSecondary, fontSize: 15)),
                        const SizedBox(height: 48),
                        if (mode == 'vs_computer') ...[
                          const Text('Select Difficulty', style: TextStyle(color: AppColors.textPrimary, fontSize: 16, fontWeight: FontWeight.w600)),
                          const SizedBox(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _DifficultyChip(label: 'Easy', color: AppColors.success, onTap: () => _startGame(context, {'mode': mode, 'difficulty': 'easy'})),
                              const SizedBox(width: 12),
                              _DifficultyChip(label: 'Medium', color: AppColors.secondary, onTap: () => _startGame(context, {'mode': mode, 'difficulty': 'medium'})),
                              const SizedBox(width: 12),
                              _DifficultyChip(label: 'Hard', color: AppColors.danger, onTap: () => _startGame(context, {'mode': mode, 'difficulty': 'hard'})),
                            ],
                          ),
                        ] else if (mode == 'with_friends') ...[
                          SizedBox(
                            width: double.infinity,
                            height: 54,
                            child: ElevatedButton.icon(
                              icon: const Icon(Icons.add_circle_outline),
                              label: const Text('CREATE / JOIN ROOM'),
                              onPressed: () => context.go('/room'),
                            ),
                          ),
                        ] else if (mode == 'online') ...[
                          SizedBox(
                            width: double.infinity,
                            height: 54,
                            child: ElevatedButton.icon(
                              icon: const Icon(Icons.search),
                              label: const Text('FIND MATCH'),
                              onPressed: () => context.go('/matchmaking'),
                            ),
                          ),
                        ] else ...[
                          SizedBox(
                            width: double.infinity,
                            height: 54,
                            child: ElevatedButton(
                              onPressed: () => _startGame(context, {'mode': mode}),
                              child: const Text('START GAME'),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _startGame(BuildContext context, Map<String, dynamic> config) {
    context.go('/game', extra: config);
  }

  String get _modeTitle => {
        'one_vs_one': '1 vs 1',
        'two_vs_two': '2 vs 2 Teams',
        'vs_computer': 'vs Computer',
        'with_friends': 'With Friends',
        'online': 'Online',
        'classic': 'Classic 4P',
      }[mode] ??
      'Play';

  String get _modeEmoji => {
        'one_vs_one': '⚔️',
        'two_vs_two': '👥',
        'vs_computer': '🤖',
        'with_friends': '🎮',
        'online': '🌐',
        'classic': '🎲',
      }[mode] ??
      '🎲';

  String get _modeDesc => {
        'one_vs_one': 'Head-to-head battle. First to get all tokens home wins.',
        'two_vs_two': 'Team 1 (Red + Yellow) vs Team 2 (Blue + Green). Work together!',
        'vs_computer': 'Challenge our AI. Choose Easy, Medium, or Hard.',
        'with_friends': 'Create a private room and invite your friends.',
        'online': 'Get matched with players worldwide in real-time.',
        'classic': 'All 4 players. Classic Ludo experience.',
      }[mode] ??
      '';
}

class _DifficultyChip extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _DifficultyChip({required this.label, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: BoxDecoration(
          color: color.withOpacity(0.15),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color, width: 1.5),
        ),
        child: Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 14)),
      ),
    );
  }
}
