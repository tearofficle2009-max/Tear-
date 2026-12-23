import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_audio_fx/flutter_audio_fx.dart';
import 'package:flutter_overlay_window/flutter_overlay_window.dart';
import 'package:just_audio/just_audio.dart' hide AudioEffect;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const VoiceChangerApp());
}

// This entry point runs in the separate Android overlay engine.
@pragma('vm:entry-point')
void overlayMain() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MaterialApp(
    debugShowCheckedModeBanner: false,
    home: FloatingVoicePanel(),
  ));
}

class VoiceChangerApp extends StatelessWidget {
  const VoiceChangerApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Game Voice Changer',
        theme: ThemeData(
          brightness: Brightness.dark,
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFFFF4FA3),
            brightness: Brightness.dark,
          ),
          scaffoldBackgroundColor: const Color(0xFF100D1B),
          useMaterial3: true,
        ),
        home: const SetupPage(),
      );
}

class SetupPage extends StatefulWidget {
  const SetupPage({super.key});
  @override
  State<SetupPage> createState() => _SetupPageState();
}

class _SetupPageState extends State<SetupPage> {
  bool _starting = false;
  bool _overlayActive = false;
  String _status = 'Microphone နဲ့ Floating permission ကို ခွင့်ပြုပြီး စတင်ပါ။';

  Future<void> _startFloating() async {
    setState(() => _starting = true);
    try {
      final mic = await Permission.microphone.request();
      if (!mic.isGranted) {
        setState(() => _status = 'Microphone permission ကို Allow လုပ်ပေးပါ။');
        return;
      }

      var overlayAllowed = await FlutterOverlayWindow.isPermissionGranted();
      if (!overlayAllowed) {
        overlayAllowed = await FlutterOverlayWindow.requestPermission() ?? false;
      }
      if (!overlayAllowed) {
        setState(() => _status = 'Display over other apps permission မရသေးပါ။ Settings မှာ Allow လုပ်ပါ။');
        return;
      }

      await FlutterOverlayWindow.showOverlay(
        height: 350,
        width: 292,
        enableDrag: true,
        overlayTitle: 'Game Voice Changer',
        overlayContent: '10-second voice effects panel is active',
      );
      setState(() {
        _overlayActive = true;
        _status = 'Floating ခလုတ် ပေါ်လာပါပြီ။ Game ကိုဖွင့်ပြီး အသုံးပြုနိုင်ပါပြီ။';
      });
    } catch (e) {
      setState(() => _status = 'Floating စတင်မရပါ: $e');
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  Future<void> _stopFloating() async {
    await FlutterOverlayWindow.closeOverlay();
    if (mounted) {
      setState(() {
        _overlayActive = false;
        _status = 'Floating ခလုတ်ကို ပိတ်လိုက်ပါပြီ။';
      });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('🎮 Game Voice Changer')),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF59267D), Color(0xFFB83280)],
                ),
                borderRadius: BorderRadius.circular(24),
              ),
              child: const Column(
                children: [
                  Icon(Icons.graphic_eq, size: 54),
                  SizedBox(height: 10),
                  Text('10-Second Voice Changer',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                  SizedBox(height: 8),
                  Text('Record → Change Voice → Play through Speaker',
                      textAlign: TextAlign.center),
                ],
              ),
            ),
            const SizedBox(height: 22),
            FilledButton.icon(
              onPressed: _starting ? null : (_overlayActive ? _stopFloating : _startFloating),
              icon: Icon(_overlayActive ? Icons.stop_circle : Icons.open_in_new),
              label: Text(_starting
                  ? 'ခွင့်ပြုချက် စစ်ဆေးနေပါတယ်...'
                  : (_overlayActive ? 'Floating ကို ပိတ်မယ်' : 'Floating Voice Changer ဖွင့်မယ်')),
            ),
            const SizedBox(height: 14),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(_status, textAlign: TextAlign.center),
              ),
            ),
            const SizedBox(height: 18),
            const Text('အသုံးပြုပုံ', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const Text('1. Floating Voice Changer ကို ဖွင့်ပါ။\n'
                '2. Android Settings မှ “Display over other apps” ကို Allow လုပ်ပါ။\n'
                '3. Game ကိုဖွင့်ပြီး Floating panel ကို နှိပ်ပါ။\n'
                '4. Record ကိုနှိပ်ပါ။ 10 စက္ကန့်ပြည့်လျှင် အလိုအလျောက်ရပ်ပါမယ်။\n'
                '5. Voice Effect ရွေးပြီး Change ကိုနှိပ်ပါ။\n'
                '6. Play ကိုနှိပ်ပြီး ဖုန်း Speaker ကနေ ပြန်ဖွင့်ပါ။'),
            const SizedBox(height: 16),
            const Text(
              'အရေးကြီး: အသံဖမ်းချိန်မှာ Game Mic ကို Android က ခဏ silence လုပ်နိုင်ပါတယ်။ '
              'Recording ရပ်ပြီးမှ ပြောင်းထားတဲ့အသံကို Speaker ကနေဖွင့်ပါ။ '
              'နားကြပ်/Bluetooth မသုံးဘဲ ဖုန်း Speaker ကို အသုံးပြုပါ။ '
              'Game Mic က Speaker အသံကို ဖမ်းမိမိက Game နဲ့ ဖုန်းအခြေအနေပေါ် မူတည်ပါတယ်။',
              style: TextStyle(color: Colors.amber, fontSize: 13),
            ),
          ],
        ),
      );
}

