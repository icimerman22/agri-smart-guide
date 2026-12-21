import 'dart:async';

import 'package:agri_smart_guide/features/home/presentation/latest_value_stream.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('listens to the source once and replays the latest value', () async {
    var subscriptions = 0;
    final source = StreamController<int>(onListen: () => subscriptions++);
    final feed = LatestValueStream(source.stream);
    addTearDown(feed.dispose);

    final first = <int>[];
    feed.stream.listen(first.add);
    source.add(1);
    await pumpEventQueue();

    final late = <int>[];
    feed.stream.listen(late.add);
    await pumpEventQueue();
    source.add(2);
    await pumpEventQueue();

    expect(subscriptions, 1);
    expect(first, [1, 2]);
    expect(late, [1, 2]);
  });

  test('passes the latest error to new listeners', () async {
    final source = StreamController<int>();
    final feed = LatestValueStream(source.stream);
    addTearDown(feed.dispose);
    feed.stream.listen((_) {}, onError: (_) {});
    source.addError(StateError('offline'));
    await pumpEventQueue();

    final errors = <Object>[];
    feed.stream.listen((_) {}, onError: errors.add);
    await pumpEventQueue();
    expect(errors.single, isA<StateError>());
  });
}
