import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

const blue = Color(0xFF22B8FF);
const bg = Color(0xFF070B14);
const channel = MethodChannel('pidzx/game_apps');

void main() => runApp(const PidzXApp());

class PidzXApp extends StatelessWidget {
  const PidzXApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'PIDZX Ultimate',
        theme: ThemeData(
          brightness: Brightness.dark,
          scaffoldBackgroundColor: bg,
          colorScheme: ColorScheme.fromSeed(
            seedColor: blue,
            brightness: Brightness.dark,
          ),
          useMaterial3: true,
        ),
        home: const MainPage(),
      );
}

class MainPage extends StatefulWidget {
  const MainPage({super.key});

  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage>
    with TickerProviderStateMixin {
  int tab = 0;
  String deviceName = 'Mendeteksi perangkat...';
  String ramText = 'Memeriksa RAM...';
  bool freeFireInstalled = false;
  bool freeFireMaxInstalled = false;
  bool loading = true;
  late final AnimationController ambient = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 5),
  )..repeat(reverse: true);

  @override
  void initState() {
    super.initState();
    _loadDevice();
    _detectGames();
  }

  @override
  void dispose() {
    ambient.dispose();
    super.dispose();
  }

  Future<void> _loadDevice() async {
    try {
      final info = await DeviceInfoPlugin().androidInfo;
      final stats = await channel.invokeMapMethod<String, dynamic>('deviceStats');
      if (!mounted) return;
      setState(() {
        deviceName =
            '${info.manufacturer} ${info.model} • Android ${info.version.release}';
        ramText = (stats?['ram'] ?? 'RAM tidak tersedia').toString();
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        deviceName = 'Informasi perangkat tidak tersedia';
        ramText = 'RAM tidak tersedia';
      });
    }
  }

  Future<void> _detectGames() async {
    try {
      final result =
          await channel.invokeMapMethod<String, dynamic>('detectGames');
      if (!mounted) return;
      setState(() {
        freeFireInstalled = result?['com.dts.freefireth'] == true;
        freeFireMaxInstalled = result?['com.dts.freefiremax'] == true;
        loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _launchGame(String packageName, String name) async {
    try {
      final ok = await channel.invokeMethod<bool>(
        'launchGame',
        {'package': packageName},
      );
      if (ok != true) _message('$name tidak ditemukan di perangkat.');
    } on PlatformException catch (e) {
      _message('Gagal membuka game: ${e.message ?? e.code}');
    } catch (_) {
      _message('Tidak dapat membuka game.');
    }
  }

  void _message(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF17263A),
      ),
    );
  }

  Future<void> _openSystemSetting(String method, String label) async {
    try {
      await channel.invokeMethod(method);
    } catch (_) {
      _message('Pengaturan $label tidak dapat dibuka di perangkat ini.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _home(),
      const TrainingPage(),
      ToolsPage(deviceName: deviceName, ramText: ramText),
      _settings(),
    ];

    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            AnimatedBuilder(
              animation: ambient,
              builder: (_, __) => Positioned(
                top: -130 + ambient.value * 25,
                right: -100,
                child: Container(
                  width: 280,
                  height: 280,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: blue.withOpacity(.05),
                    boxShadow: [
                      BoxShadow(
                        color: blue.withOpacity(.13),
                        blurRadius: 90,
                        spreadRadius: 25,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Column(
              children: [
                _header(),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 350),
                    transitionBuilder: (child, animation) => FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(.035, 0),
                          end: Offset.zero,
                        ).animate(animation),
                        child: child,
                      ),
                    ),
                    child: KeyedSubtree(
                      key: ValueKey(tab),
                      child: pages[tab],
                    ),
                  ),
                ),
                _bottomNav(),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _header() => Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
        child: Row(
          children: [
            Container(
              width: 43,
              height: 43,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                gradient: const LinearGradient(
                  colors: [blue, Color(0xFF1764FF)],
                ),
                boxShadow: [
                  BoxShadow(color: blue.withOpacity(.25), blurRadius: 18),
                ],
              ),
              child: const Icon(Icons.bolt, color: Colors.white, size: 28),
            ),
            const SizedBox(width: 11),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'PIDZX',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2,
                  ),
                ),
                Text(
                  'ULTIMATE GAME COMPANION',
                  style: TextStyle(
                    fontSize: 8,
                    color: blue,
                    letterSpacing: 1.4,
                  ),
                ),
              ],
            ),
            const Spacer(),
            const Icon(Icons.shield_moon_outlined, color: blue),
          ],
        ),
      );

  Widget _home() => ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 20),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(25),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF123B63),
                  Color(0xFF10182B),
                  Color(0xFF0A101D),
                ],
              ),
              border: Border.all(color: blue.withOpacity(.35)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'READY TO PLAY?',
                  style: TextStyle(
                    color: blue,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 2,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Make every session\nfeel smoother.',
                  style: TextStyle(
                    fontSize: 27,
                    height: 1.1,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  deviceName,
                  style: const TextStyle(color: Colors.white60, fontSize: 11),
                ),
                const SizedBox(height: 5),
                Text(
                  ramText,
                  style: const TextStyle(color: Colors.white54, fontSize: 10),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: _gameButton(
                        'FREE FIRE',
                        'com.dts.freefireth',
                        freeFireInstalled,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _gameButton(
                        'FREE FIRE MAX',
                        'com.dts.freefiremax',
                        freeFireMaxInstalled,
                      ),
                    ),
                  ],
                ),
                if (loading)
                  const Padding(
                    padding: EdgeInsets.only(top: 12),
                    child: LinearProgressIndicator(color: blue),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const _SectionTitle('QUICK ACCESS'),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _quickCard(
                  Icons.tune,
                  'TOOLS',
                  'Pengaturan & rekomendasi',
                  () => setState(() => tab = 2),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _quickCard(
                  Icons.track_changes,
                  'TRAINING',
                  'Latihan refleks',
                  () => setState(() => tab = 1),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          const _InfoCard(
            icon: Icons.info_outline,
            title: 'Tentang PIDZX',
            body:
                'PIDZX menyediakan profil dan panduan optimasi. Android tidak mengizinkan aplikasi biasa mengubah grafik, resolusi, FPS, atau sensitivitas internal Free Fire secara langsung.',
          ),
        ],
      );

  Widget _gameButton(String name, String pkg, bool installed) => InkWell(
        onTap: () => _launchGame(pkg, name),
        borderRadius: BorderRadius.circular(15),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 8),
          decoration: BoxDecoration(
            color: blue.withOpacity(.14),
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: blue.withOpacity(.5)),
          ),
          child: Column(
            children: [
              Icon(
                name == 'FREE FIRE'
                    ? Icons.local_fire_department
                    : Icons.flash_on,
                color: blue,
                size: 25,
              ),
              const SizedBox(height: 6),
              Text(
                name,
                textAlign: TextAlign.center,
                style:
                    const TextStyle(fontSize: 10, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 3),
              Text(
                installed ? 'TERDETEKSI • BUKA' : 'BELUM TERDETEKSI',
                style: const TextStyle(color: blue, fontSize: 8),
              ),
            ],
          ),
        ),
      );

  Widget _quickCard(
    IconData icon,
    String title,
    String subtitle,
    VoidCallback onTap,
  ) =>
      InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(17),
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: const Color(0xFF111A2A),
            borderRadius: BorderRadius.circular(17),
            border: Border.all(color: Colors.white10),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: blue, size: 25),
              const SizedBox(height: 9),
              Text(title,
                  style: const TextStyle(fontWeight: FontWeight.w900)),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: const TextStyle(color: Colors.white54, fontSize: 10),
              ),
            ],
          ),
        ),
      );

  Widget _settings() => ListView(
        padding: const EdgeInsets.all(18),
        children: [
          const _SectionTitle('DEVICE & SYSTEM'),
          const SizedBox(height: 12),
          _InfoCard(
            icon: Icons.phone_android,
            title: 'Perangkat terdeteksi',
            body: deviceName,
          ),
          const SizedBox(height: 10),
          _InfoCard(
            icon: Icons.memory,
            title: 'Memori',
            body: ramText,
          ),
          const SizedBox(height: 10),
          _actionTile(
            Icons.display_settings,
            'Pengaturan layar Android',
            'Buka pengaturan refresh rate atau tampilan jika tersedia',
            () => _openSystemSetting('openDisplaySettings', 'layar'),
          ),
          _actionTile(
            Icons.do_not_disturb_on_outlined,
            'Jangan Ganggu',
            'Buka pengaturan Do Not Disturb',
            () => _openSystemSetting('openDndSettings', 'Jangan Ganggu'),
          ),
          const SizedBox(height: 12),
          const _InfoCard(
            icon: Icons.verified_user_outlined,
            title: 'Safe gaming',
            body:
                'PIDZX tidak memakai cheat, injector, root, atau mengubah file Free Fire.',
          ),
        ],
      );

  Widget _actionTile(
    IconData icon,
    String title,
    String subtitle,
    VoidCallback onTap,
  ) =>
      Card(
        color: const Color(0xFF111A2A),
        child: ListTile(
          leading: Icon(icon, color: blue),
          title: Text(title),
          subtitle: Text(subtitle),
          trailing: const Icon(Icons.open_in_new, color: Colors.white54),
          onTap: onTap,
        ),
      );

  Widget _bottomNav() => Container(
        padding: const EdgeInsets.fromLTRB(8, 9, 8, 12),
        decoration: BoxDecoration(
          color: const Color(0xFF0D1421),
          border: Border(
            top: BorderSide(color: Colors.white.withOpacity(.06)),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _navItem(Icons.home_rounded, 'Home', 0),
            _navItem(Icons.track_changes, 'Training', 1),
            _navItem(Icons.tune, 'Tools', 2),
            _navItem(Icons.settings, 'Settings', 3),
          ],
        ),
      );

  Widget _navItem(IconData icon, String label, int index) => InkWell(
        onTap: () => setState(() => tab = index),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: tab == index ? blue : Colors.white38),
              Text(
                label,
                style: TextStyle(
                  fontSize: 9,
                  color: tab == index ? blue : Colors.white38,
                ),
              ),
            ],
          ),
        ),
      );
}

