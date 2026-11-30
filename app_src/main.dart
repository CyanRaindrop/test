import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter/material.dart';
import 'package:gal/gal.dart';
import 'package:share_plus/share_plus.dart';

const double circleRatio = 0.2;
const Color fallbackLight = Color(0xFFFFFFFF);
const Color fallbackDark = Color(0xFF000000);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Color light = fallbackLight;
  Color dark = fallbackDark;
  try {
    final p = await DynamicColorPlugin.getCorePalette();
    if (p != null) {
      light = Color(p.neutral.get(99));
      dark = Color(p.neutral.get(10));
    }
  } catch (_) {}
  runApp(MyApp(light: light, dark: dark));
}

class MyApp extends StatelessWidget {
  final Color light;
  final Color dark;
  const MyApp({super.key, required this.light, required this.dark});

  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'H2',
        themeMode: ThemeMode.system,
        theme: ThemeData(
            brightness: Brightness.light, scaffoldBackgroundColor: light),
        darkTheme: ThemeData(
            brightness: Brightness.dark, scaffoldBackgroundColor: dark),
        home: const SplashPage(),
      );
}

// ───────────── 启动弹跳页（不变） ─────────────
class SplashPage extends StatefulWidget {
  const SplashPage({super.key});
  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController ctrl;
  late final Animation<double> scale;

  @override
  void initState() {
    super.initState();
    ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 900));
    scale = CurvedAnimation(parent: ctrl, curve: Curves.elasticOut);
    Future.delayed(const Duration(milliseconds: 100), () {
      if (mounted) ctrl.forward();
    });
    Future.delayed(const Duration(milliseconds: 1200), () {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(PageRouteBuilder(
        pageBuilder: (_, __, ___) => const HomePage(),
        transitionsBuilder: (_, a, __, child) =>
            FadeTransition(opacity: a, child: child),
        transitionDuration: const Duration(milliseconds: 300),
      ));
    });
  }

  @override
  void dispose() {
    ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final d = MediaQuery.of(context).size.width * circleRatio;
    return Scaffold(
      body: Center(
        child: ScaleTransition(
          scale: scale,
          child: Image.asset('assets/logo.png', width: d, height: d),
        ),
      ),
    );
  }
}

// ───────────── 主页：渐变生成器 ─────────────
enum GType { linear, radial, sweep }

// ★ 导出尺寸：名称 + 宽 + 高（单位：像素）
class SizePreset {
  final String label;
  final int w, h;
  const SizePreset(this.label, this.w, this.h);
  String get text => '${label.isEmpty ? '' : '$label '}$w×$h';
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  bool landscape = false;
  GType type = GType.linear;
  List<Color> colors = [const Color(0xFF54A0FF), const Color(0xFFFF9FF3)];
  int sel = 0;
  double angle = 45;
  int sizeIdx = 0; // 当前选中的导出尺寸
  bool busy = false; // 正在生成图片时为 true，避免重复点击

  static const presets = [
    Color(0xFFFF6B6B), Color(0xFFFF9F43), Color(0xFFFECA57),
    Color(0xFF1DD1A1), Color(0xFF00D2D3), Color(0xFF54A0FF),
    Color(0xFF5F27CD), Color(0xFFFF9FF3), Color(0xFF2E86DE),
    Color(0xFF222F3E), Color(0xFFFFFFFF), Color(0xFF8395A7),
  ];

  // ★ 导出尺寸列表：竖屏的第一项是本机分辨率，其余是常见尺寸
  List<SizePreset> sizeList() {
    if (landscape) {
      return const [
        SizePreset('1080p', 1920, 1080),
        SizePreset('2K', 2560, 1440),
        SizePreset('4K', 3840, 2160),
      ];
    }
    final mq = MediaQuery.of(context);
    final dpr = mq.devicePixelRatio;
    return [
      SizePreset('本机', (mq.size.width * dpr).round(),
          (mq.size.height * dpr).round()),
      const SizePreset('', 1080, 1920),
      const SizePreset('', 1080, 2400),
      const SizePreset('', 1440, 3200),
    ];
  }

