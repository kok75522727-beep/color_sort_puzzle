import 'dart:async';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ColorSortMasterApp());
}

/// ================= ADMOB MANAGER =================
class AdManager {
  static const String bannerId = 'ca-app-pub-8546975032766768/3106802492';
  static const String rewardedId = 'ca-app-pub-8546975032766768/7215594589';

  static const List<String> testDeviceIds = [];

  static RewardedAd? _rewardedAd;
  static bool _isLoadingRewarded = false;
  static String? lastBannerError;

  static Future<void> initAds() async {
    try {
      if (testDeviceIds.isNotEmpty) {
        await MobileAds.instance.updateRequestConfiguration(
          RequestConfiguration(testDeviceIds: testDeviceIds),
        );
      }
      await MobileAds.instance.initialize();
      loadRewarded();
    } catch (e) {
      debugPrint('AdMob init error: $e');
    }
  }

  static void loadRewarded() {
    if (_isLoadingRewarded || _rewardedAd != null) return;
    _isLoadingRewarded = true;
    RewardedAd.load(
      adUnitId: rewardedId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _isLoadingRewarded = false;
          _rewardedAd = ad;
        },
        onAdFailedToLoad: (err) {
          _isLoadingRewarded = false;
          _rewardedAd = null;
          debugPrint('Rewarded failed: ${err.code} ${err.message}');
        },
      ),
    );
  }

  static void showRewarded(VoidCallback onEarned, {BuildContext? context}) {
    if (_rewardedAd != null) {
      final ad = _rewardedAd!;
      _rewardedAd = null;
      ad.fullScreenContentCallback = FullScreenContentCallback(
        onAdDismissedFullScreenContent: (a) {
          a.dispose();
          loadRewarded();
        },
        onAdFailedToShowFullScreenContent: (a, err) {
          debugPrint('Rewarded show failed: ${err.code} ${err.message}');
          a.dispose();
          loadRewarded();
        },
      );
      ad.show(onUserEarnedReward: (_, __) => onEarned());
    } else {
      loadRewarded();
      if (context != null && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Ad is loading... Please try again in a moment!')),
        );
      }
    }
  }
}

  static void loadRewarded() {
    RewardedAd.load(
      adUnitId: rewardedId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) => _rewardedAd = ad,
        onAdFailedToLoad: (err) => _rewardedAd = null,
      ),
    );
  }

  static void showRewarded(VoidCallback onEarned, {BuildContext? context}) {
    if (_rewardedAd != null) {
      _rewardedAd!.fullScreenContentCallback = FullScreenContentCallback(
        onAdDismissedFullScreenContent: (ad) {
          ad.dispose();
          loadRewarded();
        },
        onAdFailedToShowFullScreenContent: (ad, err) {
          ad.dispose();
          loadRewarded();
        },
      );
      _rewardedAd!.show(onUserEarnedReward: (_, __) => onEarned());
      _rewardedAd = null;
    } else {
      loadRewarded();
      if (context != null && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Ad is loading... Please try again in a moment!')),
        );
      }
    }
  }
}

/// ================= GLOBAL STATE & DATA =================
class GameData {
  static int level = 1;
  static int coins = 500;
  static int undoCount = 3;
  static int hintCount = 3;
  static int tubeCount = 2;
  static int totalStars = 0;
  static int dailyDay = 1;
  static String lastDailyDate = '';
  static int selectedTheme = 0;
  static List<String> unlockedThemes = ['0'];
  static bool isMyanmar = false;
  static bool notificationsOn = true;
  static int levelsSolved = 0;
  static int currentStreak = 0;
  static int bestStreak = 0;
  static int colorsSorted = 0;
  static int dailyWins = 0;
  static bool dailyMission1Claimed = false;
  static bool dailyMission2Claimed = false;
  static String dailyMissionDate = '';

  static Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    level = p.getInt('lv') ?? 1;
    coins = p.getInt('coins') ?? 500;
    undoCount = p.getInt('undo') ?? 3;
    hintCount = p.getInt('hint') ?? 3;
    tubeCount = p.getInt('tube') ?? 2;
    totalStars = p.getInt('stars') ?? 0;
    dailyDay = p.getInt('daily_day') ?? 1;
    lastDailyDate = p.getString('daily_date') ?? '';
    selectedTheme = p.getInt('theme') ?? 0;
    unlockedThemes = p.getStringList('unlocked_themes') ?? ['0'];
    isMyanmar = p.getBool('is_my') ?? false;
    notificationsOn = p.getBool('notif') ?? true;
    final savedSolved = p.getInt('lv_solved') ?? 0;
    levelsSolved = max(savedSolved, max(0, level - 1));
    currentStreak = p.getInt('cur_streak') ?? 0;
    bestStreak = p.getInt('best_streak') ?? 0;
    colorsSorted = p.getInt('colors_sorted') ?? 0;
    final today = DateTime.now().toIso8601String().substring(0, 10);
    dailyMissionDate = p.getString('dm_date') ?? today;
    if (dailyMissionDate == today) {
      dailyWins = p.getInt('dm_wins') ?? 0;
      dailyMission1Claimed = p.getBool('dm_c1') ?? false;
      dailyMission2Claimed = p.getBool('dm_c2') ?? false;
    } else {
      dailyMissionDate = today;
      dailyWins = 0;
      dailyMission1Claimed = false;
      dailyMission2Claimed = false;
    }
    SoundEngine.instance.musicOn = p.getBool('music') ?? true;
    SoundEngine.instance.sfxOn = p.getBool('sfx') ?? true;
    SoundEngine.instance.vibOn = p.getBool('vib') ?? true;
  }

  static Future<void> save() async {
    final p = await SharedPreferences.getInstance();
    await p.setInt('lv', level);
    await p.setInt('coins', coins);
    await p.setInt('undo', undoCount);
    await p.setInt('hint', hintCount);
    await p.setInt('tube', tubeCount);
    await p.setInt('stars', totalStars);
    await p.setInt('daily_day', dailyDay);
    await p.setString('daily_date', lastDailyDate);
    await p.setInt('theme', selectedTheme);
    await p.setStringList('unlocked_themes', unlockedThemes);
    await p.setBool('is_my', isMyanmar);
    await p.setBool('notif', notificationsOn);
    await p.setInt('lv_solved', levelsSolved);
    await p.setInt('cur_streak', currentStreak);
    await p.setInt('best_streak', bestStreak);
    await p.setInt('colors_sorted', colorsSorted);
    await p.setString('dm_date', dailyMissionDate);
    await p.setInt('dm_wins', dailyWins);
    await p.setBool('dm_c1', dailyMission1Claimed);
    await p.setBool('dm_c2', dailyMission2Claimed);
    await p.setBool('music', SoundEngine.instance.musicOn);
    await p.setBool('sfx', SoundEngine.instance.sfxOn);
    await p.setBool('vib', SoundEngine.instance.vibOn);
  }

  static bool get canClaimDaily {
    final today = DateTime.now().toIso8601String().substring(0, 10);
    return lastDailyDate != today;
  }
}

class ThemeSkin {
  final String name;
  final int price;
  final List<Color> bg;
  final Color accent;
  const ThemeSkin(this.name, this.price, this.bg, this.accent);
}

const List<ThemeSkin> kThemes = [
  ThemeSkin('Neon Theme', 0, [Color(0xFF0A0E2A), Color(0xFF1A1048), Color(0xFF070B1E)], Color(0xFF00E5FF)),
  ThemeSkin('Ocean Theme', 1000, [Color(0xFF021B35), Color(0xFF064273), Color(0xFF021426)], Color(0xFF38BDF8)),
  ThemeSkin('Galaxy Theme', 2000, [Color(0xFF1A0633), Color(0xFF4A0E78), Color(0xFF120424)], Color(0xFFE879F9)),
  ThemeSkin('Gold Theme', 5000, [Color(0xFF261A04), Color(0xFF5C3D06), Color(0xFF1A1202)], Color(0xFFFFD166)),
  ThemeSkin('Forest Theme', 5000, [Color(0xFF02261B), Color(0xFF065F46), Color(0xFF021C14)], Color(0xFF34D399)),
  ThemeSkin('Crystal Theme', 5000, [Color(0xFF0F172A), Color(0xFF334155), Color(0xFF0F172A)], Color(0xFF93C5FD)),
];

/// ================= SOUND ENGINE =================
class SoundEngine {
  static final SoundEngine instance = SoundEngine._();
  final AudioPlayer _bgm = AudioPlayer();
  final AudioPlayer _sfx = AudioPlayer();
  bool musicOn = true, sfxOn = true, vibOn = true, _started = false;

  late Uint8List _bgmWav, _clickWav, _pourWav, _doneWav, _winWav, _loseWav;

  SoundEngine._() {
    _bgmWav = _makeBgm();
    _clickWav = _tone(540, 0.07, 0.35);
    _pourWav = _sweep(320, 720, 0.22, 0.4);
    _doneWav = _melody([659.25, 880.0], 0.10);
    _winWav = _melody([523.25, 659.25, 783.99, 1046.5], 0.13);
    _loseWav = _melody([392.0, 349.23, 311.13, 261.63], 0.2);
  }

  final AudioPlayer _bgmPlayer = AudioPlayer();

  Future<void> setMusic(bool on) async {
    musicOn = on;
    if (on) {
      await startBgm();
    } else {
      await stopBgm();
    }
  }

  Future<void> startBgm() async {
    if (!musicOn) return;
    try {
      await _bgmPlayer.setAudioContext(AudioContext(
        android: AudioContextAndroid(
          isSpeakerphoneOn: false,
          stayAwake: false,
          contentType: AndroidContentType.music,
          usageType: AndroidUsageType.game,
          audioFocus: AndroidAudioFocus.none,
        ),
      ));
      await _bgmPlayer.setReleaseMode(ReleaseMode.loop);
      await _bgmPlayer.setVolume(0.7);
      await _bgmPlayer.play(AssetSource('bgm.mp3'));
    } catch (_) {}
  }

  Future<void> stopBgm() async {
    try {
      await _bgmPlayer.stop();
    } catch (_) {}
  }

  void vib() {
    if (vibOn) HapticFeedback.lightImpact();
  }

  void vibHeavy() {
    if (vibOn) HapticFeedback.heavyImpact();
  }

  void click() => _play(_clickWav);
  void pour() => _play(_pourWav);
  void bottleDone() => _play(_doneWav);
  void win() => _play(_winWav);
  void lose() => _play(_loseWav);