class ToolsPage extends StatefulWidget {
  final String deviceName;
  final String ramText;

  const ToolsPage({
    super.key,
    required this.deviceName,
    required this.ramText,
  });

  @override
  State<ToolsPage> createState() => _ToolsPageState();
}

class _ToolsPageState extends State<ToolsPage>
    with TickerProviderStateMixin {
  bool dragAssist = false;
  bool smoothScreen = false;
  bool smoothFps = false;
  bool lowGraphics = false;
  bool cleanGuide = false;

  double dragPercent = 80;
  double fireButton = 48;
  double lookAround = 120;
  double dpi = 480;

  late final AnimationController pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void initState() {
    super.initState();
    _loadSaved();
  }

  @override
  void dispose() {
    pulse.dispose();
    super.dispose();
  }

  Future<void> _loadSaved() async {
    final p = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      dragAssist = p.getBool('tool_drag') ?? false;
      smoothScreen = p.getBool('tool_screen') ?? false;
      smoothFps = p.getBool('tool_fps') ?? false;
      lowGraphics = p.getBool('tool_low_graphics') ?? false;
      cleanGuide = p.getBool('tool_clean') ?? false;
      dragPercent = p.getDouble('tool_drag_percent') ?? 80;
      fireButton = p.getDouble('tool_fire') ?? 48;
      lookAround = p.getDouble('tool_look') ?? 120;
      dpi = p.getDouble('tool_dpi') ?? 480;
    });
  }

  Future<void> _save(String key, Object value) async {
    final p = await SharedPreferences.getInstance();
    if (value is bool) await p.setBool(key, value);
    if (value is double) await p.setDouble(key, value);
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF17263A),
      ),
    );
  }

  int _ramGb() {
    final match = RegExp(r'/\s*(\d+)\s*MB').firstMatch(widget.ramText);
    if (match == null) return 4;
    return (int.tryParse(match.group(1) ?? '') ?? 4096) ~/ 1024;
  }

  Map<String, int> _recommendation() {
    final ram = _ramGb();
    final isSamsung = widget.deviceName.toLowerCase().contains('samsung');
    if (ram >= 8) {
      return {
        'fire': isSamsung ? 52 : 50,
        'look': 125,
        'dpi': 480,
        'general': 95,
      };
    }
    if (ram >= 6) {
      return {'fire': 48, 'look': 118, 'dpi': 440, 'general': 92};
    }
    return {'fire': 44, 'look': 110, 'dpi': 400, 'general': 88};
  }

  void _applyRecommendation() {
    final r = _recommendation();
    setState(() {
      fireButton = r['fire']!.toDouble();
      lookAround = r['look']!.toDouble();
      dpi = r['dpi']!.toDouble();
    });
    _save('tool_fire', fireButton);
    _save('tool_look', lookAround);
    _save('tool_dpi', dpi);
    pulse.forward(from: 0);
    _toast(
      'Rekomendasi dimuat. Masukkan nilainya manual di pengaturan Free Fire/Android.',
    );
  }

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 22),
        children: [
          const _SectionTitle('PIDZX PERFORMANCE TOOLS'),
          const SizedBox(height: 6),
          const Text(
            'Aktifkan profil dan atur rekomendasi. Setiap sakelar menyimpan preferensi di PIDZX, bukan mengubah file internal Free Fire.',
            style: TextStyle(color: Colors.white54, fontSize: 11, height: 1.5),
          ),
          const SizedBox(height: 14),
          _toolSwitch(
            icon: Icons.touch_app,
            title: 'Drag Assist 80%',
            description:
                'Profil latihan drag. Nilai 80% adalah target bantuan visual, bukan pengubah sensitivitas game otomatis.',
            value: dragAssist,
            onChanged: (v) {
              setState(() => dragAssist = v);
              _save('tool_drag', v);
              if (v) pulse.forward(from: 0);
            },
          ),
          if (dragAssist)
            _sliderCard(
              title: 'Drag intensity',
              value: dragPercent,
              min: 10,
              max: 100,
              suffix: '%',
              description: 'Atur target drag sesuai kenyamanan jari.',
              onChanged: (v) {
                setState(() => dragPercent = v);
                _save('tool_drag_percent', v);
              },
            ),
          _toolSwitch(
            icon: Icons.display_settings,
            title: 'Smooth Screen',
            description:
                'Profil untuk mengingatkan penggunaan refresh rate tertinggi yang stabil melalui pengaturan layar Android.',
            value: smoothScreen,
            onChanged: (v) {
              setState(() => smoothScreen = v);
              _save('tool_screen', v);
              if (v) _openDisplaySettings();
            },
          ),
          _toolSwitch(
            icon: Icons.speed,
            title: 'Smooth FPS',
            description:
                'Aktifkan profil pengingat FPS stabil. Pilihan FPS sebenarnya tetap di menu grafis Free Fire.',
            value: smoothFps,
            onChanged: (v) {
              setState(() => smoothFps = v);
              _save('tool_fps', v);
              if (v) _showFpsGuide();
            },
          ),
          _toolSwitch(
            icon: Icons.low_priority,
            title: 'Low Graphics / Burik',
            description:
                'Panduan menurunkan kualitas grafis dan efek di dalam Free Fire agar beban perangkat lebih ringan.',
            value: lowGraphics,
            onChanged: (v) {
              setState(() => lowGraphics = v);
              _save('tool_low_graphics', v);
              if (v) _showLowGraphicsGuide();
            },
          ),
          _toolSwitch(
            icon: Icons.cleaning_services_outlined,
            title: 'Clean Guide',
            description:
                'Panduan membersihkan file sementara melalui pengaturan Android. Tidak menghapus data atau cache game otomatis.',
            value: cleanGuide,
            onChanged: (v) {
              setState(() => cleanGuide = v);
              _save('tool_clean', v);
              if (v) _showCleanGuide();
            },
          ),
          const SizedBox(height: 17),
          Row(
            children: [
              const Expanded(
                child: _SectionTitle('SENSITIVITY RECOMMENDATION'),
              ),
              AnimatedBuilder(
                animation: pulse,
                builder: (_, child) => Transform.scale(
                  scale: 1 + pulse.value * .08,
                  child: child,
                ),
                child: const Icon(Icons.auto_awesome, color: blue),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _InfoCard(
            icon: Icons.phone_android,
            title: 'Device profile',
            body: '${widget.deviceName}\n${widget.ramText}\n'
                'Rekomendasi dihitung dari model dan RAM yang terbaca. Ini titik awal, bukan angka ajaib.',
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _applyRecommendation,
              icon: const Icon(Icons.auto_fix_high),
              label: const Text('BUAT REKOMENDASI HP INI'),
              style: FilledButton.styleFrom(
                backgroundColor: blue,
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
          const SizedBox(height: 10),
          _sliderCard(
            title: 'Tombol Tembak',
            value: fireButton,
            min: 20,
            max: 100,
            suffix: '%',
            description:
                'Ukuran tombol tembak yang disarankan. Terapkan manual di pengaturan HUD Free Fire.',
            onChanged: (v) {
              setState(() => fireButton = v);
              _save('tool_fire', v);
            },
          ),
          _sliderCard(
            title: 'Lihat Sekitar',
            value: lookAround,
            min: 50,
            max: 200,
            suffix: '',
            description:
                'Nilai sensitivitas lihat sekitar yang disarankan. Sesuaikan lagi berdasarkan kontrol kamu.',
            onChanged: (v) {
              setState(() => lookAround = v);
              _save('tool_look', v);
            },
          ),
          _sliderCard(
            title: 'DPI',
            value: dpi,
            min: 320,
            max: 600,
            suffix: '',
            description:
                'Saran skala DPI Android. Mengubah DPI sistem tidak dilakukan otomatis oleh PIDZX.',
            onChanged: (v) {
              setState(() => dpi = v);
              _save('tool_dpi', v);
            },
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _copySettings,
            icon: const Icon(Icons.copy),
            label: const Text('SALIN REKOMENDASI'),
          ),
          const SizedBox(height: 12),
          const _InfoCard(
            icon: Icons.warning_amber_rounded,
            title: 'Batasan Android',
            body:
                'Aplikasi biasa tidak bisa memaksa Free Fire memakai resolusi rendah, mengubah file konfigurasi game, mengatur FPS internal, atau menyuntikkan sensitivitas. Pengaturan grafis dan HUD harus diterapkan dari dalam game. Hindari aplikasi yang meminta akses root atau menjanjikan auto-headshot.',
          ),
        ],
      );

  Widget _toolSwitch({
    required IconData icon,
    required String title,
    required String description,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) =>
      AnimatedContainer(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOut,
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
        decoration: BoxDecoration(
          color: value
              ? const Color(0xFF102B40)
              : const Color(0xFF111A2A),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: value ? blue.withOpacity(.65) : Colors.white10,
          ),
          boxShadow: value
              ? [BoxShadow(color: blue.withOpacity(.10), blurRadius: 18)]
              : [],
        ),
        child: Row(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: value ? blue.withOpacity(.2) : Colors.white10,
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(icon, color: value ? blue : Colors.white54),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: const TextStyle(
                      color: Colors.white54,
                      fontSize: 10,
                      height: 1.4,
                    ),
                  ),
                  if (value)
                    const Padding(
                      padding: EdgeInsets.only(top: 5),
                      child: Text(
                        'PROFIL AKTIF',
                        style: TextStyle(
                          color: blue,
                          fontSize: 9,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Switch(
              value: value,
              activeColor: blue,
              onChanged: onChanged,
            ),
          ],
        ),
      );

  Widget _sliderCard({
    required String title,
    required double value,
    required double min,
    required double max,
    required String suffix,
    required String description,
    required ValueChanged<double> onChanged,
  }) =>
      Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: const Color(0xFF111A2A),
          borderRadius: BorderRadius.circular(17),
          border: Border.all(color: Colors.white10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(title,
                      style: const TextStyle(fontWeight: FontWeight.w800)),
                ),
                Text(
                  '${value.round()}$suffix',
                  style: const TextStyle(
                    color: blue,
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
            Slider(
              value: value.clamp(min, max),
              min: min,
              max: max,
              divisions: (max - min).round(),
              activeColor: blue,
              onChanged: onChanged,
            ),
            Text(
              description,
              style: const TextStyle(
                color: Colors.white54,
                fontSize: 10,
                height: 1.4,
              ),
            ),
          ],
        ),
      );

  Future<void> _openDisplaySettings() async {
    try {
      await channel.invokeMethod('openDisplaySettings');
    } catch (_) {
      _toast('Pengaturan layar tidak tersedia di perangkat ini.');
    }
  }

  void _showFpsGuide() => _guideDialog(
        'Smooth FPS',
        'Buka Free Fire → Settings → Display/Graphics. Pilih pengaturan grafis yang stabil dan aktifkan High FPS hanya jika tersedia serta perangkat tidak cepat panas.',
      );

  void _showLowGraphicsGuide() => _guideDialog(
        'Low Graphics / Burik',
        'Di Free Fire buka Settings → Graphics. Pilih Smooth, turunkan Shadow dan High Resolution bila opsinya tersedia, lalu gunakan FPS yang stabil. PIDZX tidak mengubah resolusi game secara langsung.',
      );

  void _showCleanGuide() => _guideDialog(
        'Clean Guide',
        'Buka Pengaturan Android → Aplikasi → Free Fire → Penyimpanan → Hapus cache. Jangan pilih Hapus data karena dapat menghapus data lokal dan mengharuskan login ulang.',
      );

  void _guideDialog(String title, String body) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF121C2D),
        title: Text(title),
        content: Text(body, style: const TextStyle(height: 1.5)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('MENGERTI'),
          ),
        ],
      ),
    );
  }

  Future<void> _copySettings() async {
    final text = 'PIDZX SENSITIVITY PROFILE\n'
        'Device: ${widget.deviceName}\n'
        'Tombol Tembak: ${fireButton.round()}%\n'
        'Lihat Sekitar: ${lookAround.round()}\n'
        'DPI (saran): ${dpi.round()}\n'
        'Drag Assist: ${dragPercent.round()}%\n'
        'Terapkan manual di Free Fire/Android.';
    await Clipboard.setData(ClipboardData(text: text));
    _toast('Rekomendasi berhasil disalin.');
  }
}

