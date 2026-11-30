import 'package:flutter/material.dart';
import '../domain/ludo_game_engine.dart';
import '../../../core/theme/app_theme.dart';

class PlayerPanelRow extends StatelessWidget {
  final List<LudoPlayer> players;
  final int currentIndex;
  final bool isTop;

  const PlayerPanelRow({super.key, required this.players, required this.currentIndex, required this.isTop});

  @override
  Widget build(BuildContext context) {
    final indices = isTop ? [0, 1] : [2, 3];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      child: Row(
        children: indices.map((i) {
          if (i >= players.length) return const Expanded(child: SizedBox());
          return Expanded(child: _PlayerPanel(player: players[i], isActive: i == currentIndex));
        }).toList(),
      ),
    );
  }
}

class _PlayerPanel extends StatelessWidget {
  final LudoPlayer player;
  final bool isActive;

  const _PlayerPanel({required this.player, required this.isActive});

  @override
  Widget build(BuildContext context) {
    final color = _playerColor(player.color);
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 4),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: isActive ? color.withOpacity(0.18) : AppTheme.royalBlueMid,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isActive ? color : AppTheme.gold.withOpacity(0.3),
          width: isActive ? 1.5 : 1.0,
        ),
      ),
      child: Row(
        children: [
          Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              player.name,
              style: TextStyle(
                color: isActive ? color : AppTheme.offWhite,
                fontSize: 12,
                fontWeight: isActive ? FontWeight.w700 : FontWeight.w400,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Row(
            children: List.generate(4, (i) {
              if (i >= player.tokens.length) return const SizedBox();
              final token = player.tokens[i];
              return Padding(
                padding: const EdgeInsets.only(left: 2),
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: token.isFinished
                        ? color
                        : token.isActive
                            ? color.withOpacity(0.6)
                            : Colors.grey.shade700,
                    border: Border.all(color: Colors.white.withOpacity(0.3), width: 0.5),
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Color _playerColor(PlayerColor c) => {
        PlayerColor.red: AppTheme.tokenRed,
        PlayerColor.blue: AppTheme.tokenBlue,
        PlayerColor.green: AppTheme.tokenGreen,
        PlayerColor.yellow: AppTheme.tokenYellow,
      }[c]!;
}
