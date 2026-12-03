import '../../../shared/gaming_formatters.dart';

/// Thin alias used by session screens.
abstract final class SessionFormatters {
  SessionFormatters._();

  static String money(double amount) => GamingFormatters.money(amount);

  static String elapsed(Duration d) => GamingFormatters.elapsed(d);
}