class TrainingPage extends StatefulWidget {
  const TrainingPage({super.key});

  @override
  State<TrainingPage> createState() => _TrainingPageState();
}

class _TrainingPageState extends State<TrainingPage> {
  int hits = 0;
  int taps = 0;
  Offset target = const Offset(.5, .35);

  void _moveTarget() {
    target = Offset(
      .12 + (taps * 37 % 75) / 100,
      .18 + (taps * 23 % 55) / 100,
    );
  }

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.all(18),
        children: [
          const _SectionTitle('REFLEX TRAINING'),
          const SizedBox(height: 8),
          const Text(
            'Mini-game latihan ketepatan sentuhan. Bukan pengubah aim Free Fire.',
            style: TextStyle(color: Colors.white54, fontSize: 11),
          ),
          const SizedBox(height: 14),
          Container(
            height: 330,
            decoration: BoxDecoration(
              color: const Color(0xFF101B2B),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: blue.withOpacity(.3)),
            ),
            child: LayoutBuilder(
              builder: (context, box) => Stack(
                children: [
                  Positioned.fill(child: CustomPaint(painter: _GridPainter())),
                  Positioned.fill(
                    child: GestureDetector(
                      behavior: HitTestBehavior.translucent,
                      onTap: () => setState(() => taps++),
                    ),
                  ),
                  Positioned(
                    left: target.dx * (box.maxWidth - 54),
                    top: target.dy * (box.maxHeight - 54),
                    child: GestureDetector(
                      onTap: () => setState(() {
                        taps++;
                        hits++;
                        _moveTarget();
                      }),
                      child: Container(
                        width: 54,
                        height: 54,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: blue.withOpacity(.16),
                          border: Border.all(color: blue, width: 3),
                        ),
                        child: const Icon(Icons.gps_fixed, color: Colors.white),
                      ),
                    ),
                  ),
                  const Positioned(
                    left: 12,
                    top: 12,
                    child: Text(
                      'TAP TARGET',
                      style: TextStyle(color: blue, fontSize: 10),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _metric('HITS', '$hits')),
              const SizedBox(width: 8),
              Expanded(child: _metric('TAPS', '$taps')),
              const SizedBox(width: 8),
              Expanded(
                child: _metric(
                  'ACCURACY',
                  '${taps == 0 ? 0 : (hits * 100 / taps).round()}%',
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => setState(() {
              hits = 0;
              taps = 0;
              target = const Offset(.5, .35);
            }),
            icon: const Icon(Icons.refresh),
            label: const Text('RESET'),
          ),
        ],
      );

  Widget _metric(String label, String value) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFF121C2D),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Text(label,
                style: const TextStyle(color: Colors.white54, fontSize: 9)),
            Text(
              value,
              style: const TextStyle(
                color: blue,
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
          ],
        ),
      );
}

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = blue.withOpacity(.07)
      ..strokeWidth = 1;
    for (double x = 0; x < size.width; x += 25) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += 25) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) => Text(
        text,
        style: const TextStyle(
          color: blue,
          fontWeight: FontWeight.w900,
          letterSpacing: 1.3,
          fontSize: 12,
        ),
      );
}

class _InfoCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;

  const _InfoCard({
    required this.icon,
    required this.title,
    required this.body,
  });

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF111A2A),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.white10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: blue),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              body,
              style: const TextStyle(
                color: Colors.white60,
                height: 1.5,
                fontSize: 12,
              ),
            ),
          ],
        ),
      );
}
