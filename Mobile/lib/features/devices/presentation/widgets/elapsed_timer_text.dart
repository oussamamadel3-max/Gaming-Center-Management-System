import 'dart:async';

import 'package:flutter/material.dart';

import '../../application/device_providers.dart';
import '../device_formatters.dart';

/// Live ascending timer from `StartTimeUtc` + `ServerUtcNow` (`NFR-007`).
class ElapsedTimerText extends StatefulWidget {
  const ElapsedTimerText({
    super.key,
    required this.session,
    this.style,
  });

  final ActiveSessionDto session;
  final TextStyle? style;

  @override
  State<ElapsedTimerText> createState() => _ElapsedTimerTextState();
}

class _ElapsedTimerTextState extends State<ElapsedTimerText> {
  Timer? _timer;
  late Duration _elapsed;

  @override
  void initState() {
    super.initState();
    _tick();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  @override
  void didUpdateWidget(covariant ElapsedTimerText oldWidget) {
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
      DeviceFormatters.elapsed(_elapsed),
      style:
          widget.style ??
          Theme.of(context).textTheme.titleMedium?.copyWith(
            fontFeatures: const [FontFeature.tabularFigures()],
            fontWeight: FontWeight.w700,
            color: Colors.orange.shade800,
          ),
    );
  }
}
