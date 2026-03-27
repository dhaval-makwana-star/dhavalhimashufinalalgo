import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'profile_screen.dart';
import 'room_screen.dart';
import 'socket_service.dart';
import 'syntax_game_screen.dart';
import 'debug_game_screen.dart';
import 'logic_game_screen.dart';
import 'speed_game_screen.dart';
import 'firestore_service.dart';
import 'compete_screen.dart';
import 'course_detail_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with TickerProviderStateMixin {
  final SocketService socketService = SocketService();
  // 0=Arena, 1=Learn, 2=Compete, 3=Daily, 4=Profile
  int _selectedTab = 0;

  static const List<Map<String, dynamic>> _rooms = [
    {
      'name': 'Room 101',
      'label': 'OPEN ARENA',
      'sub': 'Any Difficulty',
      'emoji': '⚔️',
      'color1': Color(0xFF00D4FF),
      'color2': Color(0xFF7B2FFF),
    },
    {
      'name': 'AI Battle',
      'label': 'AI BATTLE',
      'sub': '1v1 vs Bot',
      'emoji': '🤖',
      'color1': Color(0xFFFF4757),
      'color2': Color(0xFFFF6B81),
    },
    {
      'name': 'Code War',
      'label': 'CODE WAR',
      'sub': 'Hard Mode',
      'emoji': '🔥',
      'color1': Color(0xFFFFB800),
      'color2': Color(0xFFFF6348),
    },
  ];

  late AnimationController _heroCtrl;
  late Animation<double> _heroAnim;

  @override
  void initState() {
    super.initState();
    _heroCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 800));
    _heroAnim = CurvedAnimation(parent: _heroCtrl, curve: Curves.easeOut);
    _heroCtrl.forward();

    FirestoreService().updateLoginStreak();

    socketService.connect();
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      socketService.socket.on('connect', (_) => _registerUser(uid));
      if (socketService.socket.connected) _registerUser(uid);
    }
  }

  void _registerUser(String uid) {
    FirebaseFirestore.instance.collection('users').doc(uid).get().then((doc) {
      final username = doc.data()?['username'] ?? 'Coder';
      socketService.setUser(uid, username);
    });
  }

  @override
  void dispose() {
    socketService.disconnect();
    _heroCtrl.dispose();
    super.dispose();
  }

  void _joinRoom(String roomName) {
    socketService.joinRoom(roomName);
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (_, animation, __) =>
            RoomScreen(roomId: roomName, socketService: socketService),
        transitionsBuilder: (_, animation, __, child) => FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position:
            Tween<Offset>(begin: const Offset(0, 0.05), end: Offset.zero)
                .animate(
                CurvedAnimation(parent: animation, curve: Curves.easeOut)),
            child: child,
          ),
        ),
      ),
    );
  }

  Future<void> claimReward() async {
    final user = FirebaseAuth.instance.currentUser;
    await FirebaseFirestore.instance
        .collection('users')
        .doc(user!.uid)
        .update({'coins': FieldValue.increment(100), 'rewardClaimed': true});
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(FirebaseAuth.instance.currentUser!.uid)
          .snapshots(),
      builder: (context, snapshot) {
        final data = snapshot.hasData
            ? (snapshot.data!.data() as Map<String, dynamic>)
            : <String, dynamic>{};
        final avatarUrl = data['avatarUrl'] as String?;
        final avatarEmoji = data['avatar'] ?? '🧑‍💻';

        return Scaffold(
          backgroundColor: const Color(0xFF060818),
          bottomNavigationBar: _buildBottomNav(avatarUrl, avatarEmoji),
          body: IndexedStack(
            index: _selectedTab,
            children: [
              _buildArenaTab(data, avatarUrl, avatarEmoji),
              _buildLearnTab(),
              const CompeteScreen(),
              _buildDailyTab(),
              _buildProfileTab(avatarUrl, avatarEmoji),
            ],
          ),
        );
      },
    );
  }

  // ─── Arena Tab ────────────────────────────────────────────────────────────
  Widget _buildArenaTab(
      Map<String, dynamic> data, String? avatarUrl, String avatarEmoji) {
    return Stack(
      children: [
        _buildBackground(),
        SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildTopBar(data, avatarUrl, avatarEmoji),
                const SizedBox(height: 24),
                _buildHeroCard(),
                const SizedBox(height: 28),
                _buildSectionLabel('GAME MODES'),
                const SizedBox(height: 14),
                _buildGameModes(),
                const SizedBox(height: 28),
                _buildSectionLabel('LIVE ROOMS'),
                const SizedBox(height: 14),
                _buildRoomCards(),
                const SizedBox(height: 28),
                _buildSectionLabel('TOP PLAYERS'),
                const SizedBox(height: 14),
                _buildLeaderboard(),
                const SizedBox(height: 28),
                _buildSprintDuel(),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ─── Learn Tab ────────────────────────────────────────────────────────────
  Widget _buildLearnTab() {
    return Stack(
      children: [
        _buildBackground(),
        SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                child: Row(
                  children: [
                    const Text('📚', style: TextStyle(fontSize: 26)),
                    const SizedBox(width: 10),
                    ShaderMask(
                      shaderCallback: (b) => const LinearGradient(
                        colors: [Color(0xFF00D4FF), Color(0xFF7B2FFF)],
                      ).createShader(b),
                      child: const Text('Learn',
                          style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              fontSize: 26,
                              letterSpacing: -0.5)),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: const Color(0xFF00D4FF).withOpacity(0.10),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                            color: const Color(0xFF00D4FF).withOpacity(0.25)),
                      ),
                      child: const Text('By Instructors',
                          style: TextStyle(
                              color: Color(0xFF00D4FF),
                              fontSize: 11,
                              fontWeight: FontWeight.w700)),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                child: Text('Expert-curated courses for coders',
                    style: TextStyle(
                        color: Colors.white.withOpacity(0.4), fontSize: 13)),
              ),
              // Course list
              Expanded(child: _buildCourseList()),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCourseList() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('courses')
          .where('status', isEqualTo: 'published')
          .snapshots(),
      builder: (_, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(
              child: CircularProgressIndicator(color: Color(0xFF00D4FF)));
        }
        final docs = snap.data?.docs ?? [];
        if (docs.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text('📭', style: TextStyle(fontSize: 52)),
                const SizedBox(height: 12),
                const Text('No courses yet',
                    style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 18)),
                const SizedBox(height: 8),
                Text('Instructors haven\'t published any course yet',
                    style: TextStyle(
                        color: Colors.white.withOpacity(0.4), fontSize: 13)),
              ],
            ),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
          itemCount: docs.length,
          itemBuilder: (_, i) {
            final data = docs[i].data() as Map<String, dynamic>;
            return _buildCourseCard(docs[i].id, data);
          },
        );
      },
    );
  }

  Widget _buildCourseCard(String id, Map<String, dynamic> d) {
    final colors = (d['colors'] as List<dynamic>? ?? ['#00D4FF', '#7B2FFF'])
        .map((c) =>
        Color(int.parse('0xFF${(c as String).replaceAll('#', '')}')))
        .toList();

    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        PageRouteBuilder(
          pageBuilder: (_, a, __) =>
              CourseDetailScreen(courseId: id, courseData: d),
          transitionsBuilder: (_, a, __, child) => FadeTransition(
              opacity: CurvedAnimation(parent: a, curve: Curves.easeOut),
              child: child),
          transitionDuration: const Duration(milliseconds: 300),
        ),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white.withOpacity(0.08)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Gradient header
            Container(
              height: 110,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [colors[0], colors[1]],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius:
                const BorderRadius.vertical(top: Radius.circular(20)),
              ),
              child: Stack(
                children: [
                  Positioned.fill(child: CustomPaint(painter: _MiniGridPainter())),
                  Positioned(
                    top: 10,
                    left: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: (d['isFree'] == true
                            ? const Color(0xFF00C853)
                            : const Color(0xFFFFD700))
                            .withOpacity(0.9),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(d['isFree'] == true ? 'FREE' : 'PRO',
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 10)),
                    ),
                  ),
                  Positioned(
                    top: 10,
                    right: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.3),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(d['level'] ?? '',
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                              fontSize: 10)),
                    ),
                  ),
                  Center(
                    child: Text(d['thumbnailEmoji'] ?? '💻',
                        style: const TextStyle(fontSize: 46)),
                  ),
                ],
              ),
            ),
            // Info
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(d['title'] ?? '',
                      style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 15),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.person_outline_rounded,
                          color: Colors.white38, size: 12),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(d['teacherName'] ?? '',
                            style: TextStyle(
                                color: Colors.white.withOpacity(0.4),
                                fontSize: 11),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis),
                      ),
                      // Rating
                      const Icon(Icons.star_rounded,
                          color: Color(0xFFFFD700), size: 13),
                      const SizedBox(width: 3),
                      Text(
                        '${(d['rating'] as num? ?? 0.0).toStringAsFixed(1)}',
                        style: TextStyle(
                            color: Colors.white.withOpacity(0.5),
                            fontSize: 11),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      _infoChip(Icons.play_circle_outline_rounded,
                          '${d['lecturesCount'] ?? 0} videos'),
                      const SizedBox(width: 10),
                      _infoChip(Icons.description_outlined,
                          '${d['notesCount'] ?? 0} notes'),
                      const SizedBox(width: 10),
                      _infoChip(Icons.people_outline_rounded,
                          '${d['enrolledCount'] ?? 0}'),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                              colors: [colors[0], colors[1]]),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text('Enroll',
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 11)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoChip(IconData icon, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: Colors.white38, size: 12),
        const SizedBox(width: 3),
        Text(label,
            style:
            TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 10)),
      ],
    );
  }

  // ─── Daily Tab ────────────────────────────────────────────────────────────
  Widget _buildDailyTab() {
    return Stack(
      children: [
        _buildBackground(),
        SafeArea(
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text('📅', style: TextStyle(fontSize: 60)),
                const SizedBox(height: 16),
                const Text('DAILY CHALLENGES',
                    style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 20,
                        letterSpacing: 2)),
                const SizedBox(height: 8),
                Text('Coming soon...',
                    style: TextStyle(
                        color: Colors.white.withOpacity(0.4), fontSize: 14)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ─── Profile Tab ──────────────────────────────────────────────────────────
  Widget _buildProfileTab(String? avatarUrl, String avatarEmoji) {
    return Stack(
      children: [
        _buildBackground(),
        SafeArea(
          child: Center(
            child: GestureDetector(
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const ProfileScreen())),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 90,
                    height: 90,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                          colors: [Color(0xFF00D4FF), Color(0xFF7B2FFF)]),
                      boxShadow: [
                        BoxShadow(
                            color: const Color(0xFF00D4FF).withOpacity(0.35),
                            blurRadius: 20)
                      ],
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(3),
                      child: ClipOval(
                        child: (avatarUrl != null && avatarUrl.isNotEmpty)
                            ? Image.network(avatarUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) =>
                                _avatarFallback(avatarEmoji, size: 84))
                            : _avatarFallback(avatarEmoji, size: 84),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text('VIEW PROFILE',
                      style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          letterSpacing: 2)),
                  const SizedBox(height: 8),
                  Text('Tap to open',
                      style: TextStyle(
                          color: Colors.white.withOpacity(0.4), fontSize: 13)),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _avatarFallback(String emoji, {required double size}) {
    return Container(
      width: size,
      height: size,
      color: const Color(0xFF060818),
      child: Center(child: Text(emoji, style: TextStyle(fontSize: size * 0.45))),
    );
  }

  // ─── Background ───────────────────────────────────────────────────────────
  Widget _buildBackground() {
    return Stack(
      children: [
        Container(
          decoration: const BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(0, -0.4),
              radius: 1.2,
              colors: [Color(0xFF0D1B3E), Color(0xFF060818)],
            ),
          ),
        ),
        CustomPaint(size: Size.infinite, painter: _GridPainter()),
        Positioned(
          top: -80,
          right: -60,
          child: Container(
            width: 250,
            height: 250,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(colors: [
                const Color(0xFF00D4FF).withOpacity(0.12),
                Colors.transparent,
              ]),
            ),
          ),
        ),
      ],
    );
  }

  // ─── Top Bar ──────────────────────────────────────────────────────────────
  Widget _buildTopBar(
      Map<String, dynamic> data, String? avatarUrl, String avatarEmoji) {
    return Column(
      children: [
        if ((data['rewardClaimed'] ?? false) == false)
          GestureDetector(
            onTap: () async {
              await claimReward();
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: const Row(
                      children: [Text('🎉 You got 100 coins!')]),
                  backgroundColor: const Color(0xFFFFB800),
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ));
              }
            },
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                    colors: [Color(0xFFFFB800), Color(0xFFFF6348)]),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('🎁', style: TextStyle(fontSize: 20)),
                  SizedBox(width: 8),
                  Text('CLAIM YOUR STARTER REWARD!',
                      style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1,
                          fontSize: 13)),
                ],
              ),
            ),
          ),
        Row(
          children: [
            _statChip('⚡ XP', '${data['xp'] ?? 0}', const Color(0xFF00D4FF)),
            const SizedBox(width: 8),
            _statChip('🔥', '${data['streak'] ?? 0}', const Color(0xFFFF6348)),
            const SizedBox(width: 8),
            _statChip('🪙', '${data['coins'] ?? 0}', const Color(0xFFFFB800)),
            const Spacer(),
            GestureDetector(
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const ProfileScreen())),
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                      colors: [Color(0xFF00D4FF), Color(0xFF7B2FFF)]),
                  boxShadow: [
                    BoxShadow(
                        color: const Color(0xFF00D4FF).withOpacity(0.3),
                        blurRadius: 12)
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.all(2.5),
                  child: ClipOval(
                    child: (avatarUrl != null && avatarUrl.isNotEmpty)
                        ? Image.network(avatarUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) =>
                            _topBarFallback(avatarEmoji))
                        : _topBarFallback(avatarEmoji),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _topBarFallback(String emoji) {
    return Container(
      color: const Color(0xFF060818),
      child: Center(child: Text(emoji, style: const TextStyle(fontSize: 20))),
    );
  }

  Widget _statChip(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label,
              style: TextStyle(
                  color: color.withOpacity(0.8),
                  fontSize: 12,
                  fontWeight: FontWeight.w600)),
          const SizedBox(width: 5),
          Text(value,
              style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 13)),
        ],
      ),
    );
  }

  // ─── Hero Card ────────────────────────────────────────────────────────────
  Widget _buildHeroCard() {
    return FadeTransition(
      opacity: _heroAnim,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF00D4FF), Color(0xFF7B2FFF)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF00D4FF).withOpacity(0.25),
              blurRadius: 30,
              offset: const Offset(0, 10),
            )
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text('SEASON 1',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 2)),
                  ),
                  const SizedBox(height: 12),
                  const Text('START YOUR\nCODING QUEST',
                      style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          height: 1.2,
                          letterSpacing: 0.5)),
                  const SizedBox(height: 8),
                  Text('Beat opponents. Earn coins. Level up.',
                      style: TextStyle(
                          color: Colors.white.withOpacity(0.7), fontSize: 13)),
                ],
              ),
            ),
            const SizedBox(width: 16),
            GestureDetector(
              onTap: () => setState(() => _selectedTab = 2),
              child: Container(
                width: 70,
                height: 70,
                decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.15),
                    shape: BoxShape.circle),
                child: const Center(
                    child: Text('🏆', style: TextStyle(fontSize: 34))),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Game Modes ───────────────────────────────────────────────────────────
  Widget _buildGameModes() {
    final modes = [
      {
        'icon': '< >',
        'label': 'Syntax',
        'sub': 'Learn patterns',
        'color': const Color(0xFF00D4FF),
        'screen': const SyntaxGameScreen(),
      },
      {
        'icon': '🐛',
        'label': 'Debug',
        'sub': 'Fix bugs',
        'color': const Color(0xFFFF4757),
        'screen': const DebugGameScreen(),
      },
      {
        'icon': '🧩',
        'label': 'Logic',
        'sub': 'Think deep',
        'color': const Color(0xFF7B2FFF),
        'screen': const LogicGameScreen(),
      },
      {
        'icon': '⚡',
        'label': 'Speed',
        'sub': 'Race the clock',
        'color': const Color(0xFFFFB800),
        'screen': const SpeedGameScreen(),
      },
    ];

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: modes.map((m) => _gameModeCard(m)).toList(),
    );
  }

  Widget _gameModeCard(Map<String, dynamic> m) {
    final color = m['color'] as Color;
    return GestureDetector(
      onTap: () => Navigator.push(context,
          MaterialPageRoute(builder: (_) => m['screen'] as Widget)),
      child: Container(
        width: 76,
        height: 88,
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: color.withOpacity(0.25)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(m['icon'] as String,
                style: TextStyle(
                    color: color,
                    fontSize: m['icon'] == '< >' ? 14 : 22,
                    fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Text(m['label'] as String,
                style: TextStyle(
                    color: Colors.white.withOpacity(0.9),
                    fontSize: 11,
                    fontWeight: FontWeight.w700)),
            const SizedBox(height: 2),
            Text(m['sub'] as String,
                style: TextStyle(
                    color: Colors.white.withOpacity(0.35), fontSize: 9),
                textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }

  // ─── Room Cards ───────────────────────────────────────────────────────────
  Widget _buildRoomCards() {
    return SizedBox(
      height: 150,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _rooms.length,
        separatorBuilder: (_, __) => const SizedBox(width: 14),
        itemBuilder: (context, i) => _roomCard(_rooms[i]),
      ),
    );
  }

  Widget _roomCard(Map<String, dynamic> room) {
    final c1 = room['color1'] as Color;
    final c2 = room['color2'] as Color;
    return GestureDetector(
      onTap: () => _joinRoom(room['name'] as String),
      child: Container(
        width: 165,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [c1.withOpacity(0.18), c2.withOpacity(0.12)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: c1.withOpacity(0.3)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(room['emoji'] as String,
                    style: const TextStyle(fontSize: 20)),
                const Spacer(),
                Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.circle, color: Color(0xFF00FF87), size: 6),
                      SizedBox(width: 4),
                      Text('LIVE',
                          style: TextStyle(
                              color: Color(0xFF00FF87),
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1)),
                    ],
                  ),
                ),
              ],
            ),
            const Spacer(),
            Text(room['label'] as String,
                style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    letterSpacing: 0.5)),
            const SizedBox(height: 3),
            Text(room['sub'] as String,
                style: TextStyle(
                    color: Colors.white.withOpacity(0.4), fontSize: 11)),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 6),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                    colors: [c1.withOpacity(0.6), c2.withOpacity(0.6)]),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Center(
                child: Text('JOIN ROOM',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Leaderboard ──────────────────────────────────────────────────────────
  Widget _buildLeaderboard() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .orderBy('xp', descending: true)
          .limit(5)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return Container(
            height: 180,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.04),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Center(
                child: CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(
                        Color(0xFF00D4FF)))),
          );
        }

        final docs = snapshot.data!.docs;
        final myUid = FirebaseAuth.instance.currentUser?.uid;

        return Container(
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.03),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withOpacity(0.07)),
          ),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                child: Row(
                  children: [
                    const Text('🏆', style: TextStyle(fontSize: 16)),
                    const SizedBox(width: 8),
                    const Text('GLOBAL LEADERBOARD',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1)),
                    const Spacer(),
                    Text('SEASON 1',
                        style: TextStyle(
                            color: Colors.white.withOpacity(0.3), fontSize: 10)),
                  ],
                ),
              ),
              const Divider(color: Colors.white12, height: 1),
              ...docs.asMap().entries.map((entry) {
                final rank = entry.key;
                final data = entry.value.data() as Map<String, dynamic>;
                final isMe = entry.value.id == myUid;
                return _leaderboardRow(rank, data, isMe);
              }),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  Widget _leaderboardRow(int rank, Map<String, dynamic> data, bool isMe) {
    final rankEmojis = ['🥇', '🥈', '🥉', '4️⃣', '5️⃣'];
    final rankColors = [
      const Color(0xFFFFD700),
      const Color(0xFFB0C4DE),
      const Color(0xFFCD7F32),
      Colors.white38,
      Colors.white24,
    ];

    final avatarUrl = data['avatarUrl'] as String?;
    final username = data['username'] ?? 'U';

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      margin: const EdgeInsets.fromLTRB(12, 4, 12, 4),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: isMe
            ? const Color(0xFF00D4FF).withOpacity(0.08)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        border: isMe
            ? Border.all(color: const Color(0xFF00D4FF).withOpacity(0.25))
            : null,
      ),
      child: Row(
        children: [
          Text(rankEmojis[rank], style: const TextStyle(fontSize: 18)),
          const SizedBox(width: 12),
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: rankColors[rank].withOpacity(0.15),
              border:
              Border.all(color: rankColors[rank].withOpacity(0.3)),
            ),
            child: ClipOval(
              child: (avatarUrl != null && avatarUrl.isNotEmpty)
                  ? Image.network(avatarUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Center(
                    child: Text(username[0].toUpperCase(),
                        style: TextStyle(
                            color: rankColors[rank],
                            fontWeight: FontWeight.bold,
                            fontSize: 14)),
                  ))
                  : Center(
                child: Text(username[0].toUpperCase(),
                    style: TextStyle(
                        color: rankColors[rank],
                        fontWeight: FontWeight.bold,
                        fontSize: 14)),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(username,
                        style: TextStyle(
                            color: isMe
                                ? const Color(0xFF00D4FF)
                                : Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 13)),
                    if (isMe) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFF00D4FF).withOpacity(0.15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text('YOU',
                            style: TextStyle(
                                color: Color(0xFF00D4FF),
                                fontSize: 8,
                                fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ],
                ),
                Text('🔥 ${data['streak'] ?? 0} streak',
                    style: TextStyle(
                        color: Colors.white.withOpacity(0.35), fontSize: 10)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('${data['xp'] ?? 0}',
                  style: TextStyle(
                      color: rankColors[rank],
                      fontWeight: FontWeight.bold,
                      fontSize: 16)),
              Text('XP',
                  style: TextStyle(
                      color: Colors.white.withOpacity(0.35), fontSize: 9)),
            ],
          ),
        ],
      ),
    );
  }

  // ─── Sprint Duel ──────────────────────────────────────────────────────────
  Widget _buildSprintDuel() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.04),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white.withOpacity(0.07)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('⚡ SPRINT DUEL',
                    style: TextStyle(
                        fontSize: 18,
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5)),
                const SizedBox(height: 6),
                Text('Solve max DSA problems in 60 seconds',
                    style: TextStyle(
                        color: Colors.white.withOpacity(0.5), fontSize: 12)),
              ],
            ),
          ),
          Container(
            padding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                  colors: [Color(0xFFFFB800), Color(0xFFFF6348)]),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text('SOON',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  // ─── Bottom Nav ───────────────────────────────────────────────────────────
  Widget _buildBottomNav(String? avatarUrl, String avatarEmoji) {
    final items = [
      {
        'icon': Icons.code,
        'label': 'Arena',
        'activeColor': const Color(0xFF00D4FF)
      },
      {
        'icon': Icons.school_rounded,
        'label': 'Learn',
        'activeColor': const Color(0xFF7B2FFF)
      },
      {
        'icon': Icons.emoji_events,
        'label': 'Compete',
        'activeColor': const Color(0xFFFFB800)
      },
      {
        'icon': Icons.calendar_today,
        'label': 'Daily',
        'activeColor': const Color(0xFF00FF87)
      },
      {
        'icon': Icons.person,
        'label': 'Profile',
        'activeColor': const Color(0xFF7B2FFF)
      },
    ];

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF0A0F1E),
        border: Border(top: BorderSide(color: Colors.white.withOpacity(0.06))),
      ),
      child: Row(
        children: items.asMap().entries.map((e) {
          final i = e.key;
          final item = e.value;
          final isSelected = _selectedTab == i;
          final activeColor = item['activeColor'] as Color;
          final isProfileTab = i == 4;

          return Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _selectedTab = i),
              behavior: HitTestBehavior.opaque,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  border: Border(
                    top: BorderSide(
                      color: isSelected ? activeColor : Colors.transparent,
                      width: 2,
                    ),
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedScale(
                      scale: isSelected ? 1.15 : 1.0,
                      duration: const Duration(milliseconds: 200),
                      child: isProfileTab &&
                          avatarUrl != null &&
                          avatarUrl.isNotEmpty
                          ? Container(
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isSelected
                                ? activeColor
                                : Colors.white24,
                            width: 1.5,
                          ),
                        ),
                        child: ClipOval(
                          child: Image.network(avatarUrl,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Icon(
                                item['icon'] as IconData,
                                color: isSelected
                                    ? activeColor
                                    : Colors.white24,
                                size: 22,
                              )),
                        ),
                      )
                          : Icon(item['icon'] as IconData,
                          color:
                          isSelected ? activeColor : Colors.white24,
                          size: 22),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      item['label'] as String,
                      style: TextStyle(
                        color: isSelected ? activeColor : Colors.white24,
                        fontSize: 10,
                        fontWeight: isSelected
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildSectionLabel(String label) {
    return Text(
      label,
      style: TextStyle(
        color: Colors.white.withOpacity(0.4),
        fontSize: 11,
        fontWeight: FontWeight.bold,
        letterSpacing: 3,
      ),
    );
  }
}

// ─── Painters ────────────────────────────────────────────────────────────────
class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.025)
      ..strokeWidth = 0.5;
    const spacing = 40.0;
    for (double x = 0; x < size.width; x += spacing) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += spacing) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _MiniGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.07)
      ..strokeWidth = 0.5;
    const spacing = 20.0;
    for (double x = 0; x < size.width; x += spacing) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += spacing) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(_MiniGridPainter old) => false;
}