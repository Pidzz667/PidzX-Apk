import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:shizuku_api_plugin/shizuku_api.dart';

const blue = Color(0xFF36BDFB);
const bg = Color(0xFF080D17);

void main() => runApp(const PidzX());

class PidzX extends StatelessWidget {
  const PidzX({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'PIDZX Ultimate',
    theme: ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: bg,
      colorScheme: ColorScheme.fromSeed(seedColor: blue, brightness: Brightness.dark),
      useMaterial3: true,
    ),
    home: const PixelPage(),
  );
}

class PixelPage extends StatefulWidget {
  const PixelPage({super.key});
  @override
  State<PixelPage> createState() => _PixelPageState();
}

class _PixelPageState extends State<PixelPage> with SingleTickerProviderStateMixin {
  final api = ShizukuApi();
  late final AnimationController glow = AnimationController(vsync: this, duration: const Duration(seconds: 3))..repeat(reverse: true);
  bool binder = false, granted = false, busy = false, pixel = false;
  int percent = 65;
  int? physicalW, physicalH;
  String device = 'Mendeteksi perangkat...', current = 'Belum dibaca', status = 'Shizuku belum terhubung';
  String? error;

  @override
  void initState() {
    super.initState();
    _load();
    _loadDevice();
    refresh();
  }