  Future<void> _play(Uint8List b) async {
    if (!sfxOn) return;
    try {
      await _sfx.stop();
      await _sfx.play(BytesSource(b));
    } catch (_) {}
  }

  Uint8List _wav(List<int> s, int sr) {
    final d = ByteData(44 + s.length * 2);
    void w(int o, String t) {
      for (int i = 0; i < t.length; i++) {
        d.setUint8(o + i, t.codeUnitAt(i));
      }
    }
    w(0, 'RIFF'); d.setUint32(4, 36 + s.length * 2, Endian.little);
    w(8, 'WAVE'); w(12, 'fmt '); d.setUint32(16, 16, Endian.little);
    d.setUint16(20, 1, Endian.little); d.setUint16(22, 1, Endian.little);
    d.setUint32(24, sr, Endian.little); d.setUint32(28, sr * 2, Endian.little);
    d.setUint16(32, 2, Endian.little); d.setUint16(34, 16, Endian.little);
    w(36, 'data'); d.setUint32(40, s.length * 2, Endian.little);
    for (int i = 0; i < s.length; i++) {
      d.setInt16(44 + i * 2, s[i].clamp(-32767, 32767), Endian.little);
    }
    return d.buffer.asUint8List();
  }

  Uint8List _tone(double f, double dur, double vol) {
    const sr = 22050;
    final n = (sr * dur).toInt();
    return _wav(List.generate(n, (i) => (sin(2 * pi * f * i / sr) * 32767 * vol * (1 - i / n)).toInt()), sr);
  }

  Uint8List _sweep(double f1, double f2, double dur, double vol) {
    const sr = 22050;
    final n = (sr * dur).toInt();
    return _wav(List.generate(n, (i) {
      final p = i / n;
      return (sin(2 * pi * (f1 + (f2 - f1) * p) * i / sr) * 32767 * vol * sin(pi * p)).toInt();
    }), sr);
  }

  Uint8List _melody(List<double> fs, double dur) {
    const sr = 22050;
    final all = <int>[];
    for (final f in fs) {
      final n = (sr * dur).toInt();
      for (int i = 0; i < n; i++) {
        all.add((sin(2 * pi * f * i / sr) * 32767 * 0.35 * (1 - i / n)).toInt());
      }
    }
    return _wav(all, sr);
  }

  Uint8List _makeBgm() {
    const sr = 16000;
    final notes = [261.63, 329.63, 392.0, 440.0, 392.0, 329.63, 293.66, 392.0];
    final all = <int>[];
    for (final f in notes) {
      final n = (sr * 0.65).toInt();
      for (int i = 0; i < n; i++) {
        final v = sin(2 * pi * f * i / sr) * 0.6 + sin(2 * pi * (f / 2) * i / sr) * 0.4;
        all.add((v * 32767 * 0.25 * sin(pi * i / n)).toInt());
      }
    }
    return _wav(all, sr);
  }
}

/// ================= MAIN APP =================
class ColorSortMasterApp extends StatelessWidget {
  const ColorSortMasterApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Color Pour',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(scaffoldBackgroundColor: const Color(0xFF0A0E2A)),
      home: const SplashScreen(),
    );
  }
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 2200))..forward();
    Future.delayed(const Duration(milliseconds: 2300), () {
      if (mounted) {
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const MainShell()));
      }
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF06091E), Color(0xFF130E3A), Color(0xFF050816)],
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Spacer(),
            // Neon Glowing Emblem
            Container(
              padding: const EdgeInsets.all(26),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(0.04),
                border: Border.all(color: const Color(0xFF00E5FF).withOpacity(0.5), width: 2),
                boxShadow: [
                  BoxShadow(color: const Color(0xFF00E5FF).withOpacity(0.25), blurRadius: 36, spreadRadius: 4),
                  BoxShadow(color: const Color(0xFFFF2E93).withOpacity(0.18), blurRadius: 48, spreadRadius: 2),
                ],
              ),
              child: const Icon(Icons.water_drop_rounded, size: 74, color: Color(0xFF00E5FF)),
            ),
            const SizedBox(height: 26),
            const Text(
              'COLOR POUR',
              style: TextStyle(
                fontSize: 36,
                fontWeight: FontWeight.w900,
                letterSpacing: 4,
                shadows: [Shadow(color: Color(0xFF00E5FF), blurRadius: 20)],
              ),
            ),
            const SizedBox(height: 6),
            const Text('NEON PUZZLE EDITION', style: TextStyle(color: Colors.white60, fontSize: 12, letterSpacing: 3)),
            const Spacer(),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 48),
              child: AnimatedBuilder(
                animation: _ctrl,
                builder: (_, __) => Column(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        height: 10,
                        color: Colors.white12,
                        alignment: Alignment.centerLeft,
                        child: FractionallySizedBox(
                          widthFactor: _ctrl.value,
                          child: Container(
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(colors: [Color(0xFF00E5FF), Color(0xFFFF2E93), Color(0xFFFFD166)]),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Loading... ${(_ctrl.value * 100).toInt()}%',
                      style: const TextStyle(color: Colors.white54, fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 48),
          ],
        ),
      ),
    );
  }
}

/// ================= MAIN SHELL =================
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> with WidgetsBindingObserver {
  int _tab = 0;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    GameData.load().then((_) {
      setState(() => _loaded = true);
      SoundEngine.instance.startBgm();
    });
    Future.delayed(const Duration(seconds: 1), () async {
      try {
        await MobileAds.instance.initialize();
        AdManager.loadRewarded();
      } catch (_) {}
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden) {
      SoundEngine.instance.stopBgm();
    } else if (state == AppLifecycleState.resumed) {
      if (SoundEngine.instance.musicOn) {
        SoundEngine.instance.startBgm();
      }
    }
  }

  void _refresh() => setState(() {});

  @override
  Widget build(BuildContext context) {
    if (!_loaded) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final theme = kThemes[GameData.selectedTheme];

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: theme.bg),
        ),
        child: IndexedStack(
          index: _tab,
          children: [
            HomeTab(onRefresh: _refresh, onOpenShop: () => setState(() => _tab = 1)),
            ShopTab(onRefresh: _refresh),
            const RankTab(),
            EventsTab(onRefresh: _refresh),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF0D1433),
          border: Border(top: BorderSide(color: theme.accent.withOpacity(0.35), width: 1.5)),
        ),
        child: BottomNavigationBar(
          currentIndex: _tab,
          onTap: (i) {
            SoundEngine.instance.vib();
            SoundEngine.instance.click();
            setState(() => _tab = i);
          },
          backgroundColor: Colors.transparent,
          elevation: 0,
          type: BottomNavigationBarType.fixed,
          selectedItemColor: theme.accent,
          unselectedItemColor: Colors.white54,
          items: [
            BottomNavigationBarItem(icon: const Icon(Icons.home_rounded), label: GameData.isMyanmar ? 'ပင်မ' : 'Home'),
            BottomNavigationBarItem(icon: const Icon(Icons.shopping_cart_rounded), label: GameData.isMyanmar ? 'ဆိုင်' : 'Shop'),
            BottomNavigationBarItem(icon: const Icon(Icons.emoji_events_rounded), label: GameData.isMyanmar ? 'အဆင့်' : 'Rank'),
            BottomNavigationBarItem(icon: const Icon(Icons.star_rounded), label: GameData.isMyanmar ? 'ပွဲများ' : 'Events'),
          ],
        ),
      ),
    );
  }
}

/// ================= 1. HOME TAB =================
class HomeTab extends StatelessWidget {
  final VoidCallback onRefresh;
  final VoidCallback onOpenShop;
  const HomeTab({super.key, required this.onRefresh, required this.onOpenShop});

