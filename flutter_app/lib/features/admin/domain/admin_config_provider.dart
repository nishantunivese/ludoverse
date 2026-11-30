import 'package:flutter_riverpod/flutter_riverpod.dart';

class AdminAuditEntry {
  final DateTime timestamp;
  final String action;
  final String details;

  AdminAuditEntry({
    required this.timestamp,
    required this.action,
    required this.details,
  });
}

class AdminRoomItem {
  final String roomCode;
  final String mode;
  final int playersCount;
  final bool isPrivateTest;
  String status; // Active, Playing, Closed

  AdminRoomItem({
    required this.roomCode,
    required this.mode,
    required this.playersCount,
    required this.isPrivateTest,
    this.status = 'Active',
  });
}

class AdminPlayerItem {
  final String id;
  final String name;
  final int wins;
  final int games;
  bool isBanned;

  AdminPlayerItem({
    required this.id,
    required this.name,
    required this.wins,
    required this.games,
    this.isBanned = false,
  });
}

class AdminMatchLog {
  final DateTime timestamp;
  final String mode;
  final String winner;
  final bool wasTestOverride;
  final String? targetUsed;

  AdminMatchLog({
    required this.timestamp,
    required this.mode,
    required this.winner,
    required this.wasTestOverride,
    this.targetUsed,
  });
}

class AdminConfigState {
  /// Private test room mode: overrides only apply when this is true
  final bool privateTestModeEnabled;

  /// 'none', 'team_a', 'team_b', 'blue', 'red', 'green', 'yellow'
  final String fastWinTarget;

  /// 1 = Light boost, 2 = Fast Win, 3 = Turbo Win
  final int fastWinBoostLevel;

  final List<AdminAuditEntry> auditLogs;
  final List<AdminMatchLog> matchLogs;
  final List<AdminRoomItem> rooms;
  final List<AdminPlayerItem> players;

  const AdminConfigState({
    this.privateTestModeEnabled = false,
    this.fastWinTarget = 'none',
    this.fastWinBoostLevel = 2,
    this.auditLogs = const [],
    this.matchLogs = const [],
    this.rooms = const [],
    this.players = const [],
  });

  AdminConfigState copyWith({
    bool? privateTestModeEnabled,
    String? fastWinTarget,
    int? fastWinBoostLevel,
    List<AdminAuditEntry>? auditLogs,
    List<AdminMatchLog>? matchLogs,
    List<AdminRoomItem>? rooms,
    List<AdminPlayerItem>? players,
  }) {
    return AdminConfigState(
      privateTestModeEnabled: privateTestModeEnabled ?? this.privateTestModeEnabled,
      fastWinTarget: fastWinTarget ?? this.fastWinTarget,
      fastWinBoostLevel: fastWinBoostLevel ?? this.fastWinBoostLevel,
      auditLogs: auditLogs ?? this.auditLogs,
      matchLogs: matchLogs ?? this.matchLogs,
      rooms: rooms ?? this.rooms,
      players: players ?? this.players,
    );
  }
}

class AdminConfigNotifier extends StateNotifier<AdminConfigState> {
  AdminConfigNotifier()
      : super(
          AdminConfigState(
            privateTestModeEnabled: true,
            fastWinTarget: 'none',
            fastWinBoostLevel: 2,
            rooms: [
              AdminRoomItem(roomCode: 'TEST-101', mode: '2v2 Team Up', playersCount: 4, isPrivateTest: true, status: 'Active'),
              AdminRoomItem(roomCode: 'PUB-4821', mode: '4P Classic', playersCount: 4, isPrivateTest: false, status: 'Playing'),
              AdminRoomItem(roomCode: 'PRIV-902', mode: 'With Friends', playersCount: 2, isPrivateTest: true, status: 'Active'),
            ],
            players: [
              AdminPlayerItem(id: 'P001', name: 'Player 1 (Blue)', wins: 12, games: 20),
              AdminPlayerItem(id: 'P002', name: 'Player 2 (Red)', wins: 8, games: 18),
              AdminPlayerItem(id: 'P003', name: 'Player 3 (Green)', wins: 15, games: 25),
              AdminPlayerItem(id: 'P004', name: 'Player 4 (Yellow)', wins: 5, games: 14),
            ],
          ),
        );

