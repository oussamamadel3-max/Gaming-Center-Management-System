import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../shared/gaming_formatters.dart';
import '../../application/session_providers.dart';

class SessionTimerText extends StatefulWidget {
  const SessionTimerText({super.key, required this.session, this.style});

  final ActiveSessionDto session;
  final TextStyle? style;

  @override
  State<SessionTimerText> createState() => _SessionTimerTextState();
}

class _SessionTimerTextState extends State<SessionTimerText> {
  Timer? _timer;
  late Duration _elapsed;

  @override
  void initState() {
    super.initState();
    _tick();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  @override
  void didUpdateWidget(covariant SessionTimerText oldWidget) {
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
      GamingFormatters.elapsed(_elapsed),
      style:
          widget.style ??
          Theme.of(context).textTheme.displaySmall?.copyWith(
            fontFeatures: const [FontFeature.tabularFigures()],
            fontWeight: FontWeight.w800,
            color: Colors.orange.shade800,
          ),
    );
  }
}
