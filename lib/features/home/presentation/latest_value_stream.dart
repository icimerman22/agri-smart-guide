import 'dart:async';

/// Dijeli jednu pretplatu na izvorni tok između više slušatelja.
///
/// Svaki novi slušatelj odmah dobije zadnju vrijednost (ili grešku), pa
/// kartica koja se izgradi kasnije, npr. pri pomicanju popisa, ne čeka
/// sljedeću promjenu. Početna ploča tako za zadatke otvara samo jedan
/// upit prema bazi, iako ih koriste dvije kartice (ASG-21).
class LatestValueStream<T> {
  LatestValueStream(this._source);

  final Stream<T> _source;
  final _listeners = <MultiStreamController<T>>{};
  StreamSubscription<T>? _subscription;
  bool _hasValue = false;
  T? _value;
  Object? _error;
  StackTrace? _stackTrace;

  late final Stream<T> stream = Stream.multi((controller) {
    if (_hasValue) {
      controller.add(_value as T);
    } else if (_error != null) {
      controller.addError(_error!, _stackTrace);
    }
    _listeners.add(controller);
    controller.onCancel = () => _listeners.remove(controller);
    _subscription ??= _source.listen(
      (value) {
        _hasValue = true;
        _value = value;
        _error = null;
        for (final listener in [..._listeners]) {
          listener.add(value);
        }
      },
      onError: (Object error, StackTrace stackTrace) {
        _hasValue = false;
        _error = error;
        _stackTrace = stackTrace;
        for (final listener in [..._listeners]) {
          listener.addError(error, stackTrace);
        }
      },
    );
  });

  void dispose() {
    _subscription?.cancel();
    _listeners.clear();
  }
}
