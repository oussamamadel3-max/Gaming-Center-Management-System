import 'dart:async';

import 'package:flutter/material.dart';

import '../../application/session_providers.dart';
import '../session_formatters.dart';

/// Live ascending timer from `StartTimeUtc` + `ServerUtcNow` (`NFR-007`).
class SessionElapsedTimer extends StatefulWidget {
  const SessionElapsedTimer({
    super.key,
    required this.session,
    this.style,
  });

  final ActiveSessionDto session;
  final TextStyle? style;

  @override
  State<SessionElapsedTimer> createState() => _SessionElapsedTimerState();
}

class _SessionElapsedTimerState extends State<SessionElapsedTimer> {
  Timer? _timer;
  late Duration _elapsed;

  @override
  void initState() {
    super.initState();
    _tick();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  @override
  void didUpdateWidget(covariant SessionElapsedTimer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.session.sessionId != widget.session.sessionId ||
        oldWidget.session.serverUtcNow != widget.session.serverUtcNow) {
      _tick();
    }
  }

  void _tick() {
    setState(() {
      _elapsed = widget.session.elapsedAt(DateTime.now().toUtc());
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Text(
      SessionFormatters.elapsed(_elapsed),
      style:
          widget.style ??
          Theme.of(context).textTheme.headlineMedium?.copyWith(
            fontFeatures: const [FontFeature.tabularFigures()],
            fontWeight: FontWeight.w700,
            color: Colors.orange.shade800,
          ),
    );
  }
}