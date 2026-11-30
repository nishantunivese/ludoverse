import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:ludoverse/core/theme/app_theme.dart';
import 'package:ludoverse/core/widgets/royal_ludo_background.dart';

class GameSetupScreen extends StatefulWidget {
  final Map<String, dynamic>? extra;
  const GameSetupScreen({super.key, this.extra});

  @override
  State<GameSetupScreen> createState() => _GameSetupScreenState();
}

class _GameSetupScreenState extends State<GameSetupScreen> {
  String _selectedGame = 'classic';
  int _selectedToken = 0;

  final List<_TokenOption> _tokens = [
    _TokenOption(color: AppTheme.tokenBlue, icon: Icons.location_on_rounded),
    _TokenOption(color: Colors.cyan, icon: Icons.shield_rounded),
    _TokenOption(color: Colors.amber, icon: Icons.star_rounded),
    _TokenOption(color: Colors.purple, icon: Icons.diamond_rounded),
    _TokenOption(color: Colors.teal, icon: Icons.person_rounded),
  ];

  final List<TextEditingController> _nameControllers = List.generate(
    4,
    (i) => TextEditingController(text: 'Player ${i + 1}'),
  );

  bool _friendlyKill = false;

  bool get _isTeamMode => widget.extra?['mode'] == 'team';

  @override
  void dispose() {
    for (var c in _nameControllers) {
      c.dispose();
    }
    super.dispose();
  }

