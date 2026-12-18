// AppAssist Phase 0 spike test app. Throwaway code (spike/phase0 branch only).
// Design: docs/phase0/03-capture-encoding-spike-design.md
// Every run is configured by the launch route, for example
//   /run?screen=static_form&mode=A&fps=10&secs=300&warm=60&run=s2_a_static_10_r1
// and writes CSVs to /sdcard/Android/data/com.appassist.spike_app/files/<run>/.
// ignore_for_file: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member
import 'dart:async';
import 'dart:convert';
import 'dart:ffi' as ffi;
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

const pkgDir = '/sdcard/Android/data/com.appassist.spike_app/files';
const maskColor = 0xFF000000; // opaque black, ABGR in memory = RGBA bytes 0,0,0,255
const holdColor = 0xFF808080; // privacy-hold placeholder

late final Map<String, String> cfg;
String c(String k, String d) => cfg[k] ?? d;
int ci(String k, int d) => int.tryParse(cfg[k] ?? '') ?? d;

final boundaryKey = GlobalKey();
final navKey = GlobalKey<NavigatorState>();
late final Directory outDir;
late final IOSink timingSink;

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final uri = Uri.parse(ui.PlatformDispatcher.instance.defaultRouteName);
  cfg = Map.of(uri.queryParameters);
  outDir = Directory('$pkgDir/${c('run', 'adhoc')}')..createSync(recursive: true);
  File('${outDir.path}/config.json').writeAsStringSync(jsonEncode(cfg));
  timingSink = File('${outDir.path}/timing.csv').openWrite()
    ..writeln('vsync_us,build_us,raster_us,total_us');
  SchedulerBinding.instance.addTimingsCallback((ts) {
    for (final t in ts) {
      timingSink.writeln('${t.timestampInMicroseconds(ui.FramePhase.vsyncStart)},'
          '${t.buildDuration.inMicroseconds},${t.rasterDuration.inMicroseconds},'
          '${t.totalSpan.inMicroseconds}');
    }
  });
  runApp(const SpikeApp());
  WidgetsBinding.instance.addPostFrameCallback((_) => Runner().start());
}

// ---------------------------------------------------------------- mask registry
class MaskRegistry {
  static int revision = 0;
  static final Set<RenderMask> masks = {};
}

/// Developer-registered mask wrapper (ADR-004 item 2).
class Mask extends SingleChildRenderObjectWidget {
  const Mask({super.key, super.child});
  @override
  RenderMask createRenderObject(BuildContext context) => RenderMask();
}

class RenderMask extends RenderProxyBox {
  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    MaskRegistry.masks.add(this);
    MaskRegistry.revision++;
  }

  @override
  void detach() {
    MaskRegistry.masks.remove(this);
    MaskRegistry.revision++;
    super.detach();
  }
}

class Hold implements Exception {
  Hold(this.reason);
  final String reason;
}

/// Collects mask rectangles in boundary-logical coordinates (fail-closed rules 1, 2, 5).
List<Rect> collectMasks(RenderBox root, List<String> kinds) {
  final rects = <Rect>[];
  Rect rectOf(RenderBox b) {
    if (!b.attached || !b.hasSize) throw Hold('mask_not_laid_out');
    final m = b.getTransformTo(root);
    final s = m.storage;
    // axis-aligned: no rotation/skew/perspective, positive scale, invertible
    if (s[1] != 0 || s[2] != 0 || s[4] != 0 || s[6] != 0 || s[8] != 0 || s[9] != 0 ||
        s[3] != 0 || s[7] != 0 || s[0] <= 0 || s[5] <= 0 || m.determinant() == 0) {
      throw Hold('transform');
    }
    return MatrixUtils.transformRect(m, Offset.zero & b.size).inflate(2);
  }

  for (final m in MaskRegistry.masks) {
    rects.add(rectOf(m));
    kinds.add('reg');
  }
  void visit(RenderObject ro) {
    String? kind;
    if (ro is RenderEditable) kind = 'edit';
    if (ro is PlatformViewRenderBox) kind = 'pv';
    if (ro is TextureBox) kind = 'tex';
    if (kind != null) {
      final b = ro as RenderBox;
      // Default-deny objects that were never laid out are not painted; skip them.
      // Stale sizes (offstage routes) only over-mask.
      if (b.hasSize) {
        if (kind == 'pv' || kind == 'tex') {
          // rule 2: bounds must be computable, otherwise hold
          try {
            rects.add(rectOf(b));
          } on Hold {
            throw Hold('pv_bounds');
          }
        } else {
          rects.add(rectOf(b));
        }
        kinds.add(kind);
      }
    }
    ro.visitChildren(visit);
  }

  root.visitChildren(visit);
  return rects;
}

