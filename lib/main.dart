import 'dart:async';
import 'dart:io';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

const blue = Color(0xFF35B9FF);
const bg = Color(0xFF070B14);
const panel = Color(0xFF111B2B);
const native = MethodChannel('pidzx/game_apps');

void main() => runApp(const PidzXApp());

class PidzXApp extends StatelessWidget {
  const PidzXApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'PIDZX ULTIMATE',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: bg,
      colorScheme: ColorScheme.fromSeed(seedColor: blue, brightness: Brightness.dark),
      useMaterial3: true,
    ),
    home: const Shell(),
  );
}

class GameInfo {
  final String name, packageName;
  final IconData icon;
  const GameInfo(this.name, this.packageName, this.icon);
}
const games = [
  GameInfo('Free Fire', 'com.dts.freefireth', Icons.local_fire_department),
  GameInfo('Free Fire MAX', 'com.dts.freefiremax', Icons.whatshot),
];

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override State<Shell> createState() => _ShellState();
}
class _ShellState extends State<Shell> with TickerProviderStateMixin {
  int tab = 0;
  bool loadingGames = true;
  Map<String, dynamic> installed = {};
  Map<String, dynamic> device = {};
  String ping = 'Belum dites';
  bool pingBusy = false;
  late final AnimationController ambient = AnimationController(vsync: this, duration: const Duration(seconds: 6))..repeat(reverse: true);
  late final AnimationController intro = AnimationController(vsync: this, duration: const Duration(milliseconds: 1000))..forward();

  @override void initState() { super.initState(); refreshAll(); }
  @override void dispose() { ambient.dispose(); intro.dispose(); super.dispose(); }