  @override
  Widget build(BuildContext context) {
    final theme = kThemes[GameData.selectedTheme];
    final isMy = GameData.isMyanmar;

    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _pill(icon: Icons.workspace_premium, iconColor: Colors.amber, text: 'Lv.${GameData.level}'),
                GestureDetector(
                  onTap: onOpenShop,
                  child: _pill(
                    icon: Icons.monetization_on,
                    iconColor: Colors.amber,
                    text: '${GameData.coins}',
                    trailing: const Icon(Icons.add_circle, color: Color(0xFF00E676), size: 20),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.settings, color: Colors.white, size: 28),
                  onPressed: () async {
                    SoundEngine.instance.click();
                    await Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen()));
                    onRefresh();
                  },
                ),
              ],
            ),
          ),
          const Spacer(),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _miniLogoTube(const Color(0xFF00E5FF), -0.06),
              const SizedBox(width: 10),
              _miniLogoTube(const Color(0xFFFF2E93), 0.0),
              const SizedBox(width: 10),
              _miniLogoTube(const Color(0xFFFFD166), 0.06),
            ],
          ),
          const SizedBox(height: 16),
          const Text(
            'COLOR POUR',
            style: TextStyle(
              fontSize: 40,
              fontWeight: FontWeight.w900,
              letterSpacing: 2,
              shadows: [Shadow(color: Color(0xFF00E5FF), blurRadius: 18)],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFF7E22CE), Color(0xFFA855F7)]),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Text('PUZZLE MASTER', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, letterSpacing: 2)),
          ),
          const SizedBox(height: 10),
          Text(
            isMy ? 'အရောင်စီပါ • အပန်းဖြေပါ • ပျော်ရွှင်ပါ' : 'Sort colors • Relax • Enjoy',
            style: const TextStyle(color: Colors.white70, fontSize: 13),
          ),
          const SizedBox(height: 36),
          GestureDetector(
            onTap: () async {
              SoundEngine.instance.vib();
              SoundEngine.instance.click();
              await Navigator.push(context, MaterialPageRoute(builder: (_) => GameScreen(levelToPlay: GameData.level)));
              onRefresh();
            },
            child: Container(
              width: 250,
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFFFFE066), Color(0xFFFF9F1C)]),
                borderRadius: BorderRadius.circular(32),
                boxShadow: [BoxShadow(color: const Color(0xFFFF9F1C).withOpacity(0.55), blurRadius: 22, offset: const Offset(0, 6))],
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.play_arrow_rounded, color: Color(0xFF3D1D00), size: 32),
                      Text(isMy ? 'ကစားမည်' : 'PLAY',
                          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: Color(0xFF3D1D00))),
                    ],
                  ),
                  Text(
                    isMy ? 'အဆင့် ${GameData.level} ဆက်ကစားမည်' : 'Continue Level ${GameData.level}',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF5C2E00)),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          TextButton.icon(
            onPressed: () async {
              SoundEngine.instance.click();
              await Navigator.push(context, MaterialPageRoute(builder: (_) => const LevelSelectScreen()));
              onRefresh();
            },
            icon: Icon(Icons.map_rounded, color: theme.accent),
            label: Text(
              isMy ? 'အဆင့်များ ရွေးချယ်ရန် (Level Map)' : 'Level Select Map',
              style: TextStyle(color: theme.accent, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Expanded(
                  child: _homeFeatureBtn(
                    icon: Icons.card_giftcard_rounded,
                    iconColor: const Color(0xFFFF4D6D),
                    title: isMy ? 'နေ့စဉ်\nလက်ဆောင်' : 'Daily\nReward',
                    badge: GameData.canClaimDaily ? '1' : null,
                    onTap: () {
                      SoundEngine.instance.click();
                      showDialog(context: context, builder: (_) => DailyRewardDialog(onClaimed: onRefresh));
                    },
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: _homeFeatureBtn(
                    icon: Icons.bolt_rounded,
                    iconColor: const Color(0xFFFFD166),
                    title: isMy ? 'နေ့စဉ်\nစိန်ခေါ်မှု' : 'Daily\nChallenge',
                    onTap: () async {
                      SoundEngine.instance.click();
                      await Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => GameScreen(levelToPlay: GameData.level + 5, isChallenge: true)),
                      );
                      onRefresh();
                    },
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
        ],
      ),
    );
  }

  Widget _miniLogoTube(Color c, double turns) {
    return Transform.rotate(
      angle: turns * 2,
      child: Container(
        width: 34,
        height: 76,
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.1),
          borderRadius: const BorderRadius.vertical(bottom: Radius.circular(16), top: Radius.circular(4)),
          border: Border.all(color: Colors.white70, width: 2),
          boxShadow: [BoxShadow(color: c.withOpacity(0.5), blurRadius: 14)],
        ),
        alignment: Alignment.bottomCenter,
        child: Container(
          height: 50,
          decoration: BoxDecoration(color: c, borderRadius: const BorderRadius.vertical(bottom: Radius.circular(14))),
        ),
      ),
    );
  }

  Widget _homeFeatureBtn({
    required IconData icon,
    required Color iconColor,
    required String title,
    String? badge,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
            decoration: BoxDecoration(
              color: const Color(0xFF16214D),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFF38BDF8).withOpacity(0.5), width: 1.5),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: iconColor, size: 30),
                const SizedBox(width: 10),
                Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              ],
            ),
          ),
          if (badge != null)
            Positioned(
              top: -6,
              right: -4,
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: const BoxDecoration(color: Color(0xFFFF3366), shape: BoxShape.circle),
                child: Text(badge, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
              ),
            ),
        ],
      ),
    );
  }
}

/// ================= 2. LEVEL SELECT MAP + CLAIMABLE STAR CHEST =================
class LevelSelectScreen extends StatefulWidget {
  const LevelSelectScreen({super.key});

  @override
  State<LevelSelectScreen> createState() => _LevelSelectScreenState();
}

class _LevelSelectScreenState extends State<LevelSelectScreen> {
  late final ScrollController _scrollCtrl;

  @override
  void initState() {
    super.initState();
    _scrollCtrl = ScrollController(initialScrollOffset: max(0.0, (GameData.level - 3) * 116.0));
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _claimChest() {
    if (GameData.totalStars >= 10) {
      GameData.totalStars -= 10;
      GameData.coins += 200;
      GameData.save();
      SoundEngine.instance.win();
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Star Chest Opened! +200 Coins 🪙🎉')),
      );
    } else {
      SoundEngine.instance.click();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Collect ${10 - GameData.totalStars} more ⭐ to open this chest!')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = kThemes[GameData.selectedTheme];
    final maxShow = max(10000, GameData.level + 20);
    final canOpen = GameData.totalStars >= 10;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: theme.bg)),
        child: SafeArea(
          child: Stack(
            children: [
              Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(icon: const Icon(Icons.arrow_back_ios_new), onPressed: () => Navigator.pop(context)),
                        Text(GameData.isMyanmar ? 'အဆင့် ရွေးချယ်ရန်' : 'Level Select',
                            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
                        _pill(icon: Icons.monetization_on, iconColor: Colors.amber, text: '${GameData.coins}'),
                      ],
                    ),
                  ),
                  Expanded(
                    child: ListView.builder(
                      controller: _scrollCtrl,
                      reverse: true,
                      padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 24),
                      itemCount: maxShow,
                      itemBuilder: (context, index) {
                        final lv = index + 1;
                        final isCurrent = lv == GameData.level;
                        final isUnlocked = lv <= GameData.level;
                        final offset = sin(lv * 0.9) * 85;

                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          child: Transform.translate(
                            offset: Offset(offset, 0),
                            child: Center(
                              child: GestureDetector(
                                onTap: isUnlocked
                                    ? () {
                                        SoundEngine.instance.click();
                                        Navigator.pushReplacement(
                                          context,
                                          MaterialPageRoute(builder: (_) => GameScreen(levelToPlay: lv)),
                                        );
                                      }
                                    : null,
                                child: Column(
                                  children: [
                                    if (isCurrent) const Icon(Icons.workspace_premium, color: Colors.amber, size: 28),
                                    Container(
                                      width: 68,
                                      height: 68,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        gradient: LinearGradient(
                                          colors: isCurrent
                                              ? [const Color(0xFFFFD166), const Color(0xFFFF7B00)]
                                              : (isUnlocked
                                                  ? [const Color(0xFF1D4ED8), const Color(0xFF1E3A8A)]
                                                  : [Colors.white12, Colors.white10]),
                                        ),
                                        border: Border.all(
                                          color: isCurrent ? Colors.white : (isUnlocked ? theme.accent : Colors.white24),
                                          width: isCurrent ? 3 : 2,
                                        ),
                                        boxShadow: isCurrent ? [BoxShadow(color: Colors.amber.withOpacity(0.6), blurRadius: 18)] : null,
                                      ),
                                      alignment: Alignment.center,
                                      child: isUnlocked
                                          ? Text('$lv', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900))
                                          : const Icon(Icons.lock, color: Colors.white38),
                                    ),
                                    const SizedBox(height: 4),
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: List.generate(
                                        3,
                                        (s) => Icon(Icons.star_rounded, size: 16, color: lv < GameData.level ? Colors.amber : Colors.white24),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
              // Claimable Star Chest
              Positioned(
                right: 16,
                bottom: 20,
                child: GestureDetector(
                  onTap: _claimChest,
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: canOpen ? const Color(0xFF065F46) : const Color(0xFF16214D),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: canOpen ? const Color(0xFF00E676) : Colors.amber, width: 2),
                      boxShadow: canOpen ? [BoxShadow(color: const Color(0xFF00E676).withOpacity(0.5), blurRadius: 14)] : null,
                    ),
                    child: Column(
                      children: [
                        Icon(Icons.inventory_2_rounded, color: canOpen ? const Color(0xFF00E676) : Colors.amber, size: 32),
                        Text(
                          canOpen ? 'CLAIM! 🎁' : '${GameData.totalStars}/10 ⭐',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// ================= 3. GAMEPLAY SCREEN + CORK + CONFETTI + NO MOVES =================
class GameScreen extends StatefulWidget {
  final int levelToPlay;
  final bool isChallenge;
  const GameScreen({super.key, required this.levelToPlay, this.isChallenge = false});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with TickerProviderStateMixin {
  static const int cap = 4;
  final List<Color> palette = [
    const Color(0xFFFF2E63), // Red
    const Color(0xFF00E5FF), // Cyan
    const Color(0xFF00E676), // Green
    const Color(0xFFFFD166), // Yellow
    const Color(0xFFA855F7), // Purple
    const Color(0xFFFF7B00), // Orange
    const Color(0xFF2EC4B6), // Teal
    const Color(0xFFF72585), // Pink
    const Color(0xFF3B82F6), // Royal Blue
    const Color(0xFF84CC16), // Lime
    const Color(0xFFE11D48), // Crimson
    const Color(0xFFE2E8F0), // Silver White
  ];

  late int level;
  late AnimationController _waveCtrl;
  late AnimationController _confettiCtrl;
  late AnimationController _pourCtrl;
  final GlobalKey _stackKey = GlobalKey();
  List<GlobalKey> _bottleKeys = [];
  Offset? _pourStart, _pourEnd;
  Color? _pourColor;
  bool _pourRight = true;
  int? _pourTarget;
  int _pourMoveCount = 0;
  List<List<Color>> bottles = [];
  List<List<List<Color>>> history = [];
  int? selected, pouring, hintFrom, hintTo;
  bool extraUsed = false, paused = false, showConfetti = false;
  bool isMysteryLevel = false;
  int? frozenBottle;
  int freezeMovesLeft = 0;
  int moves = 0, timeLeft = 120, maxTime = 120;
  Timer? _timer;
  BannerAd? _bannerAd;
  bool _bannerReady = false;

  @override
  void initState() {
    super.initState();
    level = widget.levelToPlay;
    _waveCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 2))..repeat();
    _confettiCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 3));
    _pourCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 560));
    _bannerAd = BannerAd(
      adUnitId: AdManager.bannerId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) => setState(() => _bannerReady = true),
        onAdFailedToLoad: (ad, _) => ad.dispose(),
      ),
    )..load();
    _initLevel();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _bannerAd?.dispose();
    _waveCtrl.dispose();
    _confettiCtrl.dispose();
    _pourCtrl.dispose();
    super.dispose();
  }

  void _initLevel() {
    _timer?.cancel();
    int numColors;
    if (level <= 2) {
      numColors = 3 + level - 1;
    } else if (level <= 10) {
      numColors = min(4 + (level ~/ 2), 7);
    } else if (level <= 30) {
      numColors = min(7 + ((level - 10) ~/ 5), 10);
    } else {
      numColors = min(10 + ((level - 30) ~/ 15), palette.length);
    }

    // Sawtooth: ခက်တဲ့ Level ပြီးရင် နောက် ၁ ဆင့်ကို နည်းနည်းပြန်လျှော့ပေးမယ်
    if (level > 10 && level % 10 == 1) {
      numColors = max(6, numColors - 2);
    }

    final drops = <Color>[];
    for (int i = 0; i < numColors; i++) {
      for (int j = 0; j < cap; j++) {
        drops.add(palette[i]);
      }
    }
    drops.shuffle(Random(level * 997));
    bottles = List.generate(numColors, (i) => drops.sublist(i * cap, (i + 1) * cap));
    bottles.addAll([[], []]);
    _bottleKeys = List.generate(bottles.length, (_) => GlobalKey());

    // Special Hard Modes: ၅ ဆင့်တစ်ခါ Mystery (?) / ၄ ဆင့်တစ်ခါ Freeze (❄️)
    isMysteryLevel = level >= 5 && level % 5 == 0;
    if (level >= 8 && level % 4 == 0) {
      frozenBottle = 0;
      freezeMovesLeft = min(3 + (level ~/ 12), 7);
    } else {
      frozenBottle = null;
      freezeMovesLeft = 0;
    }

    history.clear();
    selected = pouring = hintFrom = hintTo = null;
    extraUsed = paused = showConfetti = false;
    moves = 0;
    maxTime = max(55, (55 + numColors * 12) - (level ~/ 10) * 2);
    timeLeft = maxTime;
    setState(() {});
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (paused) return;
      if (timeLeft > 0) {
        setState(() => timeLeft--);
      } else {
        t.cancel();
        SoundEngine.instance.lose();
        _showTimeUp();
      }
    });
  }

  bool _isDone(List<Color> b) => b.length == cap && b.every((c) => c == b.first);

  void _tapBottle(int i) {
    if (paused || pouring != null || _isDone(bottles[i])) return;
    if (i == frozenBottle && freezeMovesLeft > 0) {
      SoundEngine.instance.vibHeavy();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          duration: const Duration(milliseconds: 900),
          content: Text('❄️ Frozen! Make $freezeMovesLeft more moves to unlock.'),
        ),
      );
      return;
    }
    setState(() => hintFrom = hintTo = null);
    if (selected == null) {
      if (bottles[i].isNotEmpty) {
        SoundEngine.instance.vib();
        SoundEngine.instance.click();
        setState(() => selected = i);
      }
    } else if (selected == i) {
      SoundEngine.instance.click();
      setState(() => selected = null);
    } else {
      _pour(selected!, i);
    }
  }