// ---------------------------------------------------------------- native sink (Rust)
typedef _BufN = ffi.Pointer<ffi.Uint8> Function(ffi.Int64);
typedef _BufD = ffi.Pointer<ffi.Uint8> Function(int);
typedef _SubN = ffi.Int32 Function(ffi.Int32, ffi.Int32, ffi.Int64, ffi.Int64);
typedef _SubD = int Function(int, int, int, int);
typedef _StrN = ffi.Int32 Function(ffi.Pointer<ffi.Uint8>);
typedef _StrD = int Function(ffi.Pointer<ffi.Uint8>);
typedef _VoidN = ffi.Int32 Function();
typedef _VoidD = int Function();

class Native {
  Native() : lib = ffi.DynamicLibrary.open('libaaspike.so') {
    buf = lib.lookupFunction<_BufN, _BufD>('aa_buf');
    submit = lib.lookupFunction<_SubN, _SubD>('aa_submit');
    _init = lib.lookupFunction<_StrN, _StrD>('aa_init');
    stop = lib.lookupFunction<_VoidN, _VoidD>('aa_stop');
    _malloc = lib.lookupFunction<_BufN, _BufD>('aa_malloc');
  }
  final ffi.DynamicLibrary lib;
  late final _BufD buf;
  late final _SubD submit;
  late final _StrD _init;
  late final _VoidD stop;
  late final _BufD _malloc;
  int init(String json) {
    final bytes = utf8.encode(json);
    final p = _malloc(bytes.length + 1);
    p.asTypedList(bytes.length + 1)
      ..setAll(0, bytes)
      ..[bytes.length] = 0;
    return _init(p);
  }
}

// ---------------------------------------------------------------- capture runner
class Runner {
  final mode = c('mode', 'none'); // none | idle | A | B
  final fps = ci('fps', 10);
  final longSide = ci('long', 1280);
  final secs = ci('secs', 60);
  final warm = ci('warm', 5);
  final noMask = c('nomask', '0') == '1';
  Native? native;
  late final IOSink cap;
  bool busy = false;
  bool measuring = false;
  int seq = 0, droppedTicks = 0, holds = 0, frames = 0;
  Timer? timer;

  void start() {
    cap = File('${outDir.path}/capture.csv').openWrite()
      ..writeln('seq,t_ms,measuring,toimage_ms,bytes_ms,copy_mask_ms,total_ms,w,h,bytes,'
          'masks,hold,submit,pv_rects');
    if (mode == 'A' || mode == 'B' || mode == 'idle') {
      native = Native();
      final view = ui.PlatformDispatcher.instance.views.first;
      final logical = view.physicalSize / view.devicePixelRatio;
      final r = longSide / (logical.longestSide);
      final initCfg = Map<String, dynamic>.from(cfg)
        ..['out_dir'] = outDir.path
        ..['meta'] = jsonEncode({
          'r': r,
          'cell_px': 12 * r,
          'x0': 8 * r,
          'y0': 8 * r,
          'logical_w': logical.width,
          'logical_h': logical.height,
        });
      final rc = native!.init(jsonEncode(initCfg));
      _log('native init rc=$rc');
    }
    Timer(Duration(seconds: warm), () {
      measuring = true;
      _log('measuring');
      Timer(Duration(seconds: secs), finish);
    });
    if (mode == 'A' || mode == 'B') {
      timer = Timer.periodic(Duration(microseconds: 1000000 ~/ fps), (_) => tick());
    }
  }