enum VoiceStyle { child, high, deep, robot, radio }

extension VoiceStyleInfo on VoiceStyle {
  String get title => switch (this) {
        VoiceStyle.child => 'Baby / Chipmunk',
        VoiceStyle.high => 'High Voice',
        VoiceStyle.deep => 'Deep Voice',
        VoiceStyle.robot => 'Robot',
        VoiceStyle.radio => 'Radio',
      };
  String get emoji => switch (this) {
        VoiceStyle.child => '👶',
        VoiceStyle.high => '👩',
        VoiceStyle.deep => '👨',
        VoiceStyle.robot => '🤖',
        VoiceStyle.radio => '📻',
      };
  List<AudioEffect> get chain => switch (this) {
        VoiceStyle.child || VoiceStyle.high => BuiltInPresets.chipmunk,
        VoiceStyle.deep => BuiltInPresets.deepVoice,
        VoiceStyle.robot => BuiltInPresets.robot,
        VoiceStyle.radio => BuiltInPresets.radioHost,
      };
}

class FloatingVoicePanel extends StatefulWidget {
  const FloatingVoicePanel({super.key});
  @override
  State<FloatingVoicePanel> createState() => _FloatingVoicePanelState();
}

class _FloatingVoicePanelState extends State<FloatingVoicePanel> {
  final AudioRecorder _recorder = AudioRecorder();
  final AudioPlayer _player = AudioPlayer();
  final AudioFxEngine _fx = AudioFxEngine();
  bool _recording = false;
  bool _working = false;
  bool _fxReady = false;
  int _session = 0;
  int _seconds = 0;
  String? _rawPath;
  String? _changedPath;
  String _status = 'Voice style ရွေးပြီး Record နှိပ်ပါ။';
  VoiceStyle _style = VoiceStyle.child;

  @override
  void initState() {
    super.initState();
    _initFx();
  }

  Future<void> _initFx() async {
    try {
      await _fx.init();
      if (mounted) setState(() => _fxReady = true);
    } catch (e) {
      if (mounted) setState(() => _status = 'Effect engine မစတင်နိုင်ပါ: $e');
    }
  }

  Future<String> _path(String prefix) async {
    final dir = await getApplicationDocumentsDirectory();
    return '${dir.path}/${prefix}_${DateTime.now().millisecondsSinceEpoch}.wav';
  }

  Future<void> _startRecord() async {
    if (_recording || _working) return;
    final permission = await Permission.microphone.status;
    if (!permission.isGranted) {
      setState(() => _status = 'Main app ထဲက Microphone permission ကို အရင် Allow လုပ်ပါ။');
      return;
    }
    try {
      final path = await _path('game_voice_raw');
      await _recorder.start(
        const RecordConfig(encoder: AudioEncoder.wav, sampleRate: 48000, numChannels: 1),
        path: path,
      );
      final session = ++_session;
      setState(() {
        _rawPath = path;
        _changedPath = null;
        _recording = true;
        _seconds = 0;
        _status = 'Recording... 10 စက္ကန့်အတွင်း အသံပြောပါ။';
      });
      for (var i = 1; i <= 10; i++) {
        await Future.delayed(const Duration(seconds: 1));
        if (!mounted || !_recording || session != _session) return;
        setState(() => _seconds = i);
      }
      if (mounted && _recording && session == _session) await _stopRecord();
    } catch (e) {
      if (mounted) setState(() { _recording = false; _status = 'Record မလုပ်နိုင်ပါ: $e'; });
    }
  }

