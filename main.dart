import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_overlay_window/flutter_overlay_window.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';

const cyan = Color(0xFF16C8FF);
const bg = Color(0xFF050B18);

@pragma('vm:entry-point')
void overlayMain() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MaterialApp(debugShowCheckedModeBanner: false, home: FloatingPanel()));
}

void main() => runApp(const TearApp());

class TearApp extends StatelessWidget {
  const TearApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Tear Game Voice',
    theme: ThemeData.dark().copyWith(scaffoldBackgroundColor: bg, colorScheme: const ColorScheme.dark(primary: cyan)),
    home: const HomePage(),
  );
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override State<HomePage> createState() => _HomePageState();
}
class _HomePageState extends State<HomePage> {
  bool loading = true;
  bool overlayOn = false;
  @override void initState() { super.initState(); Timer(const Duration(milliseconds: 1800), () { if(mounted) setState(()=>loading=false); }); }
  Future<void> _openFloating() async {
    final mic = await Permission.microphone.request();
    if (!mic.isGranted) { _message('Microphone ခွင့်ပြုချက် လိုအပ်ပါတယ်။'); return; }
    final ok = await FlutterOverlayWindow.isPermissionGranted();
    if (!ok) {
      final granted = await FlutterOverlayWindow.requestPermission();
      if (granted != true) { _message('Display over other apps ခွင့်ပြုချက် မရသေးပါ။'); return; }
    }
    try {
      await FlutterOverlayWindow.showOverlay(
        enableDrag: true,
        overlayTitle: 'Tear Game Voice',
        overlayContent: '10s Voice Panel',
        height: 260,
        width: 220,
        alignment: OverlayAlignment.centerRight,
        visibility: NotificationVisibility.visibilityPublic,
        flag: OverlayFlag.defaultFlag,
      );
      setState(()=>overlayOn=true);
    } catch (e) { _message('Floating Panel ဖွင့်မရပါ: $e'); }
  }
  void _message(String s) { if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s))); }
  @override Widget build(BuildContext context) {
    if (loading) return const Scaffold(body: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
      Icon(Icons.crown, color: cyan, size: 48), SizedBox(height:12),
      Text('TEAR GAME VOICE', style: TextStyle(color: cyan, fontSize: 22, fontWeight: FontWeight.bold, letterSpacing: 2)),
      SizedBox(height:18), SizedBox(width:110, child: LinearProgressIndicator(color: cyan, backgroundColor: Color(0xFF18304A))),
    ])));
    return Scaffold(appBar: AppBar(title: const Text('TEAR GAME VOICE'), backgroundColor: bg), body: Center(
      child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.graphic_eq, size:70, color:cyan),
        const SizedBox(height:14),
        const Text('10s Voice • Change • Play', style: TextStyle(fontSize:18, fontWeight:FontWeight.bold)),
        const SizedBox(height:10),
        const Text('Floating အကွက်လေးကို ဖွင့်ပြီး Game ပေါ်မှာ အသုံးပြုပါ။', textAlign:TextAlign.center, style:TextStyle(color:Colors.white70)),
        const SizedBox(height:24),
        SizedBox(width:230, child: FilledButton.icon(onPressed:_openFloating, icon:const Icon(Icons.open_in_new), label:const Text('FLOATING PANEL ဖွင့်မယ်'))),
        const SizedBox(height:12),
        TextButton(onPressed:() async { await FlutterOverlayWindow.closeOverlay(); setState(()=>overlayOn=false); }, child:const Text('Floating Panel ပိတ်မယ်')),
        Text(overlayOn?'Panel ဖွင့်ထားသည်':'Panel မဖွင့်ရသေးပါ', style:const TextStyle(color:cyan)),
        const SizedBox(height:18),
        const Text('မှတ်ချက် - Play အသံကို ဖုန်း Speaker ကနေ ထုတ်ပေးပါတယ်။ MLBB က Mic နဲ့ဖမ်းနိုင်မနိုင် ဖုန်းအလိုက် စမ်းသပ်ရပါမယ်။', textAlign:TextAlign.center, style:TextStyle(color:Colors.white38,fontSize:12)),
      ]))),
    );
  }
}