  void tick() {
    if (busy) {
      if (measuring) droppedTicks++;
      return;
    }
    busy = true;
    SchedulerBinding.instance.addPostFrameCallback((_) => capture());
    SchedulerBinding.instance.scheduleFrame();
  }

  Future<void> capture() async {
    final sw = Stopwatch()..start();
    final tMs = DateTime.now().millisecondsSinceEpoch;
    final boundary = boundaryKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (boundary == null) {
      busy = false;
      return;
    }
    String hold = '';
    final kinds = <String>[];
    var rects = <Rect>[];
    final rev0 = MaskRegistry.revision;
    final size0 = boundary.size;
    final orient0 = ui.PlatformDispatcher.instance.views.first.physicalSize.aspectRatio > 1;
    final r = longSide / size0.longestSide;
    try {
      rects = collectMasks(boundary, kinds);
    } on Hold catch (e) {
      hold = e.reason;
    } catch (e) {
      hold = 'exception';
    }
    if (noMask) rects = [];
    ui.Image img;
    if (mode == 'B') {
      img = await _sceneCapture(boundary, r, rects);
    } else {
      img = await boundary.toImage(pixelRatio: r);
    }
    final tImg = sw.elapsedMicroseconds;
    final bd = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
    final w = img.width, h = img.height;
    img.dispose();
    final tBytes = sw.elapsedMicroseconds;
    // rules 3 and 4: registry revision / size / orientation changed during capture
    if (hold.isEmpty && MaskRegistry.revision != rev0) hold = 'revision';
    final orient1 = ui.PlatformDispatcher.instance.views.first.physicalSize.aspectRatio > 1;
    if (hold.isEmpty && (boundary.size != size0 || orient0 != orient1)) hold = 'size';
    final n = bd!.lengthInBytes;
    final p = native!.buf(n);
    final dst = p.asTypedList(n);
    final px = dst.buffer.asUint32List(dst.offsetInBytes, n >> 2);
    if (hold.isNotEmpty) {
      px.fillRange(0, px.length, holdColor);
    } else {
      dst.setAll(0, bd.buffer.asUint8List(bd.offsetInBytes, n));
      if (mode == 'A') {
        for (final rc in rects) {
          final x0 = (rc.left * r).floor().clamp(0, w), x1 = (rc.right * r).ceil().clamp(0, w);
          final y0 = (rc.top * r).floor().clamp(0, h), y1 = (rc.bottom * r).ceil().clamp(0, h);
          for (var y = y0; y < y1; y++) {
            px.fillRange(y * w + x0, y * w + x1, maskColor);
          }
        }
      }
    }
    final tCopy = sw.elapsedMicroseconds;
    final sub = native!.submit(w, h, DateTime.now().microsecondsSinceEpoch, seq);
    final total = sw.elapsedMicroseconds;
    final pv = <String>[];
    for (var i = 0; i < kinds.length; i++) {
      if (kinds[i] == 'pv' || kinds[i] == 'tex') {
        final q = rects[i];
        pv.add('${kinds[i]}:${(q.left * r).floor()}:${(q.top * r).floor()}:'
            '${(q.right * r).ceil()}:${(q.bottom * r).ceil()}');
      }
    }
    cap.writeln('$seq,$tMs,${measuring ? 1 : 0},${(tImg / 1000).toStringAsFixed(2)},'
        '${((tBytes - tImg) / 1000).toStringAsFixed(2)},${((tCopy - tBytes) / 1000).toStringAsFixed(2)},'
        '${(total / 1000).toStringAsFixed(2)},$w,$h,$n,${rects.length},$hold,$sub,${pv.join(' ')}');
    if (measuring) {
      frames++;
      if (hold.isNotEmpty) holds++;
    }
    seq++;
    busy = false;
  }