  Future<void> _stopRecord() async {
    if (!_recording) return;
    ++_session;
    try {
      final saved = await _recorder.stop();
      if (!mounted) return;
      setState(() {
        _recording = false;
        if (saved != null) _rawPath = saved;
        _status = 'အသံဖမ်းပြီးပါပြီ။ Effect ရွေးပြီး Change ကိုနှိပ်ပါ။';
      });
    } catch (e) {
      if (mounted) setState(() { _recording = false; _status = 'Record ရပ်မရပါ: $e'; });
    }
  }

  Future<void> _changeVoice() async {
    final input = _rawPath;
    if (input == null || !File(input).existsSync()) {
      setState(() => _status = 'အရင်ဆုံး 10 စက္ကန့် အသံဖမ်းပါ။');
      return;
    }
    if (!_fxReady) {
      setState(() => _status = 'Effect engine အဆင်သင့် မဖြစ်သေးပါ။');
      return;
    }
    setState(() { _working = true; _status = '${_style.title} ပြောင်းနေပါတယ်...'; });
    try {
      final output = await _path('game_voice_${_style.name}');
      _fx.setChain(_style.chain);
      await _fx.processFile(inputPath: input, outputPath: output);
      if (!File(output).existsSync()) throw Exception('ပြောင်းထားသောဖိုင် မတွေ့ပါ။');
      if (mounted) setState(() { _changedPath = output; _status = 'ပြီးပါပြီ။ Play ကိုနှိပ်ပါ။'; });
    } catch (e) {
      if (mounted) setState(() => _status = 'Voice Effect မပြောင်းနိုင်ပါ: $e');
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _playChanged() async {
    final path = _changedPath;
    if (path == null) return;
    try {
      await _player.stop();
      await _player.setFilePath(path);
      await _player.play();
      if (mounted) setState(() => _status = 'Speaker ကနေ အသံပြန်ဖွင့်နေပါတယ်။ Game Mic ဖမ်းမိမိ စမ်းကြည့်ပါ။');
    } catch (e) {
      if (mounted) setState(() => _status = 'အသံဖွင့်မရပါ: $e');
    }
  }

  @override
  void dispose() {
    _recorder.dispose();
    _player.dispose();
    _fx.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: const Color(0xF51A1328),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: const Color(0xFFFF5CA8), width: 1.5),
            boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 16)],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(children: [
                const Icon(Icons.graphic_eq, color: Color(0xFFFF79B8)),
                const SizedBox(width: 7),
                const Expanded(child: Text('GAME VOICE', style: TextStyle(fontWeight: FontWeight.bold))),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
                  onPressed: () => FlutterOverlayWindow.closeOverlay(),
                  icon: const Icon(Icons.close, size: 18),
                ),
              ]),
              DropdownButton<VoiceStyle>(
                value: _style,
                isExpanded: true,
                dropdownColor: const Color(0xFF30213F),
                items: VoiceStyle.values.map((s) => DropdownMenuItem(
                  value: s, child: Text('${s.emoji}  ${s.title}'),
                )).toList(),
                onChanged: _recording || _working ? null : (v) { if (v != null) setState(() => _style = v); },
              ),
              const SizedBox(height: 5),
              Text(_recording ? '00:${_seconds.toString().padLeft(2, '0')} / 00:10' : '10 စက္ကန့် အသံဖမ်း',
                  style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _working ? null : (_recording ? _stopRecord : _startRecord),
                  icon: Icon(_recording ? Icons.stop : Icons.mic),
                  label: Text(_recording ? 'ရပ်မယ်' : '10s Record'),
                  style: FilledButton.styleFrom(
                    backgroundColor: _recording ? Colors.redAccent : const Color(0xFFE9449A),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: (_working || _recording || _rawPath == null) ? null : _changeVoice,
                  icon: _working
                      ? const SizedBox(width: 15, height: 15, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.auto_fix_high),
                  label: Text(_working ? 'ပြောင်းနေသည်...' : 'Change Voice'),
                ),
              ),
              SizedBox(
                width: double.infinity,
                child: FilledButton.tonalIcon(
                  onPressed: _changedPath == null ? null : _playChanged,
                  icon: const Icon(Icons.volume_up),
                  label: const Text('Speaker ကနေ Play'),
                ),
              ),
              const SizedBox(height: 5),
              Text(_status, textAlign: TextAlign.center,
                  maxLines: 3, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11, color: Colors.white70)),
            ],
          ),
        ),
      );
}