class FloatingPanel extends StatefulWidget {
  const FloatingPanel({super.key});
  @override State<FloatingPanel> createState()=>_FloatingPanelState();
}
class _FloatingPanelState extends State<FloatingPanel> {
  final recorder = AudioRecorder();
  final player = AudioPlayer();
  Timer? timer;
  String? audioPath;
  int seconds = 0;
  bool recording = false;
  double speed = 1.0;
  String voice = 'Normal';
  String status = 'အသံဖမ်းရန် Mic ကိုနှိပ်ပါ';
  @override void dispose(){ timer?.cancel(); recorder.dispose(); player.dispose(); super.dispose(); }
  Future<void> startRecord() async {
    final permission = await Permission.microphone.request();
    if(!permission.isGranted){ setState(()=>status='Mic ခွင့်ပြုချက် မရပါ'); return; }
    try {
      final dir = await getTemporaryDirectory();
      audioPath = '${dir.path}/tear_voice_${DateTime.now().millisecondsSinceEpoch}.m4a';
      await recorder.start(const RecordConfig(encoder:AudioEncoder.aacLc, bitRate:128000, sampleRate:44100), path:audioPath!);
      setState(()=>recording=true);
      timer = Timer.periodic(const Duration(seconds:1),(t){
        if(!mounted) return;
        setState(()=>seconds=t.tick);
        if(t.tick>=10) stopRecord();
      });
    } catch(e) { setState(()=>status='အသံဖမ်းမရပါ: $e'); }
  }
  Future<void> stopRecord() async {
    timer?.cancel();
    try {
      final p = await recorder.stop();
      if(p != null) audioPath=p;
      setState(()=>recording=false);
      final prefs=await SharedPreferences.getInstance();
      if(audioPath!=null) await prefs.setString('last_recording_path',audioPath!);
      setState(()=>status='အသံဖမ်းပြီးပါပြီ • Play နှိပ်ပါ');
    } catch(e) { setState(()=>recording=false); }
  }
  Future<void> playAudio() async {
    if(recording) await stopRecord();
    if(audioPath==null || !File(audioPath!).existsSync()){ setState(()=>status='အရင် 10s အသံဖမ်းပါ'); return; }
    try {
      await player.setFilePath(audioPath!);
      await player.setSpeed(speed);
      await player.play();
      setState(()=>status='$voice Effect နဲ့ ဖွင့်နေပါတယ်');
    } catch(e) { setState(()=>status='ဖွင့်မရပါ: $e'); }
  }
  @override Widget build(BuildContext context)=>Material(
    color:Colors.transparent,
    child: Container(
      padding:const EdgeInsets.all(10),
      decoration:BoxDecoration(color:const Color(0xF5081428),border:Border.all(color:cyan,width:1.5),borderRadius:BorderRadius.circular(18),boxShadow:const [BoxShadow(color:Color(0x6616C8FF),blurRadius:14)]),
      child: Column(mainAxisSize:MainAxisSize.min, children:[
        Row(children:[const Icon(Icons.crown,color:cyan,size:18),const SizedBox(width:5),const Expanded(child:Text('Tear Voice',style:TextStyle(color:cyan,fontWeight:FontWeight.bold,fontSize:13))), GestureDetector(onTap:()=>FlutterOverlayWindow.closeOverlay(),child:const Icon(Icons.close,size:19))]),
        const Divider(color:Color(0x5533BFFF)),
        Text(recording?'$seconds / 10 sec':status,maxLines:2,overflow:TextOverflow.ellipsis,textAlign:TextAlign.center,style:const TextStyle(fontSize:11,color:Colors.white70)),
        const SizedBox(height:7),
        Row(children:[
          Expanded(child:FilledButton(onPressed:recording?stopRecord:startRecord,style:FilledButton.styleFrom(backgroundColor:recording?Colors.redAccent:const Color(0xFF075B91),padding:const EdgeInsets.symmetric(vertical:9)),child:Icon(recording?Icons.stop:Icons.mic,size:19))),
          const SizedBox(width:6),
          Expanded(child:FilledButton(onPressed:playAudio,style:FilledButton.styleFrom(backgroundColor:const Color(0xFF075B91),padding:const EdgeInsets.symmetric(vertical:9)),child:const Icon(Icons.play_arrow,size:21))),
        ]),
        const SizedBox(height:5),
        DropdownButtonHideUnderline(child:DropdownButton<double>(isExpanded:true,value:speed,dropdownColor:const Color(0xFF10233D),style:const TextStyle(color:Colors.white,fontSize:12),items:const [
          DropdownMenuItem(value:1.0,child:Text('Normal Voice')),
          DropdownMenuItem(value:0.82,child:Text('Deep Voice')),
          DropdownMenuItem(value:1.22,child:Text('Baby Voice')),
        ],onChanged:(v){if(v!=null)setState(()=>speed=v); voice=v==0.82?'Deep':v==1.22?'Baby':'Normal';})),
        const Text('Drag • Pin • Play',style:TextStyle(color:cyan,fontSize:10,fontWeight:FontWeight.bold)),
      ]),
    ),
  );
}