  Future<void> refreshAll() async {
    await Future.wait([detectGames(), loadDevice()]);
  }
  Future<void> detectGames() async {
    if (mounted) setState(() => loadingGames = true);
    try {
      final result = await native.invokeMethod<Map>('detectGames');
      installed = Map<String, dynamic>.from(result ?? {});
    } catch (_) { installed = {}; }
    if (mounted) setState(() => loadingGames = false);
  }
  Future<void> loadDevice() async {
    try {
      final info = await DeviceInfoPlugin().androidInfo;
      final mem = await native.invokeMethod<Map>('deviceStats');
      device = {
        'model': '${info.manufacturer} ${info.model}',
        'android': '${info.version.release} (SDK ${info.version.sdkInt})',
        'brand': info.brand,
        'ram': mem?['ram'] ?? 'Tidak tersedia',
        'battery': mem?['battery'] ?? 'Tidak tersedia',
        'temperature': mem?['temperature'] ?? 'Tidak tersedia',
      };
    } catch (_) { device = {'model':'Informasi perangkat tidak tersedia'}; }
    if (mounted) setState(() {});
  }
  Future<void> launchGame(GameInfo game) async {
    final yes = installed[game.packageName] == true;
    if (!yes) { info('Game belum terdeteksi. Instal game resmi lalu tekan Deteksi Ulang.'); return; }
    try {
      final ok = await native.invokeMethod<bool>('launchGame', {'package': game.packageName});
      if (ok != true) info('Android tidak menemukan halaman peluncuran game ini.');
    } on PlatformException catch (e) { info('Gagal membuka game: ${e.message ?? e.code}'); }
  }
  Future<void> openAppSettings(GameInfo game) async {
    try { await native.invokeMethod('openAppSettings', {'package': game.packageName}); }
    catch (_) { info('Pengaturan aplikasi tidak dapat dibuka.'); }
  }
  Future<void> testPing() async {
    if (pingBusy) return;
    setState(() { pingBusy = true; ping = 'Menguji...'; });
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 5);
    final sw = Stopwatch()..start();
    try {
      final req = await client.getUrl(Uri.parse('https://www.google.com/generate_204'));
      req.followRedirects = false;
      final res = await req.close().timeout(const Duration(seconds: 7));
      await res.drain<void>();
      sw.stop();
      if (mounted) setState(() => ping = '${sw.elapsedMilliseconds} ms • HTTP ${res.statusCode}');
    } catch (_) { if (mounted) setState(() => ping = 'Gagal • cek internet'); }
    finally { client.close(force: true); if (mounted) setState(() => pingBusy = false); }
  }
  void info(String message) {
    if (!mounted) return;
    showDialog(context: context, builder: (_) => AlertDialog(
      backgroundColor: panel, title: const Text('PIDZX'),
      content: Text(message),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('TUTUP'))],
    ));
  }
  Future<void> openUrl(String url) async {
    final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    if (!ok) info('Tidak bisa membuka tautan.');
  }
  @override Widget build(BuildContext context) {
    final pages = [
      homePage(), TrainingPage(onInfo: info), ToolsPage(device: device, ping: ping, pingBusy: pingBusy, onPing: testPing, onInfo: info, onDeviceRefresh: loadDevice, onOpenUrl: openUrl),
      SettingsPage(device: device, onRefresh: refreshAll, onInfo: info, onOpenUrl: openUrl),
    ];
    return Scaffold(
      body: SafeArea(child: Stack(children: [
        AnimatedBuilder(animation: ambient, builder: (_, __) => Stack(children: [
          Positioned(top: -130 + ambient.value*35, right: -100, child: glow(300)),
          Positioned(bottom: 40 - ambient.value*25, left: -140, child: glow(280)),
        ])),
        Column(children: [
          FadeTransition(opacity: intro, child: topBar()),
          Expanded(child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 360),
            transitionBuilder: (child, a) => FadeTransition(opacity: a, child: SlideTransition(position: Tween(begin: const Offset(.04,0), end: Offset.zero).animate(a), child: child)),
            child: KeyedSubtree(key: ValueKey(tab), child: pages[tab]),
          )),
          navBar(),
        ]),
      ])),
    );
  }
  Widget glow(double s) => Container(width:s,height:s,decoration:BoxDecoration(shape:BoxShape.circle,color:blue.withOpacity(.06),boxShadow:[BoxShadow(color:blue.withOpacity(.14),blurRadius:100,spreadRadius:22)]));
  Widget topBar() => Padding(padding: const EdgeInsets.fromLTRB(18,14,18,12), child: Row(children:[
    Container(width:44,height:44,decoration:BoxDecoration(borderRadius:BorderRadius.circular(15),gradient:const LinearGradient(colors:[blue,Color(0xFF315BFF)]),boxShadow:[BoxShadow(color:blue.withOpacity(.25),blurRadius:18)]),child:const Icon(Icons.bolt,size:29,color:Colors.white)),
    const SizedBox(width:11), const Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text('PIDZX',style:TextStyle(fontSize:22,fontWeight:FontWeight.w900,letterSpacing:2)),
      Text('ULTIMATE GAME COMPANION',style:TextStyle(fontSize:8,color:blue,letterSpacing:1.4)),
    ]),
    const Spacer(), IconButton(onPressed:refreshAll,icon:const Icon(Icons.refresh,color:blue),tooltip:'Refresh'),
  ]));
  Widget homePage() => ListView(padding:const EdgeInsets.fromLTRB(16,5,16,18),children:[
    Container(padding:const EdgeInsets.all(19),decoration:BoxDecoration(borderRadius:BorderRadius.circular(24),gradient:const LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,colors:[Color(0xFF153D65),Color(0xFF10192B),Color(0xFF0B111D)]),border:Border.all(color:blue.withOpacity(.35))),
      child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        const Text('SMART GAME LAUNCHER',style:TextStyle(color:blue,fontWeight:FontWeight.w900,letterSpacing:1.5,fontSize:11)),
        const SizedBox(height:8),const Text('Ready. Set.\\nPlay smarter.',style:TextStyle(fontSize:29,height:1.08,fontWeight:FontWeight.w900)),
        const SizedBox(height:10),Text('${device['model'] ?? 'Mendeteksi perangkat...'}',style:const TextStyle(color:Colors.white60,fontSize:11)),
        const SizedBox(height:16),
        Row(children:[Expanded(child:metric('RAM', '${device['ram'] ?? '...'}')),const SizedBox(width:8),Expanded(child:metric('BATTERY','${device['battery'] ?? '...'}'))]),
      ]),
    ),
    const SizedBox(height:17), section('GAME DETECTION'),
    Row(children:[Expanded(child:Text(loadingGames?'Memeriksa aplikasi...':'Deteksi otomatis selesai',style:const TextStyle(color:Colors.white54,fontSize:11))),TextButton.icon(onPressed:detectGames,icon:const Icon(Icons.radar,size:16),label:const Text('SCAN'))]),
    for (final game in games) gameCard(game),
    const SizedBox(height:14),section('QUICK CONTROL'),
    GridView.count(crossAxisCount:2,shrinkWrap:true,physics:const NeverScrollableScrollPhysics(),crossAxisSpacing:10,mainAxisSpacing:10,childAspectRatio:1.55,children:[
      actionCard(Icons.network_check,'Network Test',ping,onTap:testPing),
      actionCard(Icons.memory,'Device Monitor','RAM • Battery',onTap:()=>setState(()=>tab=2)),
      actionCard(Icons.gps_fixed,'Aim Training','Latihan refleks',onTap:()=>setState(()=>tab=1)),
      actionCard(Icons.tune,'Sensitivity Lab','Preset & catatan',onTap:()=>setState(()=>tab=2)),
    ]),
    const SizedBox(height:14),
    const Text('Catatan: Android tidak mengizinkan aplikasi biasa mengubah FPS, sensitivitas internal Free Fire, atau membersihkan RAM game lain secara paksa. PIDZX menyediakan alat pendamping yang aman.',style:TextStyle(color:Colors.white38,fontSize:11,height:1.5)),
  ]);
  Widget metric(String a,String b)=>Container(padding:const EdgeInsets.all(12),decoration:BoxDecoration(color:Colors.black.withOpacity(.19),borderRadius:BorderRadius.circular(14)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(a,style:const TextStyle(color:Colors.white54,fontSize:9)),const SizedBox(height:3),Text(b,style:const TextStyle(fontWeight:FontWeight.w800,color:blue,fontSize:14))]));
  Widget gameCard(GameInfo g) {
    final yes=installed[g.packageName]==true;
    return Container(margin:const EdgeInsets.only(bottom:9),padding:const EdgeInsets.all(13),decoration:BoxDecoration(color:panel,borderRadius:BorderRadius.circular(18),border:Border.all(color:yes?blue.withOpacity(.35):Colors.white10)),child:Row(children:[
      Container(width:43,height:43,decoration:BoxDecoration(color:blue.withOpacity(.13),borderRadius:BorderRadius.circular(13)),child:Icon(g.icon,color:blue,size:25)),
      const SizedBox(width:11),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text(g.name,style:const TextStyle(fontWeight:FontWeight.w800)),
        Text(loadingGames?'Memeriksa...':yes?'TERPASANG':'BELUM TERPASANG',style:TextStyle(fontSize:9,letterSpacing:1,color:yes?Colors.greenAccent:Colors.orangeAccent)),
      ])),
      IconButton(onPressed:()=>openAppSettings(g),icon:const Icon(Icons.settings_outlined,color:Colors.white54),tooltip:'Info aplikasi'),
      FilledButton(onPressed:yes?()=>launchGame(g):()=>info('Install ${g.name} terlebih dahulu.'),style:FilledButton.styleFrom(backgroundColor:blue,foregroundColor:Colors.black),child:const Text('PLAY')),
    ]));
  }
  Widget section(String s)=>Text(s,style:const TextStyle(color:blue,fontWeight:FontWeight.w900,letterSpacing:1.4,fontSize:11));
  Widget actionCard(IconData i,String t,String sub,{required VoidCallback onTap})=>InkWell(onTap:onTap,borderRadius:BorderRadius.circular(16),child:Container(padding:const EdgeInsets.all(13),decoration:BoxDecoration(color:panel,borderRadius:BorderRadius.circular(16),border:Border.all(color:Colors.white10)),child:Row(children:[Icon(i,color:blue,size:24),const SizedBox(width:9),Expanded(child:Column(mainAxisAlignment:MainAxisAlignment.center,crossAxisAlignment:CrossAxisAlignment.start,children:[Text(t,style:const TextStyle(fontWeight:FontWeight.bold,fontSize:12)),Text(sub,style:const TextStyle(color:Colors.white54,fontSize:9))]))])));
  Widget navBar()=>Container(padding:const EdgeInsets.fromLTRB(8,8,8,10),decoration:const BoxDecoration(color:Color(0xFF0C1421),border:Border(top:BorderSide(color:Colors.white10))),child:Row(mainAxisAlignment:MainAxisAlignment.spaceAround,children:[
    nav(Icons.home,'Home',0),nav(Icons.track_changes,'Training',1),nav(Icons.grid_view,'Tools',2),nav(Icons.settings,'Settings',3),
  ]));
  Widget nav(IconData i,String t,int n)=>InkWell(onTap:()=>setState(()=>tab=n),child:Padding(padding:const EdgeInsets.symmetric(horizontal:12,vertical:3),child:Column(mainAxisSize:MainAxisSize.min,children:[Icon(i,color:tab==n?blue:Colors.white38),Text(t,style:TextStyle(fontSize:9,color:tab==n?blue:Colors.white38))])));
}

