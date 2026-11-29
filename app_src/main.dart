import 'dart:math';
import 'package:flutter/material.dart';

// ★ 圆形直径 = 屏幕宽度 × 这个比例（0.2 就是五分之一）
// → 想让圆变大变小，只改这个数字
const double circleRatio = 0.2;

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) => const MaterialApp(
        debugShowCheckedModeBanner: false, // 去掉右上角 DEBUG 标签
        title: 'H2',
        home: SplashPage(), // ★ 打开 app 先显示启动图
      );
}

// ★ 启动图页面
class SplashPage extends StatefulWidget {
  const SplashPage({super.key});
  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage>
    with SingleTickerProviderStateMixin {
  late final Color bg; // 背景色
  late final AnimationController ctrl; // 动画控制器
  late final Animation<double> scale; // 缩放值：从 0 变到 1

  @override
  void initState() {
    super.initState();

    // ★ 随机背景色：色相随机，饱和度和亮度固定
    // → 这样颜色每次不同，但不会太暗或太灰
    bg = HSVColor.fromAHSV(1, Random().nextDouble() * 360, 0.55, 0.9)
        .toColor();

    // ★ 弹出动画：时长 0.8 秒
    ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 800));
    // elasticOut = 弹簧效果：先冲过头再回弹，就是 Q 弹的来源
    scale = CurvedAnimation(parent: ctrl, curve: Curves.elasticOut);

    // 先让背景单独显示 0.1 秒，再开始弹出圆形
    Future.delayed(const Duration(milliseconds: 100), () {
      if (mounted) ctrl.forward();
    });

    // ★ 1 秒后进入主页
    Future.delayed(const Duration(seconds: 1), () {
      if (mounted) {
        Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (_) => const HomePage()));
      }
    });
  }

  @override
  void dispose() {
    ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    final d = w * circleRatio; // 圆的直径

    return Scaffold(
      backgroundColor: bg,
      body: Center(
        // ★ ScaleTransition：让里面的内容按 scale 值放大
        child: ScaleTransition(
          scale: scale,
          child: Container(
            width: d,
            height: d,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
                color: Colors.cyan, shape: BoxShape.circle),
            // ★ 文字区域：宽高都是圆的 2/3
            // → FittedBox 会自动把 H2 缩放到刚好填满这个区域
            child: SizedBox(
              width: d * 2 / 3,
              height: d * 2 / 3,
              child: const FittedBox(child: LogoText()),
            ),
          ),
        ),
      ),
    );
  }
}

// ★ H2 文字：H 大，2 小，且 2 在 H 的右下角
class LogoText extends StatelessWidget {
  const LogoText({super.key});

  static const _font = TextStyle(
    color: Colors.white,
    fontFamily: 'FangSong', // 仿宋
    fontFamilyFallback: ['STFangsong', 'FangSong_GB2312', 'serif'],
  );

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end, // 底部对齐
        children: [
          Text('H', style: _font.copyWith(fontSize: 100)),
          // 2 字号更小，并向下偏移一点，形成右下角效果
          Transform.translate(
            offset: const Offset(0, 8),
            child: Text('2', style: _font.copyWith(fontSize: 55)),
          ),
        ],
      );
}

// ★ 主页：先放个占位，之后再做真正的功能
class HomePage extends StatelessWidget {
  const HomePage({super.key});
  @override
  Widget build(BuildContext context) => const Scaffold(
        body: Center(child: Text('H2 主页（待开发）')),
      );
}