  Future<void> _pour(int from, int to) async {
    final fb = bottles[from], tb = bottles[to];
    if (fb.isEmpty || tb.length >= cap) {
      setState(() => selected = null);
      return;
    }
    final top = fb.last;
    if (tb.isEmpty || tb.last == top) {
      history.add(bottles.map((b) => List<Color>.from(b)).toList());
      SoundEngine.instance.vib();
      SoundEngine.instance.pour();

      int moveCount = 0;
      for (int idx = fb.length - 1; idx >= 0 && fb[idx] == top && tb.length + moveCount < cap; idx--) {
        moveCount++;
      }

      if (from < _bottleKeys.length && to < _bottleKeys.length) {
        final stackBox = _stackKey.currentContext?.findRenderObject() as RenderBox?;
        final fromBox = _bottleKeys[from].currentContext?.findRenderObject() as RenderBox?;
        final toBox = _bottleKeys[to].currentContext?.findRenderObject() as RenderBox?;
        if (stackBox != null && fromBox != null && toBox != null) {
          final double w = bottles.length > 10 ? 46 : 56;
          _pourStart = stackBox.globalToLocal(fromBox.localToGlobal(Offset.zero));
          final toPos = stackBox.globalToLocal(toBox.localToGlobal(Offset.zero));
          _pourRight = _pourStart!.dx <= toPos.dx;
          final mouthX = toPos.dx + w / 2;
          _pourEnd = Offset(_pourRight ? (mouthX - w - 2) : (mouthX + 2), toPos.dy - 14);
          _pourColor = top;
        }
      }

      setState(() {
        pouring = from;
        _pourTarget = to;
        _pourMoveCount = moveCount;
      });
      await _pourCtrl.forward(from: 0);

      bool justCompleted = false;
      setState(() {
        while (fb.isNotEmpty && fb.last == top && tb.length < cap) {
          tb.add(fb.removeLast());
        }
        if (_isDone(tb)) {
          justCompleted = true;
          GameData.colorsSorted++;
        }
        moves++;
        if (freezeMovesLeft > 0) {
          freezeMovesLeft--;
          if (freezeMovesLeft == 0) frozenBottle = null;
        }
        selected = pouring = _pourTarget = null;
        _pourMoveCount = 0;
        _pourStart = _pourEnd = null;
      });

      if (justCompleted) {
        SoundEngine.instance.vibHeavy();
        SoundEngine.instance.bottleDone();
      }

      if (!_checkWin()) {
        _checkNoMoves();
      }
    } else {
      setState(() => selected = null);
    }
  }

  bool _hasValidMove() {
    for (int i = 0; i < bottles.length; i++) {
      if (bottles[i].isEmpty || _isDone(bottles[i])) continue;
      final top = bottles[i].last;
      for (int j = 0; j < bottles.length; j++) {
        if (i != j && bottles[j].length < cap && (bottles[j].isEmpty || bottles[j].last == top)) {
          return true;
        }
      }
    }
    return false;
  }

