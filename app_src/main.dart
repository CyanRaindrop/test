import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter/material.dart';

// ★ 圆形直径 = 屏幕宽度 × 这个比例（0.2 = 五分之一）
const double circleRatio = 0.2;

// ★ 取不到系统主题色时的备用色（安卓 11 及以下）
const Color fallbackLight = Color(0xFFFFFFFF);
const Color fallbackDark = Color(0xFF000000);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // ★ 读取系统主题色：色阶 99 是接近白的浅色，色阶 10 是接近黑的深色
  // → 和 build.yml 里启动窗口用的 neutral1_10 / neutral1_900 是同一组颜色，
  //   这样系统启动窗口切换到 app 页面时，背景色不会跳变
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
        themeMode: ThemeMode.system, // 跟随系统日夜模式
        theme: ThemeData(
            brightness: Brightness.light, scaffoldBackgroundColor: light),
        darkTheme: ThemeData(
            brightness: Brightness.dark, scaffoldBackgroundColor: dark),
        home: const SplashPage(),
      );
}

// ★ 弹出动画页面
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

    // 弹出动画 0.9 秒
    ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 900));
    // ★ elasticOut：先冲过头再回弹，Q 弹效果的来源
    scale = CurvedAnimation(parent: ctrl, curve: Curves.elasticOut);

    // 背景先显示 0.1 秒，再开始弹出
    Future.delayed(const Duration(milliseconds: 100), () {
      if (mounted) ctrl.forward();
    });

    // ★ 1.2 秒后淡入主页（想停留更久，改这个数字）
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
          // ★ logo 图片由 build.yml 在云端画好（青色圆 + 白色仿宋 H2）
          child: Image.asset('assets/logo.png', width: d, height: d),
        ),
      ),
    );
  }
}

// ★ 主页：占位
class HomePage extends StatelessWidget {
  const HomePage({super.key});
  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: Text('H2 主页（待开发）')));
}
