
import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_overlay_window/flutter_overlay_window.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:just_audio/just_audio.dart';
import 'package:permission_handler/permission_handler.dart';

const cyan = Color(0xFF16C8FF);
const bg = Color(0xFF050B18);
const panel = Color(0xFF0C1930);

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const TearApp());
}

@pragma('vm:entry-point')
void overlayMain() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: FloatingPanel(),
    ),
  );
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
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => loading = false);
    });
  }

  void message(String value) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(value)),
    );
  }

  Future<void> openFloating() async {
    final mic = await Permission.microphone.request();

    if (!mic.isGranted) {
      message('Microphone ခွင့်ပြုချက်ပေးပါ။');
      return;
    }

    try {
      bool allowed =
          await FlutterOverlayWindow.isPermissionGranted();

      if (!allowed) {
        allowed =
            await FlutterOverlayWindow.requestPermission() ?? false;
      }

      if (!allowed) {
        message('Display over other apps ခွင့်ပြုချက်ပေးပါ။');
        return;
      }

      await FlutterOverlayWindow.showOverlay(
        enableDrag: true,
        overlayTitle: 'Tear Game Voice',
        overlayContent: 'Voice Panel',
        height: 350,
        width: 250,
        alignment: OverlayAlignment.centerRight,
        visibility: NotificationVisibility.visibilityPublic,
        flag: OverlayFlag.defaultFlag,
      );

      if (mounted) setState(() => overlayOn = true);
    } catch (e) {
      message('Panel ဖွင့်မရပါ: $e');
    }
  }

  Future<void> closeFloating() async {
    try {
      await FlutterOverlayWindow.closeOverlay();
      if (mounted) setState(() => overlayOn = false);
    } catch (e) {
      message('Panel ပိတ်မရပါ: $e');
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
              Icon(Icons.graphic_eq, color: cyan, size: 70),
              SizedBox(height: 18),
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
                width: 130,
                child: LinearProgressIndicator(color: cyan),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        backgroundColor: bg,
        title: const Text(
          'TEAR GAME VOICE',
          style: TextStyle(
            color: cyan,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.5,
          ),
        ),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: panel,
              borderRadius: BorderRadius.circular(25),
              border: Border.all(color: cyan.withOpacity(0.6)),
              boxShadow: [
                BoxShadow(
                  color: cyan.withOpacity(0.12),
                  blurRadius: 25,
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.graphic_eq,
                  size: 85,
                  color: cyan,
                ),
                const SizedBox(height: 15),
                const Text(
                  'VOICE CONTROL SYSTEM',
                  style: TextStyle(
                    color: cyan,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  '10 SECOND VOICE EFFECT',
                  style: TextStyle(color: Colors.white70),
                ),
                const SizedBox(height: 25),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton.icon(
                    onPressed: openFloating,
                    icon: const Icon(Icons.open_in_new),
                    label: const Text('START FLOATING PANEL'),
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: closeFloating,
                  icon: const Icon(Icons.close),
                  label: const Text('CLOSE PANEL'),
                ),
                const SizedBox(height: 12),
                Text(
                  overlayOn ? '● PANEL ACTIVE' : '● PANEL READY',
                  style: const TextStyle(color: cyan),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Record • Change Voice • Play',
                  style: TextStyle(
                    color: Colors.white54,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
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

  String? originalPath;
  String? effectPath;

  String status = 'MIC ကိုနှိပ်ပြီး အသံဖမ်းပါ';
  String voice = 'Normal';

  int seconds = 0;
  bool recording = false;
  bool busy = false;
  bool collapsed = false;

  final Map<String, double> effects = {
    'Normal': 1.0,
    'Female': 1.18,
    'Child': 1.35,
    'Robot': 1.0,
    'Deep Adult': 0.78,
  };

  @override
  void dispose() {
    recordTimer?.cancel();
    unawaited(recorder.dispose());
    unawaited(player.dispose());
    super.dispose();
  }

  Future<void> startRecord() async {
    if (busy || recording) return;

    try {
      final allowed = await recorder.hasPermission();

      if (!allowed) {
        setState(() => status = 'MIC ခွင့်ပြုချက်မရပါ');
        return;
      }

      await player.stop();
      await deleteTemporaryAudio();

      final dir = await getTemporaryDirectory();

      originalPath =
          '${dir.path}/tear_voice_${DateTime.now().millisecondsSinceEpoch}.wav';

      effectPath = null;

      await recorder.start(
        const RecordConfig(
          encoder: AudioEncoder.wav,
          sampleRate: 44100,
          numChannels: 1,
        ),
        path: originalPath!,
      );

      if (!mounted) return;

      setState(() {
        recording = true;
        seconds = 0;
        status = 'အသံဖမ်းနေသည်...';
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

      if (path != null) originalPath = path;

      if (mounted) {
        setState(() {
          recording = false;
          status = 'အသံဖမ်းပြီးပါပြီ။ Effect ရွေးပါ။';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          recording = false;
          status = 'အသံရပ်မရပါ: $e';
        });
      }
    } finally {
      busy = false;
    }
  }

  Future<void> deleteTemporaryAudio() async {
    for (final path in [originalPath, effectPath]) {
      if (path != null) {
        final file = File(path);
        if (await file.exists()) {
          await file.delete();
        }
      }
    }

    originalPath = null;
    effectPath = null;
  }

  Future<String> makeEffect(String path) async {
    final input = File(path);
    final bytes = await input.readAsBytes();

    if (bytes.length < 44) {
      throw Exception('WAV ဖိုင်မမှန်ပါ');
    }

    final data = ByteData.sublistView(bytes);

    final sampleRate = data.getUint32(24, Endian.little);
    final bits = data.getUint16(34, Endian.little);

    if (bits != 16) {
      throw Exception('16-bit WAV လိုအပ်ပါတယ်');
    }

    final output = Uint8List.fromList(bytes);
    final outData = ByteData.sublistView(output);

    if (voice != 'Robot') {
      final rate = (sampleRate * effects[voice]!).round();

      outData.setUint32(24, rate, Endian.little);
      outData.setUint32(28, rate * 2, Endian.little);
    } else {
      final dataSize = bytes.length - 44;
      final samples = dataSize ~/ 2;

      for (int i = 0; i < samples; i++) {
        final offset = 44 + i * 2;
        final sample = data.getInt16(offset, Endian.little);

        final wave = sin(i * 2 * pi * 35 / sampleRate);
        final changed = (sample * wave * 0.9)
            .round()
            .clamp(-32768, 32767);

        outData.setInt16(offset, changed, Endian.little);
      }
    }

    final dir = await getTemporaryDirectory();
    final resultPath =
        '${dir.path}/tear_effect_${DateTime.now().millisecondsSinceEpoch}.wav';

    await File(resultPath).writeAsBytes(output, flush: true);
    return resultPath;
  }

  Future<void> playAudio() async {
    if (busy) return;

    if (recording) {
      await stopRecord();
    }

    final path = originalPath;

    if (path == null || !await File(path).exists()) {
      setState(() => status = 'အရင် အသံဖမ်းပါ');
      return;
    }

    busy = true;

    try {
      await player.stop();

      if (effectPath != null) {
        final old = File(effectPath!);
        if (await old.exists()) await old.delete();
      }

      effectPath = await makeEffect(path);

      await player.setFilePath(effectPath!);

      if (mounted) {
        setState(() => status = '$voice Voice ဖွင့်နေပါတယ်');
      }

      await player.play();

      if (mounted) {
        setState(() => status = '$voice Voice ပြီးပါပြီ');
      }
    } catch (e) {
      if (mounted) {
        setState(() => status = 'ဖွင့်မရပါ: $e');
      }
    } finally {
      busy = false;
    }
  }

  void selectVoice(String? value) {
    if (value == null) return;

    setState(() {
      voice = value;
      status = '$voice Voice ရွေးထားသည်';
    });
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
                onTap: toggleCollapsed,
                child: Container(
                  width: 13,
                  height: 90,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: const [
                      BoxShadow(color: cyan, blurRadius: 12),
                    ],
                  ),
                ),
              )
            : Container(
                width: 230,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xF5081428),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: cyan, width: 1.5),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x6616C8FF),
                      blurRadius: 18,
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
                          size: 20,
                        ),
                        const SizedBox(width: 7),
                        const Expanded(
                          child: Text(
                            'TEAR VOICE',
                            style: TextStyle(
                              color: cyan,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        IconButton(
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          onPressed: toggleCollapsed,
                          icon: const Icon(
                            Icons.remove,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          onPressed: () =>
                              FlutterOverlayWindow.closeOverlay(),
                          icon: const Icon(
                            Icons.close,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                    const Divider(color: cyan),
                    Text(
                      recording ? '$seconds / 10 SEC' : status,
                      maxLines: 2,
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton(
                            onPressed: busy
                                ? null
                                : recording
                                    ? stopRecord
                                    : startRecord,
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
                        const SizedBox(width: 8),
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
                    const SizedBox(height: 8),
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'VOICE EFFECT',
                        style: TextStyle(
                          color: cyan,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        color: const Color(0xFF10233D),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: cyan.withOpacity(0.5),
                        ),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          isExpanded: true,
                          value: voice,
                          dropdownColor: const Color(0xFF10233D),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                          ),
                          items: effects.keys.map((name) {
                            return DropdownMenuItem(
                              value: name,
                              child: Text(name),
                            );
                          }).toList(),
                          onChanged: selectVoice,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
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
