import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/royal_ludo_background.dart';
import '../../auth/domain/auth_provider.dart';
import '../domain/admin_config_provider.dart';

class AdminAreaScreen extends ConsumerStatefulWidget {
  final int initialTab;
  const AdminAreaScreen({super.key, this.initialTab = 0});

  @override
  ConsumerState<AdminAreaScreen> createState() => _AdminAreaScreenState();
}

class _AdminAreaScreenState extends ConsumerState<AdminAreaScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 4, vsync: this, initialIndex: widget.initialTab);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final admin = ref.watch(adminConfigProvider);
    final auth = ref.watch(authProvider);

    return Scaffold(
      body: RoyalLudoBackground(
        child: SafeArea(
          child: Column(
            children: [
              // ── Header ────────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppTheme.gold),
                      onPressed: () => context.go('/home'),
                    ),
                    const Icon(Icons.admin_panel_settings_rounded, color: AppTheme.gold, size: 26),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'ADMIN AREA',
                        style: TextStyle(
                          color: AppTheme.gold,
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: admin.privateTestModeEnabled
                            ? Colors.green.withOpacity(0.25)
                            : Colors.white10,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: admin.privateTestModeEnabled ? Colors.greenAccent : Colors.white24,
                        ),
                      ),
                      child: Text(
                        admin.privateTestModeEnabled ? 'TEST MODE ON' : 'FAIR MODE',
                        style: TextStyle(
                          color: admin.privateTestModeEnabled ? Colors.greenAccent : Colors.white70,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // ── Tab Bar ───────────────────────────────────────────
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFF07235C),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppTheme.gold.withOpacity(0.45)),
                ),
                child: TabBar(
                  controller: _tabCtrl,
                  indicator: BoxDecoration(
                    color: AppTheme.gold,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  indicatorSize: TabBarIndicatorSize.tab,
                  labelColor: AppTheme.royalBlue,
                  unselectedLabelColor: Colors.white70,
                  labelStyle: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12),
                  tabs: const [
                    Tab(text: 'FAST WIN'),
                    Tab(text: 'ROOMS'),
                    Tab(text: 'LOGS'),
                    Tab(text: 'PROFILE'),
                  ],
                ),
              ),
              const SizedBox(height: 10),

              // ── Tab Views ─────────────────────────────────────────
              Expanded(
                child: TabBarView(
                  controller: _tabCtrl,
                  children: [
                    _buildFastWinTab(context, admin),
                    _buildRoomsAndPlayersTab(admin),
                    _buildLogsTab(admin),
                    _buildProfileTab(context, auth),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── TAB 1: Fast Win Team/Player Selector ──────────────────────────────────
  Widget _buildFastWinTab(BuildContext context, AdminConfigState admin) {
    final notifier = ref.read(adminConfigProvider.notifier);

    final targets = [
      {'id': 'none', 'label': 'None (Normal Fair Play)', 'sub': 'Standard random dice', 'color': Colors.grey},
      {'id': 'team_a', 'label': 'Team A (Blue + Green)', 'sub': '2v2 Team A Fast Win', 'color': const Color(0xFF00A650)},
      {'id': 'team_b', 'label': 'Team B (Red + Yellow)', 'sub': '2v2 Team B Fast Win', 'color': const Color(0xFFE50000)},
      {'id': 'blue', 'label': 'Blue (Player 1)', 'sub': 'Bottom-Left Player Fast Win', 'color': const Color(0xFF0088E8)},
      {'id': 'red', 'label': 'Red (Player 2)', 'sub': 'Top-Left Player Fast Win', 'color': const Color(0xFFE50000)},
      {'id': 'green', 'label': 'Green (Player 3)', 'sub': 'Top-Right Player Fast Win', 'color': const Color(0xFF009B1E)},
      {'id': 'yellow', 'label': 'Yellow (Player 4)', 'sub': 'Bottom-Right Player Fast Win', 'color': const Color(0xFFFFD600)},
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Private Test Room Mode Toggle
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFF0B3582),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppTheme.gold.withOpacity(0.6)),
            ),
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Private Test Room Mode',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15),
              ),
              subtitle: const Text(
                'Overrides apply only in Private Test Mode (logged in Audit Log).',
                style: TextStyle(color: Colors.white60, fontSize: 11),
              ),
              value: admin.privateTestModeEnabled,
              activeColor: AppTheme.gold,
              onChanged: notifier.togglePrivateTestMode,
            ),
          ),
          const SizedBox(height: 14),

          const Text(
            'SELECT FAST WIN TEAM / PLAYER',
            style: TextStyle(color: AppTheme.gold, fontWeight: FontWeight.w900, fontSize: 13, letterSpacing: 1),
          ),
          const SizedBox(height: 8),

          ...targets.map((t) {
            final id = t['id'] as String;
            final color = t['color'] as Color;
            final selected = admin.fastWinTarget == id;
            return GestureDetector(
              onTap: () => notifier.setFastWinTarget(id),
              child: Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: selected ? color.withOpacity(0.24) : const Color(0xFF092B6E),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: selected ? AppTheme.gold : Colors.white24,
                    width: selected ? 2.2 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 18,
                      height: 18,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 1.5),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            t['label'] as String,
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14),
                          ),
                          Text(
                            t['sub'] as String,
                            style: const TextStyle(color: Colors.white60, fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      selected ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                      color: selected ? AppTheme.gold : Colors.white38,
                    ),
                  ],
                ),
              ),
            );
          }),

          const SizedBox(height: 10),
          const Text(
            'FAST WIN SPEED LEVEL',
            style: TextStyle(color: AppTheme.gold, fontWeight: FontWeight.w900, fontSize: 13, letterSpacing: 1),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _speedChip(1, 'Normal Boost', admin.fastWinBoostLevel, notifier.setBoostLevel),
              const SizedBox(width: 8),
              _speedChip(2, 'Fast Win', admin.fastWinBoostLevel, notifier.setBoostLevel),
              const SizedBox(width: 8),
              _speedChip(3, 'Turbo Instant', admin.fastWinBoostLevel, notifier.setBoostLevel),
            ],
          ),

          const SizedBox(height: 16),
          const Text(
            'START PRIVATE TEST MATCH NOW',
            style: TextStyle(color: AppTheme.gold, fontWeight: FontWeight.w900, fontSize: 13, letterSpacing: 1),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.gold,
                    foregroundColor: AppTheme.royalBlue,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  icon: const Icon(Icons.group_rounded),
                  label: const Text('2v2 TEAM MATCH', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13)),
                  onPressed: () => context.go('/game', extra: {
                    'mode': 'two_vs_two',
                    'isPrivateTest': true,
                    'difficulty': 'medium',
                  }),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0088E8),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: const BorderSide(color: AppTheme.gold, width: 1.5),
                    ),
                  ),
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: const Text('4P VS BOT TEST', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13)),
                  onPressed: () => context.go('/game', extra: {
                    'mode': 'vs_computer',
                    'isPrivateTest': true,
                    'difficulty': 'medium',
                  }),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _speedChip(int level, String label, int current, Function(int) onTap) {
    final active = current == level;
    return Expanded(
      child: GestureDetector(
        onTap: () => onTap(level),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: active ? AppTheme.gold : const Color(0xFF092B6E),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: active ? AppTheme.gold : Colors.white24),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: active ? AppTheme.royalBlue : Colors.white70,
              fontWeight: FontWeight.w900,
              fontSize: 12,
            ),
          ),
        ),
      ),
    );
  }

  // ── TAB 2: Rooms & Players Management ─────────────────────────────────────
  Widget _buildRoomsAndPlayersTab(AdminConfigState admin) {
    final notifier = ref.read(adminConfigProvider.notifier);
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('ROOM MANAGEMENT', style: TextStyle(color: AppTheme.gold, fontWeight: FontWeight.w900, fontSize: 13)),
              TextButton.icon(
                onPressed: () => notifier.createPrivateTestRoom('2v2 Team Up'),
                icon: const Icon(Icons.add_circle_outline, color: AppTheme.gold, size: 18),
                label: const Text('NEW TEST ROOM', style: TextStyle(color: AppTheme.gold, fontWeight: FontWeight.w800, fontSize: 11)),
              ),
            ],
          ),
          ...admin.rooms.map((r) => Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFF092B6E),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: r.isPrivateTest ? AppTheme.gold.withOpacity(0.5) : Colors.white24),
                ),
                child: Row(
                  children: [
                    Icon(r.isPrivateTest ? Icons.science_rounded : Icons.public_rounded, color: AppTheme.gold, size: 22),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${r.roomCode} • ${r.mode}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13)),
                          Text('${r.playersCount} Players • Status: ${r.status}', style: const TextStyle(color: Colors.white60, fontSize: 11)),
                        ],
                      ),
                    ),
                    if (r.status != 'Closed')
                      TextButton(
                        onPressed: () => notifier.closeRoom(r.roomCode),
                        child: const Text('CLOSE', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.w800, fontSize: 11)),
                      ),
                  ],
                ),
              )),
          const SizedBox(height: 14),
          const Text('PLAYER MANAGEMENT', style: TextStyle(color: AppTheme.gold, fontWeight: FontWeight.w900, fontSize: 13)),
          const SizedBox(height: 8),
          ...admin.players.map((p) => Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFF092B6E),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: p.isBanned ? Colors.redAccent : Colors.white24),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 16,
                      backgroundColor: AppTheme.gold.withOpacity(0.2),
                      child: Text(p.id, style: const TextStyle(color: AppTheme.gold, fontSize: 10, fontWeight: FontWeight.w900)),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(p.name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13)),
                          Text('Wins: ${p.wins}/${p.games} • ${p.isBanned ? "BANNED" : "Active"}',
                              style: TextStyle(color: p.isBanned ? Colors.redAccent : Colors.white60, fontSize: 11)),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: () => notifier.togglePlayerBan(p.id),
                      child: Text(
                        p.isBanned ? 'UNBAN' : 'BAN',
                        style: TextStyle(color: p.isBanned ? Colors.greenAccent : Colors.redAccent, fontWeight: FontWeight.w800, fontSize: 11),
                      ),
                    ),
                  ],
                ),
              )),
        ],
      ),
    );
  }

  // ── TAB 3: Match History & Audit Logs ─────────────────────────────────────
  Widget _buildLogsTab(AdminConfigState admin) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('MATCH RESULT LOGS', style: TextStyle(color: AppTheme.gold, fontWeight: FontWeight.w900, fontSize: 13)),
          const SizedBox(height: 8),
          if (admin.matchLogs.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text('No matches finished in this session yet.', style: TextStyle(color: Colors.white60, fontSize: 12)),
            )
          else
            ...admin.matchLogs.map((m) => Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF092B6E),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.white24),
                  ),
                  child: Text(
                    '🏆 ${m.winner} (${m.mode}) • TestOverride: ${m.wasTestOverride ? (m.targetUsed ?? "ON") : "Fair"}',
                    style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                )),
          const SizedBox(height: 14),
          const Text('ADMIN OVERRIDE AUDIT LOG', style: TextStyle(color: AppTheme.gold, fontWeight: FontWeight.w900, fontSize: 13)),
          const SizedBox(height: 8),
          if (admin.auditLogs.isEmpty)
            const Text('No admin override actions recorded yet.', style: TextStyle(color: Colors.white60, fontSize: 12))
          else
            ...admin.auditLogs.map((a) => Container(
                  margin: const EdgeInsets.only(bottom: 6),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF071E4D),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppTheme.gold.withOpacity(0.25)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${a.action} • ${a.timestamp.hour.toString().padLeft(2, '0')}:${a.timestamp.minute.toString().padLeft(2, '0')}:${a.timestamp.second.toString().padLeft(2, '0')}',
                        style: const TextStyle(color: AppTheme.gold, fontSize: 11, fontWeight: FontWeight.w900),
                      ),
                      Text(a.details, style: const TextStyle(color: Colors.white70, fontSize: 11)),
                    ],
                  ),
                )),
        ],
      ),
    );
  }

  // ── TAB 4: Player Profile Stats & Logout ──────────────────────────────────
  Widget _buildProfileTab(BuildContext context, dynamic auth) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF0B3582),
              border: Border.all(color: AppTheme.gold, width: 2.5),
            ),
            child: const Icon(Icons.person_rounded, size: 46, color: AppTheme.gold),
          ),
          const SizedBox(height: 10),
          Text(auth.displayName ?? 'Player', style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900)),
          Text(auth.email ?? 'ID: ${auth.userId ?? "GUEST"}', style: const TextStyle(color: Colors.white60, fontSize: 12)),
          const SizedBox(height: 18),
          Row(
            children: [
              _statBox('Games', '${auth.totalGames}', AppTheme.tokenBlue),
              const SizedBox(width: 10),
              _statBox('Wins', '${auth.totalWins}', AppTheme.gold),
              const SizedBox(width: 10),
              _statBox('Win Rate', '${auth.winRate}%', Colors.greenAccent),
            ],
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Colors.redAccent),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              icon: const Icon(Icons.logout, color: Colors.redAccent),
              label: const Text('LOGOUT', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.w900)),
              onPressed: () async {
                await ref.read(authProvider.notifier).logout();
                if (context.mounted) context.go('/login');
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _statBox(String label, String val, Color c) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: const Color(0xFF092B6E),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: c.withOpacity(0.5)),
          ),
          child: Column(
            children: [
              Text(val, style: TextStyle(color: c, fontSize: 20, fontWeight: FontWeight.w900)),
              const SizedBox(height: 2),
              Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11)),
            ],
          ),
        ),
      );
}