  void _checkNoMoves() {
    if (!_hasValidMove()) {
      SoundEngine.instance.vibHeavy();
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          backgroundColor: const Color(0xFF131B3E),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('No Moves Left! 🤯', textAlign: TextAlign.center),
          content: const Text('You are stuck! Add an extra tube or retry.', textAlign: TextAlign.center),
          actionsAlignment: MainAxisAlignment.center,
          actions: [
            TextButton(onPressed: () { Navigator.pop(context); _initLevel(); }, child: const Text('Retry')),
            if (!extraUsed)
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0284C7), foregroundColor: Colors.white),
                onPressed: () {
                  Navigator.pop(context);
                  _addTube();
                },
                child: const Text('+1 Tube'),
              ),
          ],
        ),
      );
    }
  }

  bool _checkWin() {
    for (final b in bottles) {
      if (b.isNotEmpty && !_isDone(b)) return false;
    }
    _timer?.cancel();
    SoundEngine.instance.vibHeavy();
    SoundEngine.instance.win();
    setState(() => showConfetti = true);
    _confettiCtrl.forward(from: 0);

    final elapsed = maxTime - timeLeft;
    final stars = timeLeft > maxTime * 0.5 ? 3 : (timeLeft > maxTime * 0.25 ? 2 : 1);
    final reward = widget.isChallenge ? 150 : 100;

    if (!widget.isChallenge && level >= GameData.level) {
      GameData.level = level + 1;
    }
    GameData.totalStars += stars;
    GameData.save();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF131B3E),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: Color(0xFF00E5FF), width: 2),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.workspace_premium, color: Colors.amber, size: 46),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(3, (i) => Icon(Icons.star_rounded, size: 42, color: i < stars ? Colors.amber : Colors.white24)),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFF7E22CE), Color(0xFFA855F7)]),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Text('LEVEL COMPLETED!', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
            ),
            const SizedBox(height: 6),
            const Text('Perfect!', style: TextStyle(color: Colors.amber, fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: Colors.white.withOpacity(0.06), borderRadius: BorderRadius.circular(14)),
              child: Column(
                children: [
                  Text('+$reward Coins 🪙', style: const TextStyle(color: Colors.amber, fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 4),
                  Text('Time: ${_fmt(elapsed)}   •   Moves: $moves', style: const TextStyle(color: Colors.white70)),
                ],
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF00B4D8),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                onPressed: () {
                  GameData.coins += reward;
                  GameData.save();
                  Navigator.pop(context);
                  setState(() => level++);
                  _initLevel();
                },
                child: const Text('NEXT LEVEL ➔', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFFB703),
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                onPressed: () {
                  AdManager.showRewarded(() {
                    GameData.coins += reward * 2;
                    GameData.save();
                    Navigator.pop(context);
                    setState(() => level++);
                    _initLevel();
                  });
                },
                icon: const Icon(Icons.ondemand_video_rounded),
                label: const Text('DOUBLE COINS x2 (Watch Ad)', style: TextStyle(fontWeight: FontWeight.w900)),
              ),
            ),
          ],
        ),
      ),
    );
    return true;
  }

  void _showTimeUp() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF131B3E),
        title: const Text("Time's Up! 😢", textAlign: TextAlign.center),
        content: const Text('Watch an Ad for +30s or Retry?', textAlign: TextAlign.center),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          TextButton(onPressed: () { Navigator.pop(context); _initLevel(); }, child: const Text('Retry')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF00E676), foregroundColor: Colors.black),
            onPressed: () {
              AdManager.showRewarded(() {
                Navigator.pop(context);
                setState(() => timeLeft = 30);
                _startTimer();
              }, context: context);
            },
            child: const Text('+30s (Ad)'),
          ),
        ],
      ),
    );
  }

  /// Power-up 0 ဖြစ်သွားရင် Coins (သို့) Ad တောင်းမယ့် Dialog
  void _showRefillDialog(String itemName, VoidCallback onGranted) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF131B3E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Out of $itemName!', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.bold)),
        content: Text('Buy +1 $itemName for 50 Coins or Watch an Ad for free?', textAlign: TextAlign.center),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          TextButton(
            onPressed: () {
              if (GameData.coins >= 50) {
                GameData.coins -= 50;
                GameData.save();
                Navigator.pop(context);
                onGranted();
              } else {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Not enough coins!')));
              }
            },
            child: const Text('50 🪙', style: TextStyle(color: Colors.amber, fontWeight: FontWeight.bold)),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF00E676), foregroundColor: Colors.black),
            onPressed: () {
              Navigator.pop(context);
              AdManager.showRewarded(onGranted);
            },
            icon: const Icon(Icons.play_circle_fill, size: 18),
            label: const Text('Watch Ad (Free)'),
          ),
        ],
      ),
    );
  }

  void _useUndo() {
    if (history.isEmpty) return;
    if (GameData.undoCount <= 0) {
      _showRefillDialog('Undo', () {
        setState(() {
          bottles = history.removeLast();
          selected = null;
        });
      });
      return;
    }
    GameData.undoCount--;
    GameData.save();
    SoundEngine.instance.click();
    setState(() {
      bottles = history.removeLast();
      selected = null;
    });
  }

  void _executeHint() {
    for (int i = 0; i < bottles.length; i++) {
      if (bottles[i].isEmpty || _isDone(bottles[i])) continue;
      final top = bottles[i].last;
      for (int j = 0; j < bottles.length; j++) {
        if (i != j && bottles[j].length < cap && (bottles[j].isEmpty || bottles[j].last == top)) {
          SoundEngine.instance.click();
          setState(() { hintFrom = i; hintTo = j; });
          return;
        }
      }
    }
  }

  void _useHint() {
    if (GameData.hintCount <= 0) {
      _showRefillDialog('Hint', _executeHint);
      return;
    }
    GameData.hintCount--;
    GameData.save();
    _executeHint();
  }

  void _executeAddTube() {
    SoundEngine.instance.click();
    setState(() {
      bottles.add([]);
      _bottleKeys.add(GlobalKey());
      extraUsed = true;
    });
  }

  void _addTube() {
    if (extraUsed) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Extra tube already used for this level!')));
      return;
    }
    if (GameData.tubeCount <= 0) {
      _showRefillDialog('+ Tube', _executeAddTube);
      return;
    }
    GameData.tubeCount--;
    GameData.save();
    _executeAddTube();
  }

  String _fmt(int s) => '${(s ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final theme = kThemes[GameData.selectedTheme];

    return Scaffold(
      body: Stack(
        key: _stackKey,
        children: [
          Container(
            decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: theme.bg)),
            child: Stack(
              children: [
                Positioned.fill(
                  child: IgnorePointer(
                    child: AnimatedBuilder(
                      animation: _waveCtrl,
                      builder: (_, __) => CustomPaint(
                        painter: _AmbientGlowPainter(_waveCtrl.value * 2 * pi, theme.accent),
                      ),
                    ),
                  ),
                ),
                SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          widget.isChallenge
                              ? (GameData.isMyanmar ? 'နေ့စဉ် စိန်ခေါ်မှု ⚡' : 'Daily Challenge ⚡')
                              : (GameData.isMyanmar ? 'အဆင့် $level' : 'Level $level'),
                          style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900),
                        ),
                        _pill(icon: Icons.monetization_on, iconColor: Colors.amber, text: '${GameData.coins}'),
                        IconButton(
                          icon: const Icon(Icons.pause_circle_filled, color: Color(0xFF38BDF8), size: 34),
                          onPressed: () => setState(() => paused = true),
                        ),
                      ],
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _pill(icon: Icons.timer, iconColor: const Color(0xFF38BDF8), text: _fmt(timeLeft)),
                      const SizedBox(width: 12),
                      _pill(icon: Icons.star_rounded, iconColor: Colors.amber, text: '3'),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.white24),
                    ),
                    child: Text(GameData.isMyanmar ? 'အရောင်တူများ စုထည့်ပါ' : 'Sort all colors',
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                  ),
                  Expanded(
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Wrap(
                          spacing: 18,
                          runSpacing: 32,
                          alignment: WrapAlignment.center,
                          children: List.generate(bottles.length, _buildTube),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _gameBtn(Icons.undo_rounded, 'Undo', GameData.undoCount, const Color(0xFF1E293B), _useUndo),
                        _gameBtn(Icons.lightbulb_rounded, 'Hint', GameData.hintCount, const Color(0xFFFF9F1C), _useHint),
                        _gameBtn(Icons.add_box_rounded, '+ Tube', GameData.tubeCount, const Color(0xFF0284C7), _addTube),
                      ],
                    ),
                  ),
                  if (_bannerReady && _bannerAd != null)
                    SizedBox(
                      height: _bannerAd!.size.height.toDouble(),
                      width: _bannerAd!.size.width.toDouble(),
                      child: AdWidget(ad: _bannerAd!),
                    ),
                ],
              ),
            ),
              ],
            ),
          ),

          // NATURAL POURING OVERLAY
          if (pouring != null && _pourStart != null && _pourEnd != null && _pourColor != null)
            IgnorePointer(
              child: AnimatedBuilder(
                animation: _pourCtrl,
                builder: (_, __) {
                  final t = _pourCtrl.value;
                  final double w = bottles.length > 10 ? 46 : 56;
                  final double h = bottles.length > 10 ? 142 : 170;

                  // ၁။ ပုလင်းရွှေ့ချိန် (အရင်သွား -> ခဏရပ် -> ပြန်လာ)
                  double moveT = t < 0.26 ? (t / 0.26) : (t > 0.76 ? (1 - (t - 0.76) / 0.24) : 1.0);
                  moveT = Curves.easeInOut.transform(moveT.clamp(0.0, 1.0));

                  // ၂။ ပုလင်းစောင်းချိန် (နှုတ်ခမ်းဝရောက်မှ စောင်းမယ်)
                  double tiltT = t < 0.20
                      ? 0.0
                      : (t < 0.36 ? (t - 0.20) / 0.16 : (t <= 0.70 ? 1.0 : (t < 0.84 ? 1 - (t - 0.70) / 0.14 : 0.0)));
                  tiltT = Curves.easeInOut.transform(tiltT.clamp(0.0, 1.0));

                  final pos = Offset.lerp(_pourStart!, _pourEnd!, moveT)!;
                  final angle = (_pourRight ? 1.25 : -1.25) * tiltT;
                  final showStream = t >= 0.30 && t <= 0.72;
                  final mouthX = _pourRight ? (_pourEnd!.dx + w + 2) : (_pourEnd!.dx - 2);

                  return Stack(
                    children: [
                      if (showStream)
                        Positioned(
                          left: mouthX - 3,
                          top: _pourEnd!.dy + 6,
                          child: Container(
                            width: 6,
                            height: h - 18,
                            decoration: BoxDecoration(
                              color: _pourColor,
                              borderRadius: BorderRadius.circular(6),
                              boxShadow: [BoxShadow(color: _pourColor!.withOpacity(0.75), blurRadius: 8)],
                            ),
                          ),
                        ),
                      Positioned(
                        left: pos.dx,
                        top: pos.dy,
                        child: Transform.rotate(
                          alignment: _pourRight ? Alignment.topRight : Alignment.topLeft,
                          angle: angle,
                          child: _buildTubeVisual(pouring!),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),

          // CONFETTI OVERLAY
          if (showConfetti)
            IgnorePointer(
              child: AnimatedBuilder(
                animation: _confettiCtrl,
                builder: (_, __) => CustomPaint(
                  size: MediaQuery.of(context).size,
                  painter: _ConfettiPainter(_confettiCtrl.value),
                ),
              ),
            ),

          // PAUSE OVERLAY
          if (paused)
            BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
              child: Container(
                color: Colors.black.withOpacity(0.65),
                alignment: Alignment.center,
                child: Container(
                  width: 280,
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: const Color(0xFF131B3E),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: theme.accent, width: 2),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.pause_rounded, size: 46, color: Colors.white),
                      const Text('PAUSED', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, letterSpacing: 2)),
                      const SizedBox(height: 18),
                      _pauseBtn(Icons.play_arrow_rounded, 'Resume', const Color(0xFF0284C7), () => setState(() => paused = false)),
                      _pauseBtn(Icons.refresh_rounded, 'Restart Level', const Color(0xFF1E293B), _initLevel),
                      _pauseBtn(Icons.home_rounded, 'Home', const Color(0xFF1E293B), () => Navigator.pop(context)),
                      _pauseBtn(Icons.settings, 'Settings', const Color(0xFF1E293B), () {
                        Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen()));
                      }),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

Widget _buildTube(int i) {
    final isPour = pouring == i;
    final isTarget = _pourTarget == i;
    return Opacity(
      opacity: isPour ? 0.0 : 1.0,
      child: GestureDetector(
        key: i < _bottleKeys.length ? _bottleKeys[i] : null,
        onTap: () => _tapBottle(i),
        child: isTarget
            ? AnimatedBuilder(animation: _pourCtrl, builder: (_, __) => _buildTubeVisual(i))
            : _buildTubeVisual(i),
      ),
    );
  }

  Widget _buildTubeVisual(int i) {
    final isSel = selected == i, isPour = pouring == i, isTarget = _pourTarget == i;
    final isHint = hintFrom == i || hintTo == i;
    final b = bottles[i];
    final done = pouring == null && _isDone(b);
    final isFrozen = i == frozenBottle && freezeMovesLeft > 0;
    final double w = bottles.length > 10 ? 46 : 56;
    final double h = bottles.length > 10 ? 142 : 170;
    final border = isFrozen
        ? const Color(0xFF38BDF8)
        : (done ? const Color(0xFF00E676) : (isHint ? Colors.amber : (isSel ? const Color(0xFF00E5FF) : Colors.white70)));

    final t = _pourCtrl.value;
    final drainProgress = ((t - 0.28) / 0.46).clamp(0.0, 1.0);
    final double drainUnits = isPour ? (_pourMoveCount * drainProgress) : 0.0;
    final double incomingUnits = isTarget ? (_pourMoveCount * drainProgress) : 0.0;
    double tiltAngle = 0.0;
    if (isPour) {
      double tiltT = t < 0.20
          ? 0.0
          : (t < 0.36 ? (t - 0.20) / 0.16 : (t <= 0.70 ? 1.0 : (t < 0.84 ? 1 - (t - 0.70) / 0.14 : 0.0)));
      tiltAngle = (_pourRight ? 1.25 : -1.25) * Curves.easeInOut.transform(tiltT.clamp(0.0, 1.0));
    }

    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.topCenter,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          transform: Matrix4.translationValues(0, (isSel && !isPour) ? -20 : 0, 0),
          width: w,
          height: h,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: isFrozen
                  ? [const Color(0xFF38BDF8).withOpacity(0.35), const Color(0xFF0284C7).withOpacity(0.2)]
                  : [Colors.white.withOpacity(0.16), Colors.white.withOpacity(0.04), Colors.black.withOpacity(0.22)],
            ),
            border: Border.all(color: border, width: (isSel || isHint || done || isFrozen) ? 2.8 : 1.8),
            borderRadius: const BorderRadius.vertical(bottom: Radius.circular(26), top: Radius.circular(8)),
            boxShadow: [
              BoxShadow(color: border.withOpacity(isSel || done ? 0.55 : 0.22), blurRadius: isSel ? 18 : 10),
            ],
          ),
          child: ClipRRect(
            borderRadius: const BorderRadius.vertical(bottom: Radius.circular(24), top: Radius.circular(6)),
            child: Stack(
              children: [
                AnimatedBuilder(
                  animation: _waveCtrl,
                  builder: (_, __) => CustomPaint(
                    size: Size(w, h),
                    painter: _LiquidPainter(
                      b,
                      cap,
                      _waveCtrl.value * 2 * pi,
                      isMystery: isMysteryLevel,
                      drainUnits: drainUnits,
                      incomingColor: isTarget ? _pourColor : null,
                      incomingUnits: incomingUnits,
                      tiltAngle: tiltAngle,
                    ),
                  ),
                ),
                Positioned(
                  left: 5,
                  top: 10,
                  bottom: 16,
                  child: Container(
                    width: 5,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(6),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.white.withOpacity(0.38), Colors.white.withOpacity(0.06)],
                      ),
                    ),
                  ),
                ),
                if (isFrozen)
                  Container(
                    color: const Color(0xFF0EA5E9).withOpacity(0.45),
                    alignment: Alignment.center,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.ac_unit_rounded, color: Colors.white, size: 24),
                        Text('$freezeMovesLeft', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                      ],
                    ),
                  ),
                if (done)
                  Center(
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(color: Colors.black.withOpacity(0.45), shape: BoxShape.circle),
                      child: const Icon(Icons.check, color: Color(0xFF00E676), size: 22),
                    ),
                  ),
              ],
            ),
          ),
        ),
        Positioned(
          top: (isSel && !isPour) ? -25 : -5,
          child: Container(
            width: w + 8,
            height: 9,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.white.withOpacity(0.45), Colors.white.withOpacity(0.12), Colors.white.withOpacity(0.3)],
              ),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: border, width: 1.5),
            ),
          ),
        ),
        if (done)
          Positioned(
            top: -17,
            child: Container(
              width: w * 0.58,
              height: 14,
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFFF59E0B), Color(0xFFB45309)]),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                border: Border.all(color: const Color(0xFFFFD166), width: 1.5),
              ),
            ),
          ),
      ],
    );
  }

  Widget _gameBtn(IconData icon, String label, int count, Color c, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 96,
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: c,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white24),
              boxShadow: [BoxShadow(color: c.withOpacity(0.45), blurRadius: 10)],
            ),
            child: Column(
              children: [
                Icon(icon, color: Colors.white, size: 24),
                const SizedBox(height: 2),
                Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
              ],
            ),
          ),
          Positioned(
            top: -6,
            right: -6,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: const BoxDecoration(color: Color(0xFFFF2E63), shape: BoxShape.circle),
              child: Text(count > 0 ? '$count' : 'AD', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _pauseBtn(IconData icon, String text, Color c, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: SizedBox(
        width: double.infinity,
        child: ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: c,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 12),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          onPressed: onTap,
          icon: Icon(icon),
          label: Text(text, style: const TextStyle(fontWeight: FontWeight.bold)),
        ),
      ),
    );
  }
}

