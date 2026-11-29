import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';
import '../../../core/theme/app_theme.dart';

class RoomScreen extends ConsumerStatefulWidget {
  const RoomScreen({super.key});
  @override
  ConsumerState<RoomScreen> createState() => _RoomScreenState();
}

class _RoomScreenState extends ConsumerState<RoomScreen> with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;
  final _codeCtrl = TextEditingController();
  String? _createdRoomCode;
  bool _roomCreated = false;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    _codeCtrl.dispose();
    super.dispose();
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
                    IconButton(icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary), onPressed: () => context.go('/home')),
                    const Text('Play with Friends', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
                  ],
                ),
              ),
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 20),
                decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(12)),
                child: TabBar(
                  controller: _tabCtrl,
                  indicator: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(10)),
                  tabs: const [Tab(text: 'Create Room'), Tab(text: 'Join Room')],
                  labelColor: Colors.white,
                  unselectedLabelColor: AppColors.textMuted,
                ),
              ),
              Expanded(
                child: TabBarView(
                  controller: _tabCtrl,
                  children: [
                    _CreateRoomTab(
                      onCreated: (code) => setState(() {
                        _createdRoomCode = code;
                        _roomCreated = true;
                      }),
                      createdCode: _createdRoomCode,
                      roomCreated: _roomCreated,
                    ),
                    _JoinRoomTab(
                      codeCtrl: _codeCtrl,
                      onJoin: () => context.go('/game', extra: {'mode': 'with_friends', 'room_code': _codeCtrl.text.trim()}),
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

class _CreateRoomTab extends StatelessWidget {
  final Function(String) onCreated;
  final String? createdCode;
  final bool roomCreated;
  const _CreateRoomTab({required this.onCreated, this.createdCode, required this.roomCreated});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (!roomCreated) ...[
            const Text('🏠', style: TextStyle(fontSize: 60)),
            const SizedBox(height: 20),
            const Text('Create a Private Room', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
            const SizedBox(height: 10),
            const Text('Share the room code with up to 3 friends', textAlign: TextAlign.center, style: TextStyle(color: AppColors.textSecondary)),
            const SizedBox(height: 40),
            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton(
                onPressed: () {
                  final code = const Uuid().v4().substring(0, 6).toUpperCase();
                  onCreated(code);
                },
                child: const Text('CREATE ROOM'),
              ),
            ),
          ] else ...[
            const Text('✅', style: TextStyle(fontSize: 60)),
            const SizedBox(height: 20),
            const Text('Room Created!', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
            const SizedBox(height: 20),
            const Text('Share this code with friends:', style: TextStyle(color: AppColors.textSecondary)),
            const SizedBox(height: 16),
            GestureDetector(
              onTap: () {
                Clipboard.setData(ClipboardData(text: createdCode!));
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Code copied!')));
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                decoration: BoxDecoration(color: AppColors.primary.withOpacity(0.15), borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.primary, width: 2)),
                child: Text(createdCode!, style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: AppColors.primaryLight, letterSpacing: 6)),
              ),
            ),
            const SizedBox(height: 10),
            const Text('Tap to copy', style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
            const SizedBox(height: 40),
            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton(
                onPressed: () => context.go('/game', extra: {'mode': 'with_friends', 'room_code': createdCode}),
                child: const Text('START GAME'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _JoinRoomTab extends StatelessWidget {
  final TextEditingController codeCtrl;
  final VoidCallback onJoin;
  const _JoinRoomTab({required this.codeCtrl, required this.onJoin});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('🔑', style: TextStyle(fontSize: 60)),
          const SizedBox(height: 20),
          const Text('Join a Room', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
          const SizedBox(height: 40),
          Container(
            decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.primary.withOpacity(0.3))),
            child: TextField(
              controller: codeCtrl,
              textAlign: TextAlign.center,
              textCapitalization: TextCapitalization.characters,
              maxLength: 6,
              style: const TextStyle(color: AppColors.textPrimary, fontSize: 24, fontWeight: FontWeight.w700, letterSpacing: 4),
              decoration: const InputDecoration(
                hintText: 'ENTER CODE',
                hintStyle: TextStyle(color: AppColors.textMuted, letterSpacing: 4),
                border: InputBorder.none,
                contentPadding: EdgeInsets.all(20),
                counterText: '',
              ),
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton(onPressed: onJoin, child: const Text('JOIN ROOM')),
          ),
        ],
      ),
    );
  }
}