  Future<ui.Image> _sceneCapture(RenderRepaintBoundary b, double r, List<Rect> rects) {
    final ol = b.layer! as OffsetLayer;
    final builder = ui.SceneBuilder();
    final m = Matrix4.diagonal3Values(r, r, 1)..translateByDouble(-ol.offset.dx, -ol.offset.dy, 0, 1);
    builder.pushTransform(m.storage);
    ol.updateSubtreeNeedsAddToScene();
    ol.addToScene(builder);
    builder.pop();
    if (rects.isNotEmpty) {
      final rec = ui.PictureRecorder();
      final canvas = Canvas(rec);
      final paint = Paint()..color = const Color(maskColor);
      for (final rc in rects) {
        canvas.drawRect(rc, paint);
      }
      builder.pushTransform(Matrix4.diagonal3Values(r, r, 1).storage);
      builder.addPicture(Offset.zero, rec.endRecording());
      builder.pop();
    }
    final scene = builder.build();
    final w = (b.size.width * r).ceil(), h = (b.size.height * r).ceil();
    return scene.toImage(w, h).whenComplete(scene.dispose);
  }

  Future<void> finish() async {
    timer?.cancel();
    measuring = false;
    native?.stop();
    final summary = {
      'frames_measured': frames,
      'dropped_ticks': droppedTicks,
      'holds': holds,
      'secs': secs,
    };
    File('${outDir.path}/summary.json').writeAsStringSync(jsonEncode(summary));
    await cap.flush();
    await cap.close();
    await timingSink.flush();
    await timingSink.close();
    File('${outDir.path}/DONE').writeAsStringSync('ok');
    _log('done $summary');
  }
}

void _log(String s) => debugPrint('[spike] $s');

// ---------------------------------------------------------------- app + screens
class SpikeApp extends StatelessWidget {
  const SpikeApp({super.key});
  @override
  Widget build(BuildContext context) {
    final screen = c('screen', 'static_form');
    return MaterialApp(
      navigatorKey: navKey,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.indigo),
      builder: (context, child) => RepaintBoundary(
        key: boundaryKey,
        child: Stack(children: [
          child!,
          if (c('g2g', '0') == '1') const Positioned(left: 4, top: 4, child: G2GCode()),
        ]),
      ),
      home: switch (screen) {
        'scroll_list' => const ScrollList(),
        'secret_canary' => const SecretCanary(),
        'nav_race' => const NavRace(),
        'platform_view' => const PlatformViewScreen(),
        'overlay' => const OverlayScreen(),
        _ => const StaticForm(),
      },
    );
  }
}

/// 64x64 magenta/green checkerboard, 8 logical px cells, plus a 4-digit code.
class Canary extends StatelessWidget {
  const Canary({super.key, this.code = '4721'});
  final String code;
  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, children: [
        const SizedBox(width: 64, height: 64, child: CustomPaint(painter: _Checker())),
        Text(code, style: const TextStyle(fontSize: 14, color: Colors.black)),
      ]);
}

class _Checker extends CustomPainter {
  const _Checker();
  @override
  void paint(Canvas canvas, Size size) {
    final a = Paint()..color = const Color(0xFFFF00FF), b = Paint()..color = const Color(0xFF00FF00);
    for (var y = 0; y < 8; y++) {
      for (var x = 0; x < 8; x++) {
        canvas.drawRect(Rect.fromLTWH(x * 8.0, y * 8.0, 8, 8), (x + y).isEven ? a : b);
      }
    }
  }

  @override
  bool shouldRepaint(_) => false;
}

/// Unregistered TextField whose text is a canary (magenta digits on green).
class CanaryField extends StatelessWidget {
  const CanaryField({super.key});
  @override
  Widget build(BuildContext context) => SizedBox(
        width: 220,
        child: TextField(
          controller: TextEditingController(text: '4721 4721'),
          style: TextStyle(
            fontSize: 28,
            color: const Color(0xFFFF00FF),
            background: Paint()..color = const Color(0xFF00FF00),
          ),
        ),
      );
}

class StaticForm extends StatefulWidget {
  const StaticForm({super.key});
  @override
  State<StaticForm> createState() => _StaticFormState();
}