  void _startGame() {
    context.push('/game', extra: {
      'mode': widget.extra?['mode'] ?? 'classic',
      'gameType': _selectedGame,
      'players': _nameControllers.map((c) => c.text.trim()).toList(),
      'friendlyKill': _friendlyKill,
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: RoyalLudoBackground(
        child: SafeArea(
          child: Column(
            children: [
              // ── App Bar ─────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => context.pop(),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppTheme.royalBlueLight,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppTheme.gold, width: 1.5),
                        ),
                        child: const Icon(Icons.arrow_back_rounded, color: AppTheme.gold, size: 20),
                      ),
                    ),
                  ],
                ),
              ),

              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: _isTeamMode ? _buildTeamMode() : _buildNormalMode(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Team Mode (2v2) ───────────────────────────────────────────────────────
  Widget _buildTeamMode() {
    return Column(
      children: [
        // Title
        const Text(
          'CHOOSE COLOR AND NAME',
          style: TextStyle(color: AppTheme.gold, fontSize: 18, fontWeight: FontWeight.w900, letterSpacing: 1),
        ),
        const SizedBox(width: 8),
        const SizedBox(height: 16),

        // TEAM A panel
        _TeamPanel(
          teamLabel: 'TEAM\nA',
          teamColor: const Color(0xFF1E88E5),
          players: [
            _PlayerRow(color: AppTheme.tokenBlue, controller: _nameControllers[0]),
            _PlayerRow(color: AppTheme.tokenGreen, controller: _nameControllers[2]),
          ],
        ),
        const SizedBox(height: 10),

        // VS divider
        Row(
          children: [
            Expanded(child: Divider(color: AppTheme.gold.withOpacity(0.5), thickness: 1.5)),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 12),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const RadialGradient(colors: [AppTheme.gold, AppTheme.goldDark]),
                boxShadow: [BoxShadow(color: AppTheme.gold.withOpacity(0.4), blurRadius: 10)],
              ),
              child: const Text('VS', style: TextStyle(color: AppTheme.royalBlue, fontSize: 16, fontWeight: FontWeight.w900)),
            ),
            Expanded(child: Divider(color: AppTheme.gold.withOpacity(0.5), thickness: 1.5)),
          ],
        ),
        const SizedBox(height: 10),

        // TEAM B panel
        _TeamPanel(
          teamLabel: 'TEAM\nB',
          teamColor: const Color(0xFFE53935),
          players: [
            _PlayerRow(color: AppTheme.tokenRed, controller: _nameControllers[1]),
            _PlayerRow(color: AppTheme.tokenYellow, controller: _nameControllers[3]),
          ],
        ),
        const SizedBox(height: 20),

        // Friendly Kill checkbox
        GestureDetector(
          onTap: () => setState(() => _friendlyKill = !_friendlyKill),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 28, height: 28,
                decoration: BoxDecoration(
                  color: _friendlyKill ? AppTheme.gold : Colors.transparent,
                  border: Border.all(color: AppTheme.gold, width: 2.5),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: _friendlyKill
                    ? const Icon(Icons.check_rounded, color: AppTheme.royalBlue, size: 18)
                    : null,
              ),
              const SizedBox(width: 10),
              const Text('Friendly Kill', style: TextStyle(color: AppTheme.white, fontSize: 16, fontWeight: FontWeight.w700)),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // Play buttons
        _GoldButton(label: 'Play', onTap: _startGame),
        const SizedBox(height: 10),
        _GoldButton(
          label: 'Play\n- One Token Out -',
          onTap: _startGame,
          highlighted: true,
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  // ── Normal/Classic Mode ───────────────────────────────────────────────────
  Widget _buildNormalMode() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // SELECT TOKEN
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.royalBlueMid,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.gold, width: 1.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('SELECT TOKEN', style: TextStyle(color: AppTheme.gold, fontSize: 16, fontWeight: FontWeight.w900, letterSpacing: 1)),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.arrow_left_rounded, color: AppTheme.gold, size: 28),
                  Expanded(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: List.generate(_tokens.length, (i) {
                        final tok = _tokens[i];
                        final sel = i == _selectedToken;
                        return GestureDetector(
                          onTap: () => setState(() => _selectedToken = i),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: sel ? AppTheme.gold.withOpacity(0.2) : Colors.transparent,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: sel ? AppTheme.gold : Colors.transparent,
                                width: 2.5,
                              ),
                            ),
                            child: Icon(tok.icon, color: sel ? tok.color : tok.color.withOpacity(0.5), size: sel ? 36 : 28),
                          ),
                        );
                      }),
                    ),
                  ),
                  const Icon(Icons.arrow_right_rounded, color: AppTheme.gold, size: 28),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // SELECT GAME
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.royalBlueMid,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.gold, width: 1.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Text('SELECT GAME', style: TextStyle(color: AppTheme.gold, fontSize: 16, fontWeight: FontWeight.w900, letterSpacing: 1)),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(shape: BoxShape.circle, color: AppTheme.royalBlueLight),
                    child: const Icon(Icons.help_outline_rounded, color: AppTheme.offWhite, size: 16),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _GameModeRow(
                icons: [Icons.person_rounded, Icons.people_rounded],
                label: 'Classic',
                subtitle: null,
                selected: _selectedGame == 'classic',
                onTap: () => setState(() => _selectedGame = 'classic'),
              ),
              const SizedBox(height: 10),
              _GameModeRow(
                icons: [Icons.people_rounded, Icons.people_rounded],
                label: 'Team Up',
                subtitle: 'Classic',
                selected: _selectedGame == 'teamup',
                onTap: () => setState(() => _selectedGame = 'teamup'),
              ),
              const SizedBox(height: 10),
              _GameModeRow(
                icons: [Icons.people_rounded, Icons.timer_rounded],
                label: 'QUICK',
                subtitle: null,
                labelColor: AppTheme.successGreen,
                selected: _selectedGame == 'quick',
                onTap: () => setState(() => _selectedGame = 'quick'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // Next Button
        _GoldButton(label: 'Next', onTap: _startGame, highlighted: true),
        const SizedBox(height: 20),
      ],
    );
  }
}

// ── Reusable Widgets ──────────────────────────────────────────────────────────

class _TeamPanel extends StatelessWidget {
  final String teamLabel;
  final Color teamColor;
  final List<_PlayerRow> players;

