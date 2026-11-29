import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthState {
  final bool isAuthenticated;
  final String? userId;
  final String? email;
  final String? displayName;
  final String? photoUrl;
  final bool isLoading;
  final String? error;
  final int totalGames;
  final int totalWins;

  const AuthState({
    this.isAuthenticated = false,
    this.userId,
    this.email,
    this.displayName,
    this.photoUrl,
    this.isLoading = false,
    this.error,
    this.totalGames = 0,
    this.totalWins = 0,
  });

  int get totalLosses => (totalGames - totalWins).clamp(0, totalGames);
  int get winRate => totalGames > 0 ? ((totalWins / totalGames) * 100).round() : 0;

  AuthState copyWith({
    bool? isAuthenticated,
    String? userId,
    String? email,
    String? displayName,
    String? photoUrl,
    bool? isLoading,
    String? error,
    int? totalGames,
    int? totalWins,
  }) =>
      AuthState(
        isAuthenticated: isAuthenticated ?? this.isAuthenticated,
        userId: userId ?? this.userId,
        email: email ?? this.email,
        displayName: displayName ?? this.displayName,
        photoUrl: photoUrl ?? this.photoUrl,
        isLoading: isLoading ?? this.isLoading,
        error: error,
        totalGames: totalGames ?? this.totalGames,
        totalWins: totalWins ?? this.totalWins,
      );
}

class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier() : super(const AuthState()) {
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    final prefs = await SharedPreferences.getInstance();
    final uid = prefs.getString('ludo_uid');
    if (uid != null && uid.isNotEmpty) {
      state = state.copyWith(
        isAuthenticated: true,
        userId: uid,
        email: prefs.getString('ludo_email'),
        displayName: prefs.getString('ludo_name') ?? 'Player',
        totalGames: prefs.getInt('ludo_games') ?? 0,
        totalWins: prefs.getInt('ludo_wins') ?? 0,
      );
    }
  }

  Future<void> _saveSession(String uid, String? email, String name) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('ludo_uid', uid);
    if (email != null) await prefs.setString('ludo_email', email);
    await prefs.setString('ludo_name', name);
  }

  Future<void> login(String email, String password) async {
    if (email.isEmpty || password.isEmpty) {
      state = state.copyWith(error: 'Please enter email and password');
      return;
    }
    state = state.copyWith(isLoading: true, error: null);
    await Future.delayed(const Duration(milliseconds: 500));
    final uid = 'LV_${email.hashCode.abs()}';
    final name = email.split('@').first;
    await _saveSession(uid, email, name);
    state = state.copyWith(
      isLoading: false,
      isAuthenticated: true,
      userId: uid,
      email: email,
      displayName: name,
    );
  }

  Future<void> signup(String email, String password, String name) async {
    if (email.isEmpty || password.isEmpty || name.isEmpty) {
      state = state.copyWith(error: 'All fields are required');
      return;
    }
    state = state.copyWith(isLoading: true, error: null);
    await Future.delayed(const Duration(milliseconds: 500));
    final uid = 'LV_${DateTime.now().millisecondsSinceEpoch}';
    await _saveSession(uid, email, name);
    state = state.copyWith(
      isLoading: false,
      isAuthenticated: true,
      userId: uid,
      email: email,
      displayName: name,
    );
  }

  Future<void> guestLogin() async {
    state = state.copyWith(isLoading: true, error: null);
    await Future.delayed(const Duration(milliseconds: 300));
    final uid = 'GUEST_${DateTime.now().millisecondsSinceEpoch % 100000}';
    await _saveSession(uid, null, 'Guest Player');
    state = state.copyWith(
      isLoading: false,
      isAuthenticated: true,
      userId: uid,
      displayName: 'Guest Player',
    );
  }

  Future<void> recordMatchResult({required bool won}) async {
    final newGames = state.totalGames + 1;
    final newWins = state.totalWins + (won ? 1 : 0);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('ludo_games', newGames);
    await prefs.setInt('ludo_wins', newWins);
    state = state.copyWith(totalGames: newGames, totalWins: newWins);
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('ludo_uid');
    await prefs.remove('ludo_email');
    await prefs.remove('ludo_name');
    state = const AuthState();
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>(
  (ref) => AuthNotifier(),
);