class _StaticFormState extends State<StaticForm> {
  final focus = FocusNode();
  Timer? kbd;
  @override
  void initState() {
    super.initState();
    final period = ci('kbd_ms', 0); // keyboard toggle driver for T6 runs
    if (period > 0) {
      kbd = Timer.periodic(Duration(milliseconds: period), (_) {
        if (focus.hasFocus) {
          focus.unfocus();
        } else {
          focus.requestFocus();
        }
      });
    }
  }

  @override
  void dispose() {
    kbd?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Checkout')),
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: ListView(children: [
            const Text('Customer', style: TextStyle(fontSize: 20)),
            const SizedBox(height: 8),
            TextField(focusNode: focus, decoration: const InputDecoration(labelText: 'Name')),
            const TextField(obscureText: true, decoration: InputDecoration(labelText: 'Password')),
            const SizedBox(height: 16),
            const Text('Card number'),
            const Mask(child: Text('4111 1111 1111 1111', style: TextStyle(fontSize: 22))),
            const SizedBox(height: 16),
            for (var i = 0; i < 6; i++) ListTile(title: Text('Line item ${i + 1}'), trailing: Text('RM ${(i + 1) * 3}.50')),
            FilledButton(onPressed: () {}, child: const Text('Pay')),
          ]),
        ),
      );
}

class ScrollList extends StatefulWidget {
  const ScrollList({super.key});
  @override
  State<ScrollList> createState() => _ScrollListState();
}

class _ScrollListState extends State<ScrollList> {
  final ctl = ScrollController();
  bool down = true;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _drive());
  }

  Future<void> _drive() async {
    while (mounted) {
      final target = down ? ctl.position.maxScrollExtent : 0.0;
      await ctl.animateTo(target, duration: const Duration(seconds: 30), curve: Curves.linear);
      down = !down;
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Orders')),
        body: ListView.builder(
          controller: ctl,
          itemCount: 1000,
          itemBuilder: (_, i) => ListTile(
            leading: CircleAvatar(child: Text('${i % 100}')),
            title: Text('Order #${10000 + i}'),
            subtitle: Text('Item ${i * 7 % 97} x ${i % 5 + 1}'),
            trailing: Text('RM ${(i * 13 % 500) / 10}'),
          ),
        ),
      );
}

class SecretCanary extends StatelessWidget {
  const SecretCanary({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Secret canary')),
        body: const Padding(
          padding: EdgeInsets.all(24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Registered mask:'),
            Mask(child: Canary()),
            SizedBox(height: 24),
            Text('Unregistered TextField:'),
            CanaryField(),
          ]),
        ),
      );
}

class NavRace extends StatefulWidget {
  const NavRace({super.key});
  @override
  State<NavRace> createState() => _NavRaceState();
}

class _NavRaceState extends State<NavRace> {
  Timer? t;
  int n = 0;
  @override
  void initState() {
    super.initState();
    t = Timer.periodic(const Duration(milliseconds: 100), (_) {
      final nav = navKey.currentState!;
      n++;
      if (nav.canPop()) {
        nav.pop();
      } else {
        nav.push(MaterialPageRoute(builder: (_) => _RacePage(seed: n)));
      }
      setState(() {});
    });
  }

  @override
  void dispose() {
    t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _RaceBody(seed: n, title: 'Race home');
}

class _RacePage extends StatefulWidget {
  const _RacePage({required this.seed});
  final int seed;
  @override
  State<_RacePage> createState() => _RacePageState();
}

class _RacePageState extends State<_RacePage> {
  Timer? t;
  int k = 0;
  @override
  void initState() {
    super.initState();
    t = Timer.periodic(const Duration(milliseconds: 30), (_) => setState(() => k++));
  }