  @override
  void dispose() { glow.dispose(); super.dispose(); }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() { percent = p.getInt('pixel_percent') ?? 65; pixel = p.getBool('pixel_active') ?? false; });
  }

  Future<void> _loadDevice() async {
    try {
      final a = await DeviceInfoPlugin().androidInfo;
      if (mounted) setState(() => device = '${a.manufacturer} ${a.model} • Android ${a.version.release}');
    } catch (_) { if (mounted) setState(() => device = 'Info perangkat tidak tersedia'); }
  }

  Future<void> refresh() async {
    try {
      final b = await api.pingBinder() ?? false;
      final g = b ? (await api.checkPermission() ?? false) : false;
      if (!mounted) return;
      setState(() {
        binder = b; granted = g;
        status = !b ? 'Shizuku tidak aktif' : g ? 'ADB aktif • Izin diberikan' : 'Menunggu izin PIDZX';
      });
      if (g) await readResolution();
    } catch (e) {
      if (mounted) setState(() { binder = false; granted = false; status = 'Shizuku belum siap'; error = '$e'; });
    }
  }

  Future<String> runShell(String command) async {
    if (!binder) throw Exception('Shizuku tidak aktif. Jalankan Shizuku terlebih dahulu.');
    if (!granted) throw Exception('Izin Shizuku belum diberikan kepada PIDZX.');
    return await api.runCommand(command) ?? '';
  }

  Future<void> connect() async {
    setState(() { busy = true; error = null; });
    try {
      if (!(await api.pingBinder() ?? false)) {
        _toast('Buka Shizuku dan mulai layanan melalui Wireless Debugging.');
        return;
      }
      final ok = await api.checkPermission() ?? false;
      final accepted = ok || (await api.requestPermission() ?? false);
      await refresh();
      _toast(accepted ? 'Izin Shizuku diberikan.' : 'Izin belum diberikan.');
    } catch (e) { _toast('Gagal menghubungkan: $e'); }
    finally { if (mounted) setState(() => busy = false); }
  }

  Future<void> readResolution() async {
    try {
      final out = await runShell('wm size');
      final p = RegExp(r'Physical size:\s*(\d+)x(\d+)').firstMatch(out);
      final o = RegExp(r'Override size:\s*(\d+)x(\d+)').firstMatch(out);
      final m = p ?? o;
      if (m == null) throw Exception('Output resolusi tidak dikenal: $out');
      if (p != null) {
        physicalW = int.parse(p.group(1)!);
        physicalH = int.parse(p.group(2)!);
      }
      final active = o ?? p!;
      if (mounted) setState(() {
        current = '${active.group(1)} × ${active.group(2)}';
        pixel = o != null;
      });
    } catch (e) { if (mounted) setState(() => error = '$e'); }
  }

  Future<void> applyPixel() async {
    if (busy) return;
    setState(() { busy = true; error = null; });
    try {
      final out = await runShell('wm size');
      final m = RegExp(r'Physical size:\s*(\d+)x(\d+)').firstMatch(out);
      if (m == null) throw Exception('Resolusi fisik tidak terbaca: $out');
      final w = int.parse(m.group(1)!);
      final h = int.parse(m.group(2)!);
      final nw = (w * percent / 100).round();
      final nh = (h * percent / 100).round();
      if (nw < 320 || nh < 480) throw Exception('Resolusi terlalu rendah. Naikkan persentase.');
      await runShell('wm size ${nw}x$nh');
      final check = await runShell('wm size');
      if (!check.contains('Override size: ${nw}x$nh')) throw Exception('Android belum mengonfirmasi perubahan: $check');
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('pixel_percent', percent);
      await prefs.setBool('pixel_active', true);
      if (mounted) setState(() { physicalW = w; physicalH = h; current = '$nw × $nh'; pixel = true; });
      _toast('Pixel Mode diterapkan: ${nw}×$nh');
    } catch (e) {
      if (mounted) setState(() => error = '$e');
      _toast('Gagal menerapkan Pixel Mode: $e');
    } finally { if (mounted) setState(() => busy = false); }
  }

  Future<void> restore() async {
    if (busy) return;
    setState(() { busy = true; error = null; });
    try {
      await runShell('wm size reset');
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('pixel_active', false);
      if (mounted) setState(() { pixel = false; current = 'Resolusi bawaan'; });
      await readResolution();
      _toast('Resolusi bawaan Android dipulihkan.');
    } catch (e) {
      if (mounted) setState(() => error = '$e');
      _toast('Gagal memulihkan: $e');
    } finally { if (mounted) setState(() => busy = false); }
  }

  void _toast(String s) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s), behavior: SnackBarBehavior.floating));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(child: Stack(children: [
      AnimatedBuilder(animation: glow, builder: (_, __) => Positioned(
        top: -140 + glow.value * 25, right: -90,
        child: Container(width: 280, height: 280, decoration: BoxDecoration(shape: BoxShape.circle, color: blue.withOpacity(.05), boxShadow: [BoxShadow(color: blue.withOpacity(.15), blurRadius: 85, spreadRadius: 22)])),
      )),
      ListView(padding: const EdgeInsets.fromLTRB(18, 16, 18, 28), children: [
        Row(children: [
          Container(width: 46, height: 46, decoration: BoxDecoration(gradient: const LinearGradient(colors: [blue, Color(0xFF1455D9)]), borderRadius: BorderRadius.circular(15)), child: const Icon(Icons.grid_4x4, size: 27)),
          const SizedBox(width: 12),
          const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('PIDZX ULTIMATE', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 19, letterSpacing: 1.2)),
            Text('ADB PIXEL DISPLAY CONTROL', style: TextStyle(color: blue, fontSize: 9, letterSpacing: 1.3)),
          ]),
          const Spacer(),
          IconButton(onPressed: refresh, icon: const Icon(Icons.refresh, color: blue)),
        ]),
        const SizedBox(height: 22),
        _card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('DEVICE PROFILE', style: TextStyle(color: blue, fontWeight: FontWeight.bold, letterSpacing: 1.2, fontSize: 10)),
          const SizedBox(height: 8),
          Text(device, style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 5),
          Text('Resolusi aktif: $current', style: const TextStyle(color: Colors.white60, fontSize: 12)),
        ])),
        const SizedBox(height: 12),
        _card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(granted ? Icons.verified : Icons.warning_amber, color: granted ? Colors.greenAccent : Colors.orangeAccent),
            const SizedBox(width: 8),
            Expanded(child: Text(status, style: const TextStyle(fontWeight: FontWeight.bold))),
          ]),
          const SizedBox(height: 10),
          SizedBox(width: double.infinity, child: FilledButton(
            onPressed: busy ? null : connect,
            style: FilledButton.styleFrom(backgroundColor: blue, foregroundColor: Colors.black),
            child: Text(busy ? 'MEMPROSES...' : 'CONNECT SHIZUKU / REQUEST ACCESS'),
          )),
          const Text('Install dan jalankan Shizuku dahulu. Android 11+ dapat memulainya melalui Wireless Debugging.', style: TextStyle(color: Colors.white54, fontSize: 10, height: 1.4)),
        ])),
        const SizedBox(height: 18),
        const Text('PIXEL DISPLAY MODE', style: TextStyle(color: blue, fontWeight: FontWeight.w900, letterSpacing: 1.5)),
        const SizedBox(height: 6),
        const Text('Menurunkan logical display size Android dengan perintah wm size melalui akses ADB Shizuku.', style: TextStyle(color: Colors.white54, fontSize: 11, height: 1.5)),
        const SizedBox(height: 12),
        _card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Expanded(child: Text('Resolusi relatif', style: TextStyle(fontWeight: FontWeight.bold))),
            Text('$percent%', style: const TextStyle(color: blue, fontSize: 20, fontWeight: FontWeight.w900)),
          ]),
          Slider(value: percent.toDouble(), min: 50, max: 90, divisions: 8, activeColor: blue, label: '$percent%', onChanged: (v) async {
            setState(() => percent = v.round());
            final p = await SharedPreferences.getInstance(); await p.setInt('pixel_percent', percent);
          }),
          Wrap(spacing: 6, children: [50, 60, 65, 70, 75, 80, 90].map((v) => ChoiceChip(label: Text('$v%'), selected: percent == v, onSelected: (_) async {
            setState(() => percent = v);
            final p = await SharedPreferences.getInstance(); await p.setInt('pixel_percent', v);
          })).toList()),
          const SizedBox(height: 8),
          Text(physicalW != null && physicalH != null ? 'Perkiraan hasil: ${(physicalW! * percent / 100).round()} × ${(physicalH! * percent / 100).round()}' : 'Hubungkan Shizuku untuk membaca resolusi asli.', style: const TextStyle(color: Colors.white60, fontSize: 11)),
          const SizedBox(height: 14),
          SizedBox(width: double.infinity, child: FilledButton.icon(
            onPressed: busy || !granted ? null : applyPixel,
            icon: const Icon(Icons.grid_on),
            label: Text(busy ? 'APPLYING...' : 'APPLY PIXEL MODE'),
            style: FilledButton.styleFrom(backgroundColor: blue, foregroundColor: Colors.black, padding: const EdgeInsets.symmetric(vertical: 14)),
          )),
          const SizedBox(height: 8),
          SizedBox(width: double.infinity, child: OutlinedButton.icon(
            onPressed: busy || !granted ? null : restore,
            icon: const Icon(Icons.restart_alt),
            label: const Text('RESTORE ORIGINAL RESOLUTION'),
          )),
          if (pixel) const Padding(padding: EdgeInsets.only(top: 9), child: Text('● PIXEL MODE ACTIVE', style: TextStyle(color: Colors.greenAccent, fontSize: 10, fontWeight: FontWeight.bold))),
        ])),
        if (error != null) ...[
          const SizedBox(height: 12),
          _card(Text(error!, style: const TextStyle(color: Colors.redAccent, fontSize: 11))),
        ],
        const SizedBox(height: 14),
        _card(const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('CATATAN PENTING', style: TextStyle(color: Colors.orangeAccent, fontWeight: FontWeight.w900)),
          SizedBox(height: 8),
          Text('Perubahan wm size berlaku ke seluruh layar Android, bukan khusus Free Fire. Aplikasi lain, teks, dan tombol juga ikut berubah ukuran. Game bisa merender ulang lalu menskalakan gambar; efek pixel kotak-kotak tidak dijamin sama di semua HP.', style: TextStyle(color: Colors.white60, fontSize: 11, height: 1.5)),
          SizedBox(height: 8),
          Text('Gunakan Restore jika tampilan tidak nyaman. Jika PIDZX terhapus saat override aktif, jalankan perintah `wm size reset` dari Shizuku/ADB. Fitur ini tidak mengubah tekstur, shader, FPS internal, atau sensitivitas game.', style: TextStyle(color: Colors.white60, fontSize: 11, height: 1.5)),
        ])),
      ]),
    ])),
  );

  Widget _card(Widget child) => Container(
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(
      color: const Color(0xFF111A29),
      borderRadius: BorderRadius.circular(19),
      border: Border.all(color: Colors.white.withOpacity(.08)),
      boxShadow: [BoxShadow(color: blue.withOpacity(.035), blurRadius: 20)],
    ),
    child: child,
  );
}