class _LiquidPainter extends CustomPainter {
  final List<Color> colors;
  final int cap;
  final double phase;
  final bool isMystery;
  final double drainUnits;
  final Color? incomingColor;
  final double incomingUnits;
  final double tiltAngle;

  _LiquidPainter(
    this.colors,
    this.cap,
    this.phase, {
    this.isMystery = false,
    this.drainUnits = 0.0,
    this.incomingColor,
    this.incomingUnits = 0.0,
    this.tiltAngle = 0.0,
  });

  Paint _gradPaint(Color base, Rect rect) => Paint()
    ..shader = LinearGradient(
      begin: Alignment.centerLeft,
      end: Alignment.centerRight,
      colors: [
        Color.lerp(base, Colors.white, 0.22)!,
        base,
        Color.lerp(base, Colors.black, 0.26)!,
      ],
    ).createShader(rect);

  void _drawTopWave(Canvas canvas, Size size, double bY, double tY, Color base, double slope) {
    final rect = Rect.fromLTRB(0, tY - slope.abs(), size.width, bY + 1);
    final paint = _gradPaint(base, rect);
    final path = Path()..moveTo(0, bY + 1);
    final rim = Path();
    for (double x = 0; x <= size.width; x++) {
      final norm = (x - size.width / 2) / (size.width / 2);
      final y = tY + norm * slope + sin((x / size.width * 2 * pi) + phase) * 2.5;
      path.lineTo(x, y);
      if (x == 0) {
        rim.moveTo(x, y);
      } else {
        rim.lineTo(x, y);
      }
    }
    path..lineTo(size.width, bY + 1)..close();
    canvas.drawPath(path, paint);
    canvas.drawPath(
      rim,
      Paint()
        ..color = Colors.white.withOpacity(0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final h = (size.height - 16) / cap;
    final maxVisible = max(0.0, colors.length - drainUnits);
    final topIdx = maxVisible.ceil() - 1;
    final hasIncoming = incomingColor != null && incomingUnits > 0.01;
    final slope = (tiltAngle * 11.0).clamp(-14.0, 14.0);

    for (int i = 0; i <= topIdx && i < colors.length; i++) {
      final topUnit = min((i + 1).toDouble(), maxVisible);
      final bY = size.height - i * h;
      final tY = size.height - topUnit * h;
      final isHidden = isMystery && i < colors.length - 1;
      final base = isHidden ? const Color(0xFF1E293B) : colors[i];
      final isTopLayer = i == topIdx && !hasIncoming;

      if (!isTopLayer) {
        final rect = Rect.fromLTRB(0, tY, size.width, bY + 1);
        canvas.drawRect(rect, _gradPaint(base, rect));
        canvas.drawLine(
          Offset(0, tY),
          Offset(size.width, tY),
          Paint()..color = Colors.white.withOpacity(0.14)..strokeWidth = 1,
        );
        if (isHidden) {
          final tp = TextPainter(
            text: const TextSpan(
              text: '?',
              style: TextStyle(color: Colors.white70, fontSize: 16, fontWeight: FontWeight.w900),
            ),
            textDirection: TextDirection.ltr,
          )..layout();
          tp.paint(canvas, Offset((size.width - tp.width) / 2, tY + (h - tp.height) / 2));
        }
      } else {
        _drawTopWave(canvas, size, bY, tY, base, slope);
      }
    }

    if (hasIncoming) {
      final startUnit = colors.length.toDouble();
      final endUnit = min(cap.toDouble(), startUnit + incomingUnits);
      final bY = size.height - startUnit * h;
      final tY = size.height - endUnit * h;
      _drawTopWave(canvas, size, bY, tY, incomingColor!, 0.0);
    }
  }

  @override
  bool shouldRepaint(covariant _LiquidPainter old) => true;
}

class _AmbientGlowPainter extends CustomPainter {
  final double phase;
  final Color accent;
  _AmbientGlowPainter(this.phase, this.accent);

  @override
  void paint(Canvas canvas, Size size) {
    final rng = Random(77);
    for (int i = 0; i < 22; i++) {
      final bx = rng.nextDouble() * size.width;
      final by = rng.nextDouble() * size.height;
      final r = 1.5 + rng.nextDouble() * 2.5;
      final dx = sin(phase + i) * 8;
      final dy = cos(phase + i * 0.7) * 8;
      final p = Paint()
        ..color = (i % 2 == 0 ? accent : Colors.white).withOpacity(0.14 + (sin(phase + i) + 1) * 0.08);
      canvas.drawCircle(Offset(bx + dx, by + dy), r, p);
    }
  }

  @override
  bool shouldRepaint(covariant _AmbientGlowPainter old) => true;
}

class _ConfettiPainter extends CustomPainter {
  final double progress;
  final Random _rng = Random(42);
  final List<Color> _c = [const Color(0xFFFF2E63), const Color(0xFF00E5FF), const Color(0xFF00E676), const Color(0xFFFFD166), const Color(0xFFE879F9)];
  _ConfettiPainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    for (int i = 0; i < 60; i++) {
      final x = _rng.nextDouble() * size.width + sin(progress * 10 + i) * 20;
      final y = (progress * size.height * 1.4 * (0.6 + _rng.nextDouble() * 0.8)) - _rng.nextDouble() * 180;
      if (y > 0 && y < size.height) {
        final p = Paint()..color = _c[i % _c.length].withOpacity((1 - progress).clamp(0.0, 1.0));
        canvas.save();
        canvas.translate(x, y);
        canvas.rotate(progress * 8 + i);
        canvas.drawRect(const Rect.fromLTWH(-4, -4, 8, 12), p);
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter old) => true;
}

/// ================= 4. SHOP TAB (THEMES, HINTS, MORE + REMOVE ADS) =================
class ShopTab extends StatefulWidget {
  final VoidCallback onRefresh;
  const ShopTab({super.key, required this.onRefresh});

  @override
  State<ShopTab> createState() => _ShopTabState();
}

class _ShopTabState extends State<ShopTab> {
  int subTab = 0;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Shop', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
                _pill(icon: Icons.monetization_on, iconColor: Colors.amber, text: '${GameData.coins}'),
              ],
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _tabChip('Themes', 0),
              const SizedBox(width: 8),
              _tabChip('Hints', 1),
              const SizedBox(width: 8),
              _tabChip('More', 2),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: subTab == 0
                ? GridView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      childAspectRatio: 0.72,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 12,
                    ),
                    itemCount: kThemes.length,
                    itemBuilder: (_, i) {
                      final t = kThemes[i];
                      final owned = GameData.unlockedThemes.contains('$i');
                      final eq = GameData.selectedTheme == i;
                      return GestureDetector(
                        onTap: () {
                          if (owned) {
                            GameData.selectedTheme = i;
                            GameData.save();
                            SoundEngine.instance.click();
                            setState(() {});
                            widget.onRefresh();
                          } else if (GameData.coins >= t.price) {
                            GameData.coins -= t.price;
                            GameData.unlockedThemes.add('$i');
                            GameData.selectedTheme = i;
                            GameData.save();
                            SoundEngine.instance.win();
                            setState(() {});
                            widget.onRefresh();
                          } else {
                            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Not enough coins!')));
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(colors: t.bg),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: eq ? const Color(0xFF00E676) : t.accent, width: eq ? 2.5 : 1.5),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Icon(Icons.science_rounded, color: t.accent, size: 42),
                              Text(t.name, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                              Text(
                                eq ? '✔ Equipped' : (owned ? 'Use' : '${t.price} 🪙'),
                                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: eq ? const Color(0xFF00E676) : Colors.amber),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  )
                : subTab == 1
                    ? ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          _buyTile('5x Hints Pack 💡', 200, () { GameData.hintCount += 5; }),
                          _buyTile('5x Undo Pack ↩️', 150, () { GameData.undoCount += 5; }),
                          _buyTile('3x Extra Tubes 🧪', 300, () { GameData.tubeCount += 3; }),
                        ],
                      )
                    : ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(16)),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text('Free +50 Coins 🪙', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                                ElevatedButton(
                                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF00E676), foregroundColor: Colors.black),
                                  onPressed: () {
                                    AdManager.showRewarded(() {
                                      GameData.coins += 50;
                                      GameData.save();
                                      SoundEngine.instance.win();
                                      setState(() {});
                                      widget.onRefresh();
                                    }, context: context);
                                  },
                                  child: const Text('Watch Ad', style: TextStyle(fontWeight: FontWeight.bold)),
                                ),
                              ],
                            ),
                          ),
                          _buyTile('Starter Bundle (5 Hints + 5 Undo + 2 Tubes)', 500, () {
                            GameData.hintCount += 5;
                            GameData.undoCount += 5;
                            GameData.tubeCount += 2;
                          }),
                        ],
                      ),
          ),
          
        ],
      ),
    );
  }

  Widget _tabChip(String title, int i) {
    final active = subTab == i;
    return GestureDetector(
      onTap: () => setState(() => subTab = i),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        decoration: BoxDecoration(color: active ? const Color(0xFF0284C7) : Colors.white12, borderRadius: BorderRadius.circular(20)),
        child: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _buyTile(String title, int price, VoidCallback grant) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(16)),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(child: Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold))),
          const SizedBox(width: 8),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.amber, foregroundColor: Colors.black),
            onPressed: () {
              if (GameData.coins >= price) {
                GameData.coins -= price;
                grant();
                GameData.save();
                SoundEngine.instance.win();
                setState(() {});
                widget.onRefresh();
              } else {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Not enough coins!')));
              }
            },
            child: Text('$price 🪙', style: const TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}

