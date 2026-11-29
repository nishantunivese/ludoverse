import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';

class MatchmakingScreen extends StatefulWidget {
  const MatchmakingScreen({super.key});
  @override
  State<MatchmakingScreen> createState() => _MatchmakingScreenState();
}

class _MatchmakingScreenState extends State<MatchmakingScreen> {
  int _playersFound = 1;

  @override
  void initState() {
    super.initState();
    _simulateMatchmaking();
  }

  Future<void> _simulateMatchmaking() async {
    for (int i = 2; i <= 4; i++) {
      await Future.delayed(Duration(seconds: i == 2 ? 1 : 2));
      if (!mounted) return;
      setState(() => _playersFound = i);
      if (i == 4) {
        await Future.delayed(const Duration(milliseconds: 600));
        if (mounted) context.go('/game', extra: {'mode': 'online'});
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(gradient: AppColors.bgGradient),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    IconButton(icon: const Icon(Icons.close, color: AppColors.textPrimary), onPressed: () => context.go('/home')),
                    const Text('Finding Match', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: AppColors.primary, width: 3)),
                      child: const Icon(Icons.search, size: 60, color: AppColors.primary),
                    ).animate(onPlay: (c) => c.repeat()).shimmer(duration: 1500.ms, color: AppColors.primaryLight),
                    const SizedBox(height: 32),
                    const Text('Searching for players...', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                    const SizedBox(height: 20),
                    Text('$_playersFound / 4 players found', style: const TextStyle(fontSize: 16, color: AppColors.textSecondary)),
                    const SizedBox(height: 32),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(
                        4,
                        (i) => Container(
                          margin: const EdgeInsets.symmetric(horizontal: 8),
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: i < _playersFound ? AppColors.primary : AppColors.card,
                            border: Border.all(color: i < _playersFound ? AppColors.primary : AppColors.textMuted),
                          ),
                          child: Icon(Icons.person, color: i < _playersFound ? Colors.white : AppColors.textMuted),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
