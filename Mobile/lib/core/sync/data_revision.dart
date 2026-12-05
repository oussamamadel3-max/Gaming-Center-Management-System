import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Monotonic counter. Screens reload when it increases after a successful
/// mutation or a live event. The expired-subscription page does not watch it.
class DataRevision extends Notifier<int> {
  @override
  int build() => 0;

  /// Records that center data changed and open screens should reload.
  void bump() => state = state + 1;
}

final dataRevisionProvider = NotifierProvider<DataRevision, int>(
  DataRevision.new,
);

/// Reloads [reload] when another part of the app bumps [dataRevisionProvider].
void listenForDataRevision(WidgetRef ref, void Function() reload) {
  ref.listen<int>(dataRevisionProvider, (previous, next) {
    if (previous != next) reload();
  });
}