/// ================= 5. DAILY REWARD (ACTUAL 7-DAY REWARDS) =================
class DailyRewardDialog extends StatelessWidget {
  final VoidCallback onClaimed;
  const DailyRewardDialog({super.key, required this.onClaimed});

  void _grantReward(BuildContext context) {
    String msg = '';
    switch (GameData.dailyDay) {
      case 1:
        GameData.coins += 100;
        msg = 'Day 1 Claimed: +100 Coins 🪙';
        break;
      case 2:
        GameData.coins += 150;
        msg = 'Day 2 Claimed: +150 Coins 🪙';
        break;
      case 3:
        GameData.hintCount += 1;
        msg = 'Day 3 Claimed: +1 Hint 💡';
        break;
      case 4:
        GameData.coins += 250;
        msg = 'Day 4 Claimed: +250 Coins 🪙';
        break;
      case 5:
        GameData.undoCount += 3;
        msg = 'Day 5 Claimed: +3 Undo ↩️';
        break;
      case 6:
        GameData.coins += 500;
        msg = 'Day 6 Claimed: +500 Coins 🪙';
        break;
      case 7:
        if (!GameData.unlockedThemes.contains('2')) {
          GameData.unlockedThemes.add('2');
          msg = 'Day 7 Claimed: Galaxy Theme Unlocked! 🌌';
        } else {
          GameData.coins += 1000;
          msg = 'Day 7 Claimed: +1000 Bonus Coins! 🪙';
        }
        break;
    }
    GameData.dailyDay = (GameData.dailyDay % 7) + 1;
    GameData.lastDailyDate = DateTime.now().toIso8601String().substring(0, 10);
    GameData.save();
    SoundEngine.instance.win();
    onClaimed();
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final rewards = ['100 🪙', '150 🪙', '1 Hint', '250 🪙', '3 Undo', '500 🪙'];

    return AlertDialog(
      backgroundColor: const Color(0xFF131B3E),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(color: Color(0xFF38BDF8), width: 2),
      ),
      title: const Column(
        children: [
          Text('Daily Reward', style: TextStyle(color: Colors.amber, fontWeight: FontWeight.w900, fontSize: 22)),
          SizedBox(height: 4),
          Text('Login every day to get amazing rewards!', style: TextStyle(fontSize: 12, color: Colors.white70)),
        ],
      ),
      content: SizedBox(
        width: 300,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
                childAspectRatio: 0.9,
              ),
              itemCount: 6,
              itemBuilder: (_, i) {
                final day = i + 1;
                final active = day == GameData.dailyDay;
                return Container(
                  decoration: BoxDecoration(
                    color: active ? const Color(0xFF065F46) : Colors.white10,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: active ? const Color(0xFF00E676) : Colors.white24, width: active ? 2 : 1),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('Day $day', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 4),
                      const Icon(Icons.monetization_on, color: Colors.amber, size: 22),
                      const SizedBox(height: 4),
                      Text(rewards[i], style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900)),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFF4C1D95), Color(0xFF7E22CE)]),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: GameData.dailyDay == 7 ? const Color(0xFF00E676) : Colors.amber, width: GameData.dailyDay == 7 ? 2.5 : 1),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.card_giftcard_rounded, color: Colors.amber, size: 30),
                  SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Day 7', style: TextStyle(fontSize: 12, color: Colors.amber)),
                      Text('Galaxy Theme Skin', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: GameData.canClaimDaily ? const Color(0xFF00E676) : Colors.white24,
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                onPressed: GameData.canClaimDaily ? () => _grantReward(context) : null,
                child: Text(GameData.canClaimDaily ? 'Claim' : 'Claimed Today ✔',
                    style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// ================= 6. SETTINGS SCREEN =================
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  static const String _privacyUrl = 'https://kok75522727-beep.github.io/color_sort_puzzle/privacy.html';
  static const String _contactEmail = 'kok75522727@gmail.com';

  void _cycleTheme() {
    final unlocked = GameData.unlockedThemes.map(int.parse).toList()..sort();
    if (unlocked.length <= 1) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(GameData.isMyanmar ? 'Shop မှာ Theme အသစ်များ ဝယ်ယူနိုင်ပါသည်' : 'Unlock more themes in the Shop!')),
      );
      return;
    }
    final curIdx = unlocked.indexOf(GameData.selectedTheme);
    final nextIdx = unlocked[(curIdx + 1) % unlocked.length];
    setState(() => GameData.selectedTheme = nextIdx);
    GameData.save();
    SoundEngine.instance.click();
  }

  @override
  Widget build(BuildContext context) {
    final theme = kThemes[GameData.selectedTheme];
    final isMy = GameData.isMyanmar;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: theme.bg)),
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                children: [
                  IconButton(icon: const Icon(Icons.arrow_back_ios_new), onPressed: () => Navigator.pop(context)),
                  Text(isMy ? 'ဆက်တင်များ' : 'Settings', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
                ],
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(14),
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                  color: const Color(0xFF131B3E),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: theme.accent.withOpacity(0.45), width: 1.5),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(isMy ? 'ကစားသမား မှတ်တမ်း' : 'YOUR STATS',
                        style: TextStyle(color: theme.accent, fontWeight: FontWeight.w900, letterSpacing: 1.5, fontSize: 13)),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        _statBox('🏆', '${GameData.levelsSolved}', isMy ? 'အောင်မြင်မှု' : 'Solved'),
                        const SizedBox(width: 8),
                        _statBox('🔥', '${GameData.bestStreak}', isMy ? 'ဆက်တိုက်နိုင်' : 'Best Streak'),
                        const SizedBox(width: 8),
                        _statBox('💧', '${GameData.colorsSorted}', isMy ? 'အရောင်စီပြီး' : 'Sorted'),
                        const SizedBox(width: 8),
                        _statBox('⭐', '${GameData.totalStars}', isMy ? 'ကြယ်စုစုပေါင်း' : 'Stars'),
                      ],
                    ),
                  ],
                ),
              ),
              _card([
                SwitchListTile(
                  secondary: const Icon(Icons.volume_up, color: Color(0xFF38BDF8)),
                  title: Text(isMy ? 'အသံ (Sound)' : 'Sound'),
                  value: SoundEngine.instance.sfxOn,
                  onChanged: (v) {
                    setState(() => SoundEngine.instance.sfxOn = v);
                    if (v) SoundEngine.instance.click();
                    GameData.save();
                  },
                ),
                SwitchListTile(
                  secondary: const Icon(Icons.music_note, color: Color(0xFF38BDF8)),
                  title: Text(isMy ? 'နောက်ခံသီချင်း (Music)' : 'Music'),
                  value: SoundEngine.instance.musicOn,
                  onChanged: (v) async {
                    await SoundEngine.instance.setMusic(v);
                    setState(() {});
                    GameData.save();
                  },
                ),
                SwitchListTile(
                  secondary: const Icon(Icons.vibration, color: Color(0xFF38BDF8)),
                  title: Text(isMy ? 'တုန်ခါမှု (Vibration)' : 'Vibration'),
                  value: SoundEngine.instance.vibOn,
                  onChanged: (v) {
                    setState(() => SoundEngine.instance.vibOn = v);
                    if (v) SoundEngine.instance.vib();
                    GameData.save();
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.language, color: Color(0xFF38BDF8)),
                  title: Text(isMy ? 'ဘာသာစကား' : 'Language'),
                  trailing: Text(isMy ? 'မြန်မာ 🇲🇲' : 'English 🇺🇸', style: const TextStyle(color: Colors.amber, fontWeight: FontWeight.bold)),
                  onTap: () {
                    SoundEngine.instance.click();
                    setState(() => GameData.isMyanmar = !GameData.isMyanmar);
                    GameData.save();
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.palette_outlined, color: Color(0xFF38BDF8)),
                  title: Text(isMy ? 'အပြင်အဆင် (Theme)' : 'Theme'),
                  trailing: Text(theme.name, style: const TextStyle(color: Colors.amber, fontWeight: FontWeight.bold)),
                  onTap: _cycleTheme,
                ),
                ListTile(
                  leading: const Icon(Icons.cloud_done, color: Color(0xFF00E676)),
                  title: Text(isMy ? 'မှတ်တမ်းသိမ်းမည်' : 'Save Progress'),
                  trailing: const Icon(Icons.check_circle, color: Color(0xFF00E676)),
                  onTap: () async {
                    SoundEngine.instance.click();
                    await GameData.save();
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(isMy
                            ? 'မှတ်တမ်းသိမ်းပြီးပါပြီ (Lv.${GameData.level} • ${GameData.coins} 🪙)'
                            : 'Progress Saved! (Lv.${GameData.level} • ${GameData.coins} 🪙)'),
                      ),
                    );
                  },
                ),
                SwitchListTile(
                  secondary: const Icon(Icons.notifications, color: Color(0xFF00E676)),
                  title: Text(isMy ? 'အသိပေးချက်များ' : 'Notifications'),
                  value: GameData.notificationsOn,
                  onChanged: (v) {
                    SoundEngine.instance.click();
                    setState(() => GameData.notificationsOn = v);
                    GameData.save();
                  },
                ),
              ]),
              const SizedBox(height: 16),
              _card([
                ListTile(
                  leading: const Icon(Icons.help_outline, color: Colors.white70),
                  title: Text(isMy ? 'ကစားနည်း' : 'How to Play'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _info(
                    context,
                    isMy ? 'ကစားနည်း' : 'How to Play',
                    isMy
                        ? 'ပုလင်းတစ်လုံးကို နှိပ်ပြီး အပေါ်ဆုံးအရောင်ကို ရွေးပါ။ ထို့နောက် အရောင်တူ (သို့) ပုလင်းအလွတ်ထဲသို့ လောင်းထည့်ပါ။ ပုလင်းတစ်လုံးလျှင် အရောင်တစ်မျိုးတည်း ဖြစ်အောင် စီနိုင်ပါက အနိုင်ရပါမည်။'
                        : 'Tap a tube to pick up the top color, then tap another tube to pour. You can only pour onto the same color or into an empty tube. Group all matching colors into one tube to win!',
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.privacy_tip_outlined, color: Colors.white70),
                  title: Text(isMy ? 'ကိုယ်ရေးလုံခြုံမှု မူဝါဒ' : 'Privacy Policy'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _info(
                    context,
                    'Privacy Policy',
                    'Your game progress is stored locally on your device. Ads are served via Google AdMob.\n\nPolicy URL:\n$_privacyUrl',
                    copyText: _privacyUrl,
                    copyLabel: 'Copy Link',
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.mail_outline, color: Colors.white70),
                  title: Text(isMy ? 'ဆက်သွယ်ရန်' : 'Contact Us'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _info(
                    context,
                    'Contact Us',
                    'Support Email:\n$_contactEmail',
                    copyText: _contactEmail,
                    copyLabel: 'Copy Email',
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.star_rate_rounded, color: Colors.amber),
                  title: Text(isMy ? 'ကြယ်ပေးမည် (Rate Us)' : 'Rate Us'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _info(
                    context,
                    'Rate Color Pour ⭐',
                    isMy
                        ? 'Color Pour ဂိမ်းကို ကြိုက်နှစ်သက်ပါက Play Store မှာ ကြယ် ၅ ပွင့် ပေးပြီး အားပေးနိုင်ပါတယ်!'
                        : 'Enjoying Color Pour? Please rate us 5 stars on Google Play Store!',
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.share_rounded, color: Color(0xFF00E5FF)),
                  title: Text(isMy ? 'သူငယ်ချင်းဆီ မျှဝေမည်' : 'Share with Friends'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    const msg = 'Play Color Pour Puzzle Master! Sort colors, relax & challenge 10,000+ levels!';
                    Clipboard.setData(const ClipboardData(text: msg));
                    SoundEngine.instance.click();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(isMy ? 'မျှဝေရန် စာသား Copy ကူးပြီးပါပြီ!' : 'Invite message copied to clipboard!')),
                    );
                  },
                ),
              ]),
            ],
          ),
        ),
      ),
    );
  }

  Widget _card(List<Widget> children) => Container(
        decoration: BoxDecoration(
          color: const Color(0xFF131B3E),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white12),
        ),
        child: Column(children: children),
      );

  void _info(BuildContext ctx, String t, String msg, {String? copyText, String? copyLabel}) {
    SoundEngine.instance.click();
    showDialog(
      context: ctx,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF131B3E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(t, style: const TextStyle(fontWeight: FontWeight.bold)),
        content: Text(msg),
        actions: [
          if (copyText != null)
            TextButton(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: copyText));
                Navigator.pop(ctx);
                ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text('Copied: $copyText')));
              },
              child: Text(copyLabel ?? 'Copy', style: const TextStyle(color: Colors.amber)),
            ),
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('OK')),
        ],
      ),
    );
  }

  Widget _statBox(String emoji, String val, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        decoration: BoxDecoration(color: Colors.white.withOpacity(0.06), borderRadius: BorderRadius.circular(14)),
        child: Column(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 18)),
            const SizedBox(height: 2),
            Text(val, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
            Text(label, style: const TextStyle(fontSize: 10, color: Colors.white60), overflow: TextOverflow.ellipsis),
          ],
        ),
      ),
    );
  }
}