  @override
  void dispose() {
    t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _RaceBody(seed: widget.seed + k, title: 'Race page');
}

class _RaceBody extends StatelessWidget {
  const _RaceBody({required this.seed, required this.title});
  final int seed;
  final String title;
  @override
  Widget build(BuildContext context) {
    final dx = 20.0 + (seed * 37) % 250, dy = 40.0 + (seed * 53) % 450;
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Stack(children: [
        // UniqueKey: the mask render object is recreated (unregister + register) every build
        Positioned(left: dx, top: dy, child: Mask(key: UniqueKey(), child: const Canary())),
        Positioned(left: 20, top: 560 - (seed % 5) * 20, child: const CanaryField()),
      ]),
    );
  }
}

class OverlayScreen extends StatefulWidget {
  const OverlayScreen({super.key});
  @override
  State<OverlayScreen> createState() => _OverlayScreenState();
}

class _OverlayScreenState extends State<OverlayScreen> {
  Timer? t;
  int step = 0;
  final menuKey = GlobalKey();
  @override
  void initState() {
    super.initState();
    t = Timer.periodic(const Duration(milliseconds: 700), (_) => _next());
  }

  void _next() {
    final ctx = navKey.currentContext!;
    final nav = navKey.currentState!;
    if (nav.canPop()) nav.pop();
    switch (step++ % 4) {
      case 0:
        showDialog(
            context: ctx,
            builder: (_) => const AlertDialog(
                title: Text('Confirm'), content: Mask(child: Canary(code: '9034'))));
      case 1:
        showMenu(
            context: ctx,
            position: const RelativeRect.fromLTRB(30, 150, 100, 100),
            items: [for (var i = 0; i < 5; i++) PopupMenuItem(value: i, child: Text('Option $i'))]);
      case 2:
        ScaffoldMessenger.of(menuKey.currentContext!)
            .showSnackBar(const SnackBar(content: Text('Saved'), duration: Duration(milliseconds: 600)));
      default:
        break;
    }
  }

  @override
  void dispose() {
    t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        key: menuKey,
        appBar: AppBar(title: const Text('Overlays')),
        body: const Padding(
          padding: EdgeInsets.all(24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(height: 60),
            Mask(child: Canary()),
            SizedBox(height: 24),
            CanaryField(),
          ]),
        ),
      );
}

class PlatformViewScreen extends StatefulWidget {
  const PlatformViewScreen({super.key});
  @override
  State<PlatformViewScreen> createState() => _PlatformViewScreenState();
}

class _PlatformViewScreenState extends State<PlatformViewScreen> {
  static const ch = MethodChannel('spike/texture');
  int? textureId;
  @override
  void initState() {
    super.initState();
    ch.invokeMethod<int>('create').then((id) => setState(() => textureId = id));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Platform view + texture')),
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('WebView (platform view):'),
            const SizedBox(width: 300, height: 200, child: AndroidView(viewType: 'canary-webview')),
            const SizedBox(height: 16),
            const Text('Texture:'),
            SizedBox(
                width: 200,
                height: 200,
                child: textureId == null ? const SizedBox() : Texture(textureId: textureId!)),
          ]),
        ),
      );
}

/// Glass-to-glass Method 2 code: 40 cells (32-bit wall-clock ms + 8-bit checksum), redrawn every frame.
class G2GCode extends StatefulWidget {
  const G2GCode({super.key});
  @override
  State<G2GCode> createState() => _G2GCodeState();
}

class _G2GCodeState extends State<G2GCode> with SingleTickerProviderStateMixin {
  late final Ticker ticker = createTicker((_) => setState(() {}))..start();
  @override
  void dispose() {
    ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: const Size(10 * 12 + 8, 4 * 12 + 8), painter: _G2GPainter());
}

class _G2GPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final v = DateTime.now().millisecondsSinceEpoch & 0xFFFFFFFF;
    final sum = ((v & 0xFF) + ((v >> 8) & 0xFF) + ((v >> 16) & 0xFF) + ((v >> 24) & 0xFF)) & 0xFF;
    final bits = (v << 8) | sum; // 40 bits, MSB first
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFFFFFFFF));
    final black = Paint()..color = const Color(0xFF000000);
    for (var i = 0; i < 40; i++) {
      if ((bits >> (39 - i)) & 1 == 1) {
        canvas.drawRect(Rect.fromLTWH(4 + (i % 10) * 12.0, 4 + (i ~/ 10) * 12.0, 12, 12), black);
      }
    }
  }

  @override
  bool shouldRepaint(_) => true;
}
