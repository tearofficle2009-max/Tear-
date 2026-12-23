import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_overlay_window/flutter_overlay_window.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:just_audio/just_audio.dart';
import 'package:permission_handler/permission_handler.dart';

const cyan = Color(0xFF16C8FF);
const bg = Color(0xFF050B18);

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const TearApp());
}

@pragma('vm:entry-point')
void overlayMain() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MaterialApp(
    debugShowCheckedModeBanner: false,
    home: FloatingPanel(),
  ));
}

class TearApp extends StatelessWidget {
  const TearApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Tear Game Voice',
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: bg,
        colorScheme: const ColorScheme.dark(primary: cyan),
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  bool loading = true;
  bool overlayOn = false;

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 1500), () {
      if (mounted) setState(() => loading = false);
    });
  }

  void message(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  Future<void> openFloating() async {
    final mic = await Permission.microphone.request();

    if (!mic.isGranted) {
      message('Microphone ခွင့်ပြုချက်ပေးပါ။');
      return;
    }

    try {
      var allowed = await FlutterOverlayWindow.isPermissionGranted();

      if (!allowed) {
        allowed = await FlutterOverlayWindow.requestPermission() ?? false;
      }

      if (!allowed) {
        message('Display over other apps ခွင့်ပြုချက်ပေးပါ။');
        return;
      }

      await FlutterOverlayWindow.showOverlay(
        enableDrag: true,
        overlayTitle: 'Tear Game Voice',
        overlayContent: 'Voice Panel',
        height: 260,
        width: 220,
        alignment: OverlayAlignment.centerRight,
        visibility: NotificationVisibility.visibilityPublic,
        flag: OverlayFlag.defaultFlag,
      );

      if (mounted) setState(() => overlayOn = true);
    } catch (e) {
      message('ဖွင့်မရပါ: $e');
    }
  }

  Future<void> closeFloating() async {
    try {
      await FlutterOverlayWindow.closeOverlay();
      if (mounted) setState(() => overlayOn = false);
    } catch (e) {
      message('ပိတ်မရပါ: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.graphic_eq, color: cyan, size: 55),
              SizedBox(height: 15),
              Text(
                'TEAR GAME VOICE',
                style: TextStyle(
                  color: cyan,
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 2,
                ),
              ),
              SizedBox(height: 20),
              SizedBox(
                width: 120,
                child: LinearProgressIndicator(color: cyan),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('TEAR GAME VOICE'),
        backgroundColor: bg,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.graphic_eq, size: 75, color: cyan),
              const SizedBox(height: 15),
              const Text(
                '10s VOICE CHANGER',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'အသံဖမ်းမယ် • အသံပြောင်းမယ် • Speaker ကနေဖွင့်မယ်',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 25),
              SizedBox(
                width: 240,
                child: FilledButton.icon(
                  onPressed: openFloating,
                  icon: const Icon(Icons.open_in_new),
                  label: const Text('FLOATING PANEL ဖွင့်မယ်'),
                ),
              ),
              const SizedBox(height: 10),
              TextButton(
                onPressed: closeFloating,
                child: const Text('Floating Panel ပိတ်မယ်'),
              ),
              Text(
                overlayOn ? 'Panel ဖွင့်ထားသည်' : 'Panel မဖွင့်ရသေးပါ',
                style: const TextStyle(color: cyan),
              ),
              const SizedBox(height: 20),
              const Text(
                'အသံကို ဖုန်း Speaker ကနေ ထုတ်ပေးပါတယ်။ Game က Mic နဲ့ ပြန်ဖမ်းနိုင်မနိုင် ဖုန်းအလိုက် ကွာခြားနိုင်ပါတယ်။',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white54, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class FloatingPanel extends StatefulWidget {
  const FloatingPanel({super.key});

  @override
  State<FloatingPanel> createState() => _FloatingPanelState();
}

class _FloatingPanelState extends State<FloatingPanel> {
  final AudioRecorder recorder = AudioRecorder();
  final AudioPlayer player = AudioPlayer();

  Timer? recordTimer;

  String? audioPath;
  String status = 'Mic ကိုနှိပ်ပြီး အသံဖမ်းပါ';
  String voice = 'Normal';

  int seconds = 0;
  double speed = 1.0;

  bool recording = false;
  bool collapsed = false;
  bool busy = false;

  @override
  void dispose() {
    recordTimer?.cancel();
    recorder.dispose();
    player.dispose();
    super.dispose();
  }

  Future<void> startRecord() async {
    if (busy || recording) return;

    try {
      final permission = await recorder.hasPermission();

      if (!permission) {
        setState(() => status = 'Mic ခွင့်ပြုချက် မရပါ');
        return;
      }

      final directory = await getTemporaryDirectory();

      audioPath =
          '${directory.path}/tear_voice_${DateTime.now().millisecondsSinceEpoch}.m4a';

      await player.stop();

      await recorder.start(
        const RecordConfig(
          encoder: AudioEncoder.aacLc,
          bitRate: 128000,
          sampleRate: 44100,
        ),
        path: audioPath!,
      );

      if (!mounted) return;

      setState(() {
        recording = true;
        seconds = 0;
        status = 'အသံဖမ်းနေသည်';
      });

      recordTimer?.cancel();

      recordTimer = Timer.periodic(
        const Duration(seconds: 1),
        (timer) {
          if (!mounted) {
            timer.cancel();
            return;
          }

          setState(() => seconds = timer.tick);

          if (timer.tick >= 10) {
            timer.cancel();
            stopRecord();
          }
        },
      );
    } catch (e) {
      if (mounted) {
        setState(() => status = 'အသံဖမ်းမရပါ: $e');
      }
    }
  }

  Future<void> stopRecord() async {
    if (!recording || busy) return;

    busy = true;
    recordTimer?.cancel();

    try {
      final path = await recorder.stop();

      if (path != null) audioPath = path;

      if (mounted) {
        setState(() {
          recording = false;
          status = audioPath == null
              ? 'အသံဖိုင် မရရှိပါ'
              : 'အသံဖမ်းပြီးပါပြီ • Play နှိပ်ပါ';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          recording = false;
          status = 'ရပ်မရပါ: $e';
        });
      }
    } finally {
      busy = false;
    }
  }

  Future<void> playAudio() async {
    if (busy) return;

    if (recording) {
      await stopRecord();
    }

    final path = audioPath;

    if (path == null || !File(path).existsSync()) {
      if (mounted) {
        setState(() => status = 'အရင် အသံဖမ်းပါ');
      }
      return;
    }

    try {
      await player.stop();
      await player.setFilePath(path);
      await player.setSpeed(speed);

      if (mounted) {
        setState(() => status = '$voice Voice ဖွင့်နေပါတယ်');
      }

      await player.play();
    } catch (e) {
      if (mounted) {
        setState(() => status = 'အသံဖွင့်မရပါ: $e');
      }
    }
  }

  void toggleCollapsed() {
    setState(() => collapsed = !collapsed);
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Align(
        alignment: Alignment.centerRight,
        child: collapsed
            ? GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: toggleCollapsed,
                child: Container(
                  width: 12,
                  height: 82,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: const [
                      BoxShadow(color: cyan, blurRadius: 10),
                    ],
                  ),
                ),
              )
            : Container(
                width: 210,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xF5081428),
                  border: Border.all(color: cyan, width: 1.5),
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x6616C8FF),
                      blurRadius: 14,
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.graphic_eq,
                          color: cyan,
                          size: 18,
                        ),
                        const SizedBox(width: 5),
                        const Expanded(
                          child: Text(
                            'Tear Voice',
                            style: TextStyle(
                              color: cyan,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        GestureDetector(
                          onTap: toggleCollapsed,
                          child: const Icon(
                            Icons.remove,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 8),
                        GestureDetector(
                          onTap: () => FlutterOverlayWindow.closeOverlay(),
                          child: const Icon(
                            Icons.close,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                    const Divider(color: Color(0x5533BFFF)),
                    Text(
                      recording ? '$seconds / 10 sec' : status,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 11,
                        color: Colors.white70,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton(
                            onPressed: busy
                                ? null
                                : (recording ? stopRecord : startRecord),
                            style: FilledButton.styleFrom(
                              backgroundColor: recording
                                  ? Colors.redAccent
                                  : const Color(0xFF075B91),
                            ),
                            child: Icon(
                              recording ? Icons.stop : Icons.mic,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: FilledButton(
                            onPressed: busy ? null : playAudio,
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFF075B91),
                            ),
                            child: const Icon(Icons.play_arrow),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    DropdownButtonHideUnderline(
                      child: DropdownButton<double>(
                        isExpanded: true,
                        value: speed,
                        dropdownColor: const Color(0xFF10233D),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 1.0,
                            child: Text('Normal Voice'),
                          ),
                          DropdownMenuItem(
                            value: 0.82,
                            child: Text('Deep Voice'),
                          ),
                          DropdownMenuItem(
                            value: 1.22,
                            child: Text('Baby Voice'),
                          ),
                        ],
                        onChanged: (value) {
                          if (value == null) return;

                          setState(() {
                            speed = value;
                            voice = value == 0.82
                                ? 'Deep'
                                : value == 1.22
                                    ? 'Baby'
                                    : 'Normal';
                          });
                        },
                      ),
                    ),
                    const Text(
                      'DRAG • MINIMIZE • PLAY',
                      style: TextStyle(
                        color: cyan,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