class TrainingPage extends StatefulWidget {
  final void Function(String) onInfo;
  const TrainingPage({super.key,required this.onInfo});
  @override State<TrainingPage> createState()=>_TrainingPageState();
}
class _TrainingPageState extends State<TrainingPage> {
  int hits=0, taps=0, round=0;
  Offset target=const Offset(.45,.35);
  final watch=Stopwatch();
  Timer? timer;
  bool running=false;
  void start(){setState((){hits=0;taps=0;round=0;running=true;watch..reset()..start();});timer?.cancel();timer=Timer(const Duration(seconds:30),(){if(mounted){watch.stop();setState(()=>running=false);}});}
  void hit(){if(!running)return;setState((){taps++;hits++;round++;target=Offset(.08+((round*37)%78)/100,.14+((round*23)%65)/100);});}
  void miss(){if(running)setState(()=>taps++);}
  @override void dispose(){timer?.cancel();super.dispose();}
  @override Widget build(BuildContext context)=>ListView(padding:const EdgeInsets.all(17),children:[
    const Text('REFLEX & AIM TRAINING',style:TextStyle(color:blue,fontWeight:FontWeight.w900,letterSpacing:1.4)),
    const SizedBox(height:7),const Text('Sesi latihan 30 detik. Tap target sebanyak mungkin.',style:TextStyle(color:Colors.white54,fontSize:11)),
    const SizedBox(height:12),Container(height:350,decoration:BoxDecoration(color:panel,borderRadius:BorderRadius.circular(22),border:Border.all(color:blue.withOpacity(.25))),child:LayoutBuilder(builder:(ctx,c)=>GestureDetector(behavior:HitTestBehavior.opaque,onTap:miss,child:Stack(children:[
      Positioned.fill(child:CustomPaint(painter:TrainingGrid())),
      Positioned(left:target.dx*(c.maxWidth-58),top:target.dy*(c.maxHeight-58),child:GestureDetector(onTap:hit,child:Container(width:58,height:58,decoration:BoxDecoration(shape:BoxShape.circle,color:blue.withOpacity(.15),border:Border.all(color:blue,width:3),boxShadow:[BoxShadow(color:blue.withOpacity(.25),blurRadius:18)]),child:const Icon(Icons.gps_fixed,color:Colors.white,size:30)))),
      Positioned(left:12,top:12,child:Text(running?'TAP THE TARGET':'PRESS START',style:const TextStyle(color:blue,fontSize:10,letterSpacing:1))),
    ])))),
    const SizedBox(height:12),Row(children:[stat('HITS','$hits'),const SizedBox(width:8),stat('TAPS','$taps'),const SizedBox(width:8),stat('ACCURACY','${taps==0?0:(hits*100/taps).round()}%'),const SizedBox(width:8),stat('TIME',running?'LIVE':(watch.elapsed.inSeconds).toString()+'s')]),
    const SizedBox(height:12),FilledButton.icon(onPressed:running?null:start,icon:const Icon(Icons.play_arrow),label:const Text('START 30 SECOND SESSION')),
    OutlinedButton.icon(onPressed:()=>setState((){timer?.cancel();watch.stop();running=false;hits=0;taps=0;round=0;target=const Offset(.45,.35);}),icon:const Icon(Icons.refresh),label:const Text('RESET')),
  ]);
  Widget stat(String a,String b)=>Expanded(child:Container(padding:const EdgeInsets.all(10),decoration:BoxDecoration(color:panel,borderRadius:BorderRadius.circular(13)),child:Column(children:[Text(a,style:const TextStyle(color:Colors.white54,fontSize:8)),Text(b,style:const TextStyle(color:blue,fontWeight:FontWeight.w900,fontSize:16))])));
}
class TrainingGrid extends CustomPainter {
  @override void paint(Canvas c,Size s){final p=Paint()..color=blue.withOpacity(.07)..strokeWidth=1;for(double x=0;x<s.width;x+=25)c.drawLine(Offset(x,0),Offset(x,s.height),p);for(double y=0;y<s.height;y+=25)c.drawLine(Offset(0,y),Offset(s.width,y),p);}
  @override bool shouldRepaint(covariant CustomPainter oldDelegate)=>false;
}

