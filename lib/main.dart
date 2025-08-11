import 'dart:async';
import 'dart:collection';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

void main() {
  runApp(const ReactionsApp());
}

class ReactionsApp extends StatelessWidget {
  const ReactionsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'FB Live Reactions (Flutter)',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
      ),
      home: const LiveReactionsPage(),
    );
  }
}

enum Emoticon { like, love, haha, wow, sad, angry }

class LiveEmoticon {
  LiveEmoticon({
    required this.type,
    required this.x,
    required this.y,
  });
  final Emoticon type;
  double x;
  double y;
}

class LiveReactionsPage extends StatefulWidget {
  const LiveReactionsPage({super.key});

  @override
  State<LiveReactionsPage> createState() => _LiveReactionsPageState();
}

class _LiveReactionsPageState extends State<LiveReactionsPage>
    with SingleTickerProviderStateMixin {
  static const double xStepPerTick = 8; // pixels per tick, matches original
  static const double yOffset = 100; // start y offset
  static const double yRange = 200; // random range
  static const Duration minDurationBetweenEmoticons = Duration(milliseconds: 300);

  late final Ticker _ticker;
  final List<LiveEmoticon> _active = <LiveEmoticon>[];
  final Queue<Emoticon> _pending = Queue<Emoticon>();
  DateTime _lastEmit = DateTime.fromMillisecondsSinceEpoch(0);
  Timer? _pendingTimer;

  final Random _random = Random();

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick)..start();
  }

  @override
  void dispose() {
    _pendingTimer?.cancel();
    _ticker.dispose();
    super.dispose();
  }

  void _onTick(Duration _) {
    if (!mounted) return;
    if (_active.isEmpty) return;
    // Move and prune
    for (int i = _active.length - 1; i >= 0; i--) {
      final LiveEmoticon e = _active[i];
      e.x -= xStepPerTick;
      if (e.x <= 0) {
        _active.removeAt(i);
      }
    }
    setState(() {});
  }

  double get _screenWidth => MediaQuery.of(context).size.width;

  void _enqueue(Emoticon type) {
    // Button click bounce will already play in button widget; here we schedule emission
    _pending.add(type);
    _drainPending();
  }

  void _drainPending() {
    final DateTime now = DateTime.now();
    final Duration sinceLast = now.difference(_lastEmit);

    if (sinceLast >= minDurationBetweenEmoticons) {
      if (_pending.isNotEmpty) {
        final Emoticon type = _pending.removeFirst();
        _emit(type);
        _lastEmit = DateTime.now();
      }
    }

    // If still items pending, schedule next attempt exactly when allowed
    _pendingTimer?.cancel();
    if (_pending.isNotEmpty) {
      final Duration wait = minDurationBetweenEmoticons - sinceLast;
      final Duration clamped = wait.isNegative ? Duration.zero : wait;
      _pendingTimer = Timer(clamped, _drainPending);
    }
  }

  void _emit(Emoticon type) {
    final double startX = _screenWidth;
    final double startY = yOffset + _random.nextDouble() * yRange;
    _active.add(LiveEmoticon(type: type, x: startX, y: startY));
    setState(() {});
  }

  String _assetFor(Emoticon type) {
    switch (type) {
      case Emoticon.like:
        return 'assets/like_48.png';
      case Emoticon.love:
        return 'assets/love_48.png';
      case Emoticon.haha:
        return 'assets/haha_48.png';
      case Emoticon.wow:
        return 'assets/wow_48.png';
      case Emoticon.sad:
        return 'assets/sad_48.png';
      case Emoticon.angry:
        return 'assets/angry_48.png';
    }
  }

  double _scaleFor(double x) {
    final double w = _screenWidth;
    if (x > w / 2) return 1.0;
    if (x > w / 4) return 0.75;
    return 0.5;
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> layers = <Widget>[
      Positioned.fill(
        child: Image.asset(
          'assets/emoticon_background.jpeg',
          fit: BoxFit.cover,
        ),
      ),
      // Floating emoticons layer
      Positioned.fill(
        child: Stack(
          children: _active
              .map((LiveEmoticon e) => Positioned(
                    left: e.x,
                    top: e.y,
                    child: Transform.scale(
                      scale: _scaleFor(e.x),
                      alignment: Alignment.center,
                      child: Image.asset(
                        _assetFor(e.type),
                      ),
                    ),
                  ))
              .toList(),
        ),
      ),
      // Bottom bar with buttons
      Positioned(
        left: 0,
        right: 0,
        bottom: 0,
        child: SafeArea(
          top: false,
          child: Container(
            height: 72,
            color: Colors.black.withValues(alpha: 0.2),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: <Widget>[
                EmoticonButton(asset: 'assets/like_48.png', onTap: () => _enqueue(Emoticon.like)),
                EmoticonButton(asset: 'assets/love_48.png', onTap: () => _enqueue(Emoticon.love)),
                EmoticonButton(asset: 'assets/haha_48.png', onTap: () => _enqueue(Emoticon.haha)),
                EmoticonButton(asset: 'assets/wow_48.png', onTap: () => _enqueue(Emoticon.wow)),
                EmoticonButton(asset: 'assets/sad_48.png', onTap: () => _enqueue(Emoticon.sad)),
                EmoticonButton(asset: 'assets/angry_48.png', onTap: () => _enqueue(Emoticon.angry)),
              ],
            ),
          ),
        ),
      ),
    ];

    return Scaffold(
      body: LayoutBuilder(
        builder: (_, __) => Stack(children: layers),
      ),
    );
  }
}

class EmoticonButton extends StatefulWidget {
  const EmoticonButton({
    super.key,
    required this.asset,
    required this.onTap,
  });

  final String asset;
  final VoidCallback onTap;

  @override
  State<EmoticonButton> createState() => _EmoticonButtonState();
}

class _EmoticonButtonState extends State<EmoticonButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _scale = TweenSequence<double>(<TweenSequenceItem<double>>[
      TweenSequenceItem<double>(
        tween: Tween<double>(begin: 1.0, end: 0.9)
            .chain(CurveTween(curve: Curves.easeInOut)),
        weight: 1,
      ),
      TweenSequenceItem<double>(
        tween: Tween<double>(begin: 0.9, end: 1.1)
            .chain(CurveTween(curve: Curves.easeInOut)),
        weight: 2,
      ),
      TweenSequenceItem<double>(
        tween: Tween<double>(begin: 1.1, end: 1.0)
            .chain(CurveTween(curve: Curves.easeInOut)),
        weight: 1,
      ),
    ]).animate(_controller);
    _controller.addStatusListener((AnimationStatus status) {
      if (status == AnimationStatus.completed) {
        _controller.reset();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleTap() {
    if (!_controller.isAnimating) {
      _controller.forward();
    }
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _handleTap,
      child: ScaleTransition(
        scale: _scale,
        child: Image.asset(widget.asset),
      ),
    );
  }
}
