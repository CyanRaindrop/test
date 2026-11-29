import 'dart:math';
import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter/material.dart';

// ★ 启动弹跳页的圆形大小：屏幕宽度 × 这个比例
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

// ───────────── 启动弹跳页（和之前一样） ─────────────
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

// ★ 渐变类型：线性 / 径向 / 扫描
enum GType { linear, radial, sweep }

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  bool landscape = false; // false = 竖屏壁纸，true = 横屏壁纸
  GType type = GType.linear;
  List<Color> colors = [const Color(0xFF54A0FF), const Color(0xFFFF9FF3)];
  int sel = 0; // 当前选中的颜色点
  double angle = 45; // 角度

  // ★ 预设颜色，想换可以直接改这里的色值
  static const presets = [
    Color(0xFFFF6B6B), Color(0xFFFF9F43), Color(0xFFFECA57),
    Color(0xFF1DD1A1), Color(0xFF00D2D3), Color(0xFF54A0FF),
    Color(0xFF5F27CD), Color(0xFFFF9FF3), Color(0xFF2E86DE),
    Color(0xFF222F3E), Color(0xFFFFFFFF), Color(0xFF8395A7),
  ];

  // ★ 根据当前设置生成渐变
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
        // 末尾补上第一个颜色，让一圈首尾衔接，没有生硬的接缝
        return SweepGradient(
            transform: GradientRotation(rad),
            colors: [...colors, colors.first]);
    }
  }

  // ★ 随机：颜色数量不变，换一组和谐的随机色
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

  // 小圆点：用来显示颜色点和预设色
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
    final screen = MediaQuery.of(context).size;
    // ★ 竖屏用你手机的屏幕比例，横屏用 16:9
    final ratio = landscape ? 16 / 9 : screen.width / screen.height;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // ① 预览区：点一下也会随机换色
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

            // ② 控制区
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
                        onSelectionChanged: (s) =>
                            setState(() => landscape = s.first),
                      ),
                    ),
                  ]),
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

                  // 当前的颜色点：点击选中，长按删除，+ 号增加（最多 3 个）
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
                    // ★ 调色按钮：打开调色面板
                    IconButton.filledTonal(
                        onPressed: openPicker,
                        icon: const Icon(Icons.palette)),
                  ]),
                  const SizedBox(height: 8),

                  // 预设色：点一下，改当前选中的颜色点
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

                  // 角度（径向渐变没有角度，隐藏）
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
                      SizedBox(
                          width: 40, child: Text('${angle.round()}°')),
                    ]),

                  // 随机按钮
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                        onPressed: randomize,
                        icon: const Icon(Icons.shuffle),
                        label: const Text('随机')),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ───────────── 调色面板：色相 / 饱和度 / 明度 ─────────────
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