  const _TeamPanel({required this.teamLabel, required this.teamColor, required this.players});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.royalBlueMid,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.gold, width: 1.5),
      ),
      child: Row(
        children: [
          // Team Label circle
          Container(
            width: 50, height: 50,
            decoration: BoxDecoration(shape: BoxShape.circle, color: teamColor),
            child: Center(
              child: Text(
                teamLabel,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w900, height: 1.2),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              children: players.map((p) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: p,
              )).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class _PlayerRow extends StatelessWidget {
  final Color color;
  final TextEditingController controller;
  const _PlayerRow({required this.color, required this.controller});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(Icons.location_on_rounded, color: color, size: 28),
        const SizedBox(width: 8),
        Expanded(
          child: Container(
            height: 40,
            decoration: BoxDecoration(
              border: Border.all(color: AppTheme.gold.withOpacity(0.6), width: 1.5),
              borderRadius: BorderRadius.circular(8),
              color: AppTheme.royalBlueLight,
            ),
            child: TextField(
              controller: controller,
              style: const TextStyle(color: AppTheme.white, fontSize: 14, fontWeight: FontWeight.w600),
              decoration: const InputDecoration(
                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        const Icon(Icons.casino_rounded, color: AppTheme.offWhite, size: 22),
      ],
    );
  }
}

class _GameModeRow extends StatelessWidget {
  final List<IconData> icons;
  final String label;
  final String? subtitle;
  final Color? labelColor;
  final bool selected;
  final VoidCallback onTap;

  const _GameModeRow({
    required this.icons, required this.label, required this.selected, required this.onTap,
    this.subtitle, this.labelColor,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Row(
        children: [
          // Icon box
          Container(
            width: 60, height: 48,
            decoration: BoxDecoration(
              color: AppTheme.royalBlueLight,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppTheme.gold, width: 1.5),
            ),
            child: Center(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: icons.map((ic) => Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 1),
                  child: Icon(ic, color: AppTheme.offWhite, size: 16),
                )).toList(),
              ),
            ),
          ),
          const SizedBox(width: 12),
          // Radio + label
          Expanded(
            child: Container(
              height: 48,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: selected ? AppTheme.royalBlueLight : Colors.transparent,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: selected ? AppTheme.gold : AppTheme.gold.withOpacity(0.4),
                  width: selected ? 2 : 1,
                ),
              ),
              child: Row(
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 22, height: 22,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: AppTheme.gold, width: 2.5),
                      color: selected ? AppTheme.gold : Colors.transparent,
                    ),
                    child: selected ? const Icon(Icons.check_rounded, color: AppTheme.royalBlue, size: 14) : null,
                  ),
                  const SizedBox(width: 10),
                  if (subtitle != null)
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(subtitle!, style: TextStyle(color: AppTheme.offWhite.withOpacity(0.7), fontSize: 10)),
                        Text(label, style: TextStyle(color: labelColor ?? AppTheme.white, fontSize: 15, fontWeight: FontWeight.w700)),
                      ],
                    )
                  else
                    Text(label, style: TextStyle(color: labelColor ?? AppTheme.white, fontSize: 15, fontWeight: FontWeight.w700)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GoldButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final bool highlighted;
  const _GoldButton({required this.label, required this.onTap, this.highlighted = false});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: double.infinity,
        height: highlighted ? 56 : 50,
        decoration: BoxDecoration(
          gradient: highlighted
              ? const LinearGradient(colors: [Color(0xFF1A5FB4), Color(0xFF4A90D9), Color(0xFF1A5FB4)])
              : const LinearGradient(colors: [Color(0xFF0A2560), Color(0xFF1A3F8F)]),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppTheme.gold, width: 2.5),
          boxShadow: [
            if (highlighted) BoxShadow(color: AppTheme.gold.withOpacity(0.3), blurRadius: 12, spreadRadius: 2),
          ],
        ),
        child: Center(
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppTheme.white,
              fontSize: 16, fontWeight: FontWeight.w900, letterSpacing: 1,
            ),
          ),
        ),
      ),
    );
  }
}

class _TokenOption {
  final Color color;
  final IconData icon;
  _TokenOption({required this.color, required this.icon});
}