class ToolsPage extends StatefulWidget {
  final Map<String,dynamic> device; final String ping; final bool pingBusy; final VoidCallback onPing,onDeviceRefresh; final void Function(String) onInfo; final Future<void> Function(String) onOpenUrl;
  const ToolsPage({super.key,required this.device,required this.ping,required this.pingBusy,required this.onPing,required this.onInfo,required this.onDeviceRefresh,required this.onOpenUrl});
  @override State<ToolsPage> createState()=>_ToolsPageState();
}
class _ToolsPageState extends State<ToolsPage>{
  double sensitivity=75;
  final TextEditingController note=TextEditingController();
  @override void dispose(){note.dispose();super.dispose();}
  @override Widget build(BuildContext context)=>ListView(padding:const EdgeInsets.all(17),children:[
    const Text('TOOLS & GAME LAB',style:TextStyle(color:blue,fontWeight:FontWeight.w900,letterSpacing:1.4)),
    const SizedBox(height:12),
    toolTile(Icons.radar,'1. Game Detector','Scan ulang paket Free Fire',()=>widget.onInfo('Gunakan tombol SCAN di halaman Home untuk mendeteksi game.')),
    toolTile(Icons.network_check,'2. Internet Latency','${widget.ping}',widget.pingBusy?()=>{}:widget.onPing),
    toolTile(Icons.memory,'3. RAM Monitor','${widget.device['ram']??'Memuat...'}',widget.onDeviceRefresh),
    toolTile(Icons.battery_charging_full,'4. Battery Monitor','${widget.device['battery']??'Memuat...'}',widget.onDeviceRefresh),
    toolTile(Icons.thermostat,'5. Temperature Info','${widget.device['temperature']??'Tidak tersedia'}',widget.onDeviceRefresh),
    toolTile(Icons.phone_android,'6. Device Information','${widget.device['model']??'Memuat...'}',()=>widget.onInfo(widget.device.entries.map((e)=>'${e.key}: ${e.value}').join('\\n'))),
    toolTile(Icons.tune,'7. Sensitivity Lab','Atur slider preset lokal',()=>showSensitivity(context)),
    toolTile(Icons.timer,'8. Reaction Timer','Latihan 30 detik',()=>widget.onInfo('Buka tab Training untuk memulai sesi latihan refleks.')),
    toolTile(Icons.display_settings,'9. Display Settings','Buka pengaturan layar Android',()=>native.invokeMethod('openDisplaySettings').catchError((_)=>widget.onInfo('Pengaturan layar tidak dapat dibuka.'))),
    toolTile(Icons.battery_saver,'10. Battery Tips','Panduan menghemat panas dan baterai',()=>widget.onInfo('Saat bermain: hindari mengisi daya jika perangkat panas, tutup unduhan besar, dan gunakan mode performa bawaan perangkat bila tersedia.')),
    toolTile(Icons.cleaning_services,'11. Safe Cleanup Guide','Panduan pembersihan aman',()=>widget.onInfo('Tutup aplikasi yang tidak digunakan melalui Recent Apps. PIDZX tidak menghapus cache atau data aplikasi lain.')),
    toolTile(Icons.security,'12. Safe Gaming','Tanpa injector / modifikasi',()=>widget.onInfo('PIDZX tidak mengubah file game, tidak memakai root, dan tidak menyentuh memori Free Fire.')),
    toolTile(Icons.headset_mic,'13. Focus / DND Settings','Buka pengaturan Jangan Ganggu',()=>native.invokeMethod('openDndSettings').catchError((_)=>widget.onInfo('Pengaturan Jangan Ganggu tidak tersedia pada perangkat ini.'))),
    toolTile(Icons.screen_lock_portrait,'14. Screen Care','Tips sentuhan stabil',()=>widget.onInfo('Bersihkan layar, lepaskan pelindung yang rusak, dan hindari layar atau jari yang lembap.')),
    toolTile(Icons.help,'15. Free Fire Support','Buka pusat bantuan resmi',()=>widget.onOpenUrl('https://ffsupport.garena.com/')),
    toolTile(Icons.public,'16. Android Help','Buka bantuan Android',()=>widget.onOpenUrl('https://support.google.com/android/')),
    toolTile(Icons.refresh,'17. Refresh Device Stats','Ambil ulang info perangkat',widget.onDeviceRefresh),
    const SizedBox(height:12),
    const Text('Sensitivity Lab',style:TextStyle(fontSize:17,fontWeight:FontWeight.w900)),
    Text('Preset lokal: ${sensitivity.round()} / 100',style:const TextStyle(color:blue)),
    Slider(value:sensitivity,min:0,max:100,divisions:100,label:sensitivity.round().toString(),onChanged:(v)=>setState(()=>sensitivity=v)),
    const Text('Angka ini hanya catatan/preset di PIDZX. Tidak mengubah sensitivitas internal Free Fire.',style:TextStyle(color:Colors.white38,fontSize:10)),
  ]);
  Widget toolTile(IconData icon,String title,String sub,VoidCallback onTap)=>Card(color:panel,child:ListTile(onTap:onTap,leading:Icon(icon,color:blue),title:Text(title,style:const TextStyle(fontSize:13,fontWeight:FontWeight.bold)),subtitle:Text(sub,style:const TextStyle(fontSize:10,color:Colors.white54)),trailing:const Icon(Icons.chevron_right,color:Colors.white38)));
  void showSensitivity(BuildContext context)=>showModalBottomSheet(context:context,backgroundColor:panel,builder:(ctx)=>StatefulBuilder(builder:(ctx,setSheet)=>Padding(padding:const EdgeInsets.all(20),child:Column(mainAxisSize:MainAxisSize.min,children:[
    const Text('SENSITIVITY LAB',style:TextStyle(color:blue,fontWeight:FontWeight.w900)),
    Text('${sensitivity.round()} / 100',style:const TextStyle(fontSize:28,fontWeight:FontWeight.bold)),
    Slider(value:sensitivity,min:0,max:100,divisions:100,onChanged:(v){setState(()=>sensitivity=v);setSheet((){});}),
    const Text('Simpan angka ini sebagai referensi, lalu masukkan manual di pengaturan game.',style:TextStyle(color:Colors.white54,fontSize:11)),
  ]))));
}