  void togglePrivateTestMode(bool enabled) {
    final entry = AdminAuditEntry(
      timestamp: DateTime.now(),
      action: enabled ? 'TEST_MODE_ON' : 'TEST_MODE_OFF',
      details: enabled ? 'Private test room overrides enabled' : 'Switched to fair competitive logic',
    );
    state = state.copyWith(
      privateTestModeEnabled: enabled,
      auditLogs: [entry, ...state.auditLogs].take(50).toList(),
    );
  }

  void setFastWinTarget(String target) {
    final entry = AdminAuditEntry(
      timestamp: DateTime.now(),
      action: 'SET_FAST_WIN_TARGET',
      details: 'Fast-win target set to: $target (Private Test Mode: ${state.privateTestModeEnabled})',
    );
    state = state.copyWith(
      fastWinTarget: target,
      privateTestModeEnabled: target != 'none' ? true : state.privateTestModeEnabled,
      auditLogs: [entry, ...state.auditLogs].take(50).toList(),
    );
  }

  void setBoostLevel(int level) {
    final entry = AdminAuditEntry(
      timestamp: DateTime.now(),
      action: 'SET_BOOST_LEVEL',
      details: 'Fast-win speed set to Level $level',
    );
    state = state.copyWith(
      fastWinBoostLevel: level,
      auditLogs: [entry, ...state.auditLogs].take(50).toList(),
    );
  }

  void createPrivateTestRoom(String mode) {
    final code = 'TEST-${100 + state.rooms.length + 1}';
    final newRoom = AdminRoomItem(
      roomCode: code,
      mode: mode,
      playersCount: mode.contains('2v2') ? 4 : 4,
      isPrivateTest: true,
      status: 'Active',
    );
    final entry = AdminAuditEntry(
      timestamp: DateTime.now(),
      action: 'CREATE_TEST_ROOM',
      details: 'Created private test room $code ($mode)',
    );
    state = state.copyWith(
      rooms: [newRoom, ...state.rooms],
      auditLogs: [entry, ...state.auditLogs].take(50).toList(),
    );
  }

  void closeRoom(String roomCode) {
    final updated = state.rooms.map((r) {
      if (r.roomCode == roomCode) {
        return AdminRoomItem(
          roomCode: r.roomCode,
          mode: r.mode,
          playersCount: r.playersCount,
          isPrivateTest: r.isPrivateTest,
          status: 'Closed',
        );
      }
      return r;
    }).toList();
    final entry = AdminAuditEntry(
      timestamp: DateTime.now(),
      action: 'CLOSE_ROOM',
      details: 'Closed room $roomCode',
    );
    state = state.copyWith(
      rooms: updated,
      auditLogs: [entry, ...state.auditLogs].take(50).toList(),
    );
  }

  void togglePlayerBan(String id) {
    final updated = state.players.map((p) {
      if (p.id == id) {
        return AdminPlayerItem(
          id: p.id,
          name: p.name,
          wins: p.wins,
          games: p.games,
          isBanned: !p.isBanned,
        );
      }
      return p;
    }).toList();
    final entry = AdminAuditEntry(
      timestamp: DateTime.now(),
      action: 'PLAYER_STATUS',
      details: 'Toggled ban status for player $id',
    );
    state = state.copyWith(
      players: updated,
      auditLogs: [entry, ...state.auditLogs].take(50).toList(),
    );
  }

  void recordMatchResult({
    required String mode,
    required String winner,
    required bool wasTestOverride,
    String? targetUsed,
  }) {
    final log = AdminMatchLog(
      timestamp: DateTime.now(),
      mode: mode,
      winner: winner,
      wasTestOverride: wasTestOverride,
      targetUsed: targetUsed,
    );
    final entry = AdminAuditEntry(
      timestamp: DateTime.now(),
      action: 'MATCH_FINISHED',
      details: 'Winner: $winner | Mode: $mode | TestOverride: $wasTestOverride',
    );
    state = state.copyWith(
      matchLogs: [log, ...state.matchLogs].take(50).toList(),
      auditLogs: [entry, ...state.auditLogs].take(50).toList(),
    );
  }
}

final adminConfigProvider = StateNotifierProvider<AdminConfigNotifier, AdminConfigState>(
  (ref) => AdminConfigNotifier(),
);
