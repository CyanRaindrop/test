import 'package:flutter/material.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) =>
      const MaterialApp(home: Counter());
}

class Counter extends StatefulWidget {
  const Counter({super.key});
  @override
  State<Counter> createState() => _CounterState();
}

class _CounterState extends State<Counter> {
  int n = 0;
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('计数器')),
        body: Center(
            child: Text('$n', style: const TextStyle(fontSize: 72))),
        floatingActionButton: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            FloatingActionButton(
                heroTag: 'm',
                onPressed: () => setState(() => n--),
                child: const Icon(Icons.remove)),
            const SizedBox(width: 16),
            FloatingActionButton(
                heroTag: 'p',
                onPressed: () => setState(() => n++),
                child: const Icon(Icons.add)),
          ],
        ),
      );
}