class SettingsPage extends StatelessWidget {
  final Map<String,dynamic> device; final VoidCallback onRefresh; final void Function(String) onInfo; final Future<void> Function(String) onOpenUrl;
  const SettingsPage({super.key,required this.device,required this.onRefresh,required this.onInfo,required this.onOpenUrl});
  @override Widget build(BuildContext context)=>ListView(padding:const EdgeInsets.all(18),children:[
    const Text('SETTINGS & ABOUT',style:TextStyle(color:blue,fontWeight:FontWeight.w900,letterSpacing:1.4)),
    const SizedBox(height:12),
    for(final e in device.entries) Card(color:panel,child:ListTile(title:Text(e.key.toUpperCase(),style:const TextStyle(fontSize:10,color:Colors.white54)),subtitle:Text('${e.value}',style:const TextStyle(fontWeight:FontWeight.bold)))),
    Card(color:panel,child:ListTile(leading:const Icon(Icons.refresh,color:blue),title:const Text('Refresh device info'),onTap:onRefresh)),
    Card(color:panel,child:ListTile(leading:const Icon(Icons.privacy_tip,color:blue),title:const Text('Privacy & safety'),subtitle:const Text('PIDZX tidak mengakses akun atau data Free Fire.'),onTap:()=>onInfo('PIDZX hanya mendeteksi keberadaan aplikasi melalui Android PackageManager.'))),
    Card(color:panel,child:ListTile(leading:const Icon(Icons.help_outline,color:blue),title:const Text('Official Free Fire Help'),onTap:()=>onOpenUrl('https://ffsupport.garena.com/'))),
    const Padding(padding:EdgeInsets.all(12),child:Text('PIDZX Ultimate • Companion app. Tidak berafiliasi dengan Garena.',textAlign:TextAlign.center,style:TextStyle(color:Colors.white38,fontSize:10))),
  ]);
}