  Gradient buildGradient() {
    final rad = angle * pi / 180;
    switch (type) {
      case GType.linear:
        final dx = cos(rad), dy = sin(rad);
        return LinearGradient(
            begin: Alignment(-dx, -dy),
            end: Alignment(dx, dy),
            colors: colors);
      case GType.radial:
        return RadialGradient(radius: 1.0, colors: colors);
      case GType.sweep:
        return SweepGradient(
            transform: GradientRotation(rad),
            colors: [...colors, colors.first]);
    }
  }

  void randomize() {
    final r = Random();
    final h = r.nextDouble() * 360;
    setState(() {
      colors = List.generate(
          colors.length,
          (i) => HSVColor.fromAHSV(
                  1,
                  (h + i * (40 + r.nextDouble() * 80)) % 360,
                  0.45 + r.nextDouble() * 0.45,
                  0.75 + r.nextDouble() * 0.25)
              .toColor());
      angle = r.nextDouble() * 360;
    });
  }

  void openPicker() {
    final i = sel;
    showModalBottomSheet(
      context: context,
      builder: (_) => HsvPicker(
        initial: colors[i],
        onChanged: (c) => setState(() => colors[i] = c),
      ),
    );
  }

  // ───── ★ 导出部分 ─────

  // 按目标尺寸，把当前渐变画成 PNG 图片数据
  Future<Uint8List> renderPng(SizePreset p) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final rect = Rect.fromLTWH(0, 0, p.w.toDouble(), p.h.toDouble());
    canvas.drawRect(rect, Paint()..shader = buildGradient().createShader(rect));
    final picture = recorder.endRecording();
    final img = await picture.toImage(p.w, p.h);
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    img.dispose();
    return data!.buffer.asUint8List();
  }

  void toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  // 保存到相册（相册里会出现名为 H2 的文件夹）
  Future<void> save() async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final p = sizeList()[sizeIdx];
      final bytes = await renderPng(p);
      if (!await Gal.hasAccess()) {
        if (!await Gal.requestAccess()) {
          toast('没有相册权限，无法保存');
          return;
        }
      }
      final file = File(
          '${Directory.systemTemp.path}/H2_${DateTime.now().millisecondsSinceEpoch}.png');
      await file.writeAsBytes(bytes);
      await Gal.putImage(file.path, album: 'H2');
      toast('已保存到相册：${p.w}×${p.h}');
    } catch (e) {
      toast('保存失败：$e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  // 分享：调出系统分享面板，可发给微信、邮箱、网盘等
  Future<void> shareImage() async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final p = sizeList()[sizeIdx];
      final bytes = await renderPng(p);
      await SharePlus.instance.share(ShareParams(
        files: [XFile.fromData(bytes, mimeType: 'image/png')],
        fileNameOverrides: ['H2_${p.w}x${p.h}.png'],
      ));
    } catch (e) {
      toast('分享失败：$e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget dot(Color c,
      {bool selected = false,
      double size = 36,
      VoidCallback? onTap,
      VoidCallback? onLong}) {
    return GestureDetector(
      onTap: onTap,
      onLongPress: onLong,
      child: Container(
        width: size,
        height: size,
        margin: const EdgeInsets.only(right: 8),
        decoration: BoxDecoration(
          color: c,
          shape: BoxShape.circle,
          border: Border.all(
              color: selected
                  ? Theme.of(context).colorScheme.primary
                  : Colors.black26,
              width: selected ? 3 : 1),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sizes = sizeList();
    if (sizeIdx >= sizes.length) sizeIdx = 0;
    final cur = sizes[sizeIdx];
    // ★ 预览比例 = 当前选中的导出尺寸的比例，所见即所得
    final ratio = cur.w / cur.h;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: GestureDetector(
                    onTap: randomize,
                    child: AspectRatio(
                      aspectRatio: ratio,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: DecoratedBox(
                            decoration:
                                BoxDecoration(gradient: buildGradient())),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // 竖屏 / 横屏
                  Row(children: [
                    Expanded(
                      child: SegmentedButton<bool>(
                        segments: const [
                          ButtonSegment(
                              value: false,
                              label: Text('竖屏'),
                              icon: Icon(Icons.smartphone)),
                          ButtonSegment(
                              value: true,
                              label: Text('横屏'),
                              icon: Icon(Icons.desktop_windows)),
                        ],
                        selected: {landscape},
                        onSelectionChanged: (s) => setState(() {
                          landscape = s.first;
                          sizeIdx = 0;
                        }),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 8),

                  // ★ 导出尺寸选择（可左右滑动）
                  SizedBox(
                    height: 40,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        for (int i = 0; i < sizes.length; i++)
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(sizes[i].text),
                              selected: i == sizeIdx,
                              onSelected: (_) => setState(() => sizeIdx = i),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),

                  // 渐变类型
                  Row(children: [
                    Expanded(
                      child: SegmentedButton<GType>(
                        segments: const [
                          ButtonSegment(value: GType.linear, label: Text('线性')),
                          ButtonSegment(value: GType.radial, label: Text('径向')),
                          ButtonSegment(value: GType.sweep, label: Text('扫描')),
                        ],
                        selected: {type},
                        onSelectionChanged: (s) =>
                            setState(() => type = s.first),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 12),

                  // 颜色点
                  Row(children: [
                    for (int i = 0; i < colors.length; i++)
                      dot(colors[i],
                          selected: i == sel,
                          onTap: () => setState(() => sel = i),
                          onLong: () {
                            if (colors.length > 2) {
                              setState(() {
                                colors.removeAt(i);
                                if (sel >= colors.length) {
                                  sel = colors.length - 1;
                                }
                              });
                            }
                          }),
                    if (colors.length < 3)
                      GestureDetector(
                        onTap: () => setState(() {
                          colors.add(HSVColor.fromAHSV(
                                  1, Random().nextDouble() * 360, 0.6, 0.95)
                              .toColor());
                          sel = colors.length - 1;
                        }),
                        child: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.black26)),
                          child: const Icon(Icons.add, size: 20),
                        ),
                      ),
                    const Spacer(),
                    IconButton.filledTonal(
                        onPressed: openPicker,
                        icon: const Icon(Icons.palette)),
                  ]),
                  const SizedBox(height: 8),

                  // 预设色
                  SizedBox(
                    height: 32,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        for (final c in presets)
                          dot(c,
                              size: 28,
                              onTap: () => setState(() => colors[sel] = c)),
                      ],
                    ),
                  ),

                  // 角度
                  if (type != GType.radial)
                    Row(children: [
                      const Text('角度'),
                      Expanded(
                        child: Slider(
                            value: angle,
                            min: 0,
                            max: 360,
                            onChanged: (v) => setState(() => angle = v)),
                      ),
                      SizedBox(width: 40, child: Text('${angle.round()}°')),
                    ]),

                  // ★ 底部三个按钮：随机 / 保存 / 分享
                  Row(children: [
                    Expanded(
                      child: FilledButton.tonalIcon(
                          onPressed: busy ? null : randomize,
                          icon: const Icon(Icons.shuffle),
                          label: const Text('随机')),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton.icon(
                          onPressed: busy ? null : save,
                          icon: const Icon(Icons.download),
                          label: Text(busy ? '生成中…' : '保存')),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                          onPressed: busy ? null : shareImage,
                          icon: const Icon(Icons.share),
                          label: const Text('分享')),
                    ),
                  ]),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ───────────── 调色面板（不变） ─────────────
class HsvPicker extends StatefulWidget {
  final Color initial;
  final ValueChanged<Color> onChanged;
  const HsvPicker({super.key, required this.initial, required this.onChanged});
  @override
  State<HsvPicker> createState() => _HsvPickerState();
}

class _HsvPickerState extends State<HsvPicker> {
  late HSVColor hsv = HSVColor.fromColor(widget.initial);

  void update(HSVColor v) {
    setState(() => hsv = v);
    widget.onChanged(v.toColor());
  }

  Widget row(String label, double v, double max, ValueChanged<double> cb) =>
      Row(children: [
        SizedBox(width: 56, child: Text(label)),
        Expanded(
            child: Slider(
                value: v,
                min: 0,
                max: max,
                activeColor: hsv.toColor(),
                onChanged: cb)),
      ]);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 48,
              decoration: BoxDecoration(
                  color: hsv.toColor(),
                  borderRadius: BorderRadius.circular(12)),
            ),
            const SizedBox(height: 12),
            row('色相', hsv.hue, 360, (v) => update(hsv.withHue(v))),
            row('饱和度', hsv.saturation, 1,
                (v) => update(hsv.withSaturation(v))),
            row('明度', hsv.value, 1, (v) => update(hsv.withValue(v))),
          ],
        ),
      );
}