/// ================= 7. RANK & EVENTS TABS =================
class RankTab extends StatelessWidget {
  const RankTab({super.key});

  @override
  Widget build(BuildContext context) {
    final leaders = [
      ('NeonKing', 210),
      ('AlexPro', 168),
      ('LunaSort', 142),
      ('CyberFox', 118),
      ('MasterKai', 95),
      ('AquaPulse', 76),
      ('ZenDrop', 54),
      ('PixelWave', 38),
      ('StarLight', 24),
      ('You', GameData.level),
      ('NovaStar', 10),
      ('Rookie77', 4),
    ]..sort((a, b) => b.$2.compareTo(a.$2));

    return SafeArea(
      child: Column(
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text('Leaderboard 🏆', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              itemCount: leaders.length,
              itemBuilder: (_, i) {
                final item = leaders[i];
                final isMe = item.$1 == 'You';
                final medal = i == 0 ? '🥇 ' : (i == 1 ? '🥈 ' : (i == 2 ? '🥉 ' : '#${i + 1}   '));
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: isMe ? const Color(0xFF0284C7).withOpacity(0.38) : Colors.white.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: isMe ? const Color(0xFF00E5FF) : Colors.white12, width: isMe ? 1.8 : 1),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('$medal${item.$1}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      Text('Lv.${item.$2}', style: const TextStyle(color: Colors.amber, fontWeight: FontWeight.w900)),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class EventsTab extends StatelessWidget {
  final VoidCallback onRefresh;
  const EventsTab({super.key, required this.onRefresh});

  @override
  Widget build(BuildContext context) {
    final isMy = GameData.isMyanmar;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(
            child: Text(isMy ? 'အထူးပွဲများ ⭐' : 'Special Events ⭐',
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFF4C1D95), Color(0xFF7E22CE)]),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: Colors.amber, width: 1.5),
            ),
            child: Column(
              children: [
                const Icon(Icons.casino_rounded, color: Colors.amber, size: 54),
                const SizedBox(height: 8),
                const Text('Lucky Spin Wheel', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
                Text(isMy ? 'လှည့်ပြီး +200 Coins အထိ ရယူပါ!' : 'Spin to win up to +200 Coins!',
                    style: const TextStyle(color: Colors.white70)),
                const SizedBox(height: 14),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.amber,
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: () {
                    AdManager.showRewarded(() {
                      final prize = [20, 50, 100, 200][Random().nextInt(4)];
                      GameData.coins += prize;
                      GameData.save();
                      SoundEngine.instance.win();
                      onRefresh();
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('You won +$prize Coins! 🎉')));
                    }, context: context);
                  },
                  child: const Text('SPIN NOW (AD)', style: TextStyle(fontWeight: FontWeight.w900)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          Text(isMy ? 'နေ့စဉ် မစ်ရှင်များ 🎯' : 'DAILY MISSIONS 🎯',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, letterSpacing: 1.2, color: Color(0xFF00E5FF))),
          const SizedBox(height: 10),
          _missionCard(
            context: context,
            title: isMy ? 'ဒီနေ့ အဆင့် ၃ ဆင့် အနိုင်ယူပါ' : 'Win 3 Levels Today',
            current: GameData.dailyWins,
            target: 3,
            reward: 100,
            claimed: GameData.dailyMission1Claimed,
            onClaim: () {
              GameData.coins += 100;
              GameData.dailyMission1Claimed = true;
              GameData.save();
              SoundEngine.instance.win();
              onRefresh();
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Mission Completed: +100 Coins! 🪙')));
            },
          ),
          const SizedBox(height: 12),
          _missionCard(
            context: context,
            title: isMy ? 'ဒီနေ့ အဆင့် ၇ ဆင့် အနိုင်ယူပါ' : 'Win 7 Levels Today',
            current: GameData.dailyWins,
            target: 7,
            reward: 250,
            claimed: GameData.dailyMission2Claimed,
            onClaim: () {
              GameData.coins += 250;
              GameData.dailyMission2Claimed = true;
              GameData.save();
              SoundEngine.instance.win();
              onRefresh();
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Mission Completed: +250 Coins! 🪙')));
            },
          ),
        ],
      ),
    );
  }

  Widget _missionCard({
    required BuildContext context,
    required String title,
    required int current,
    required int target,
    required int reward,
    required bool claimed,
    required VoidCallback onClaim,
  }) {
    final progress = (current / target).clamp(0.0, 1.0);
    final canClaim = current >= target && !claimed;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF131B3E),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: canClaim ? const Color(0xFF00E676) : Colors.white12, width: 1.5),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 8,
                    backgroundColor: Colors.white12,
                    valueColor: const AlwaysStoppedAnimation(Color(0xFF00E5FF)),
                  ),
                ),
                const SizedBox(height: 4),
                Text('${min(current, target)} / $target', style: const TextStyle(fontSize: 12, color: Colors.white60)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: claimed ? Colors.white12 : (canClaim ? const Color(0xFF00E676) : Colors.amber.withOpacity(0.25)),
              foregroundColor: claimed ? Colors.white54 : (canClaim ? Colors.black : Colors.amber),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            onPressed: canClaim ? onClaim : null,
            child: Text(
              claimed ? 'Done ✔' : (canClaim ? 'Claim +$reward' : '+$reward 🪙'),
              style: const TextStyle(fontWeight: FontWeight.w900),
            ),
          ),
        ],
      ),
    );
  }
}

/// ================= HELPER WIDGET =================
Widget _pill({required IconData icon, required Color iconColor, required String text, Widget? trailing}) {
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    decoration: BoxDecoration(
      color: const Color(0xFF16214D),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: Colors.white24),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: iconColor, size: 18),
        const SizedBox(width: 6),
        Text(text, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
        if (trailing != null) ...[const SizedBox(width: 6), trailing],
      ],
    ),
  );
}