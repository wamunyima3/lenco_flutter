import 'dart:async';

import 'package:lenco_flutter/src/exceptions/lenco_exception.dart';
import 'package:lenco_flutter/src/models/lenco_collection.dart';

/// Calls [fetch] every [interval] until the collection is final.
///
/// Emits each change and closes after the final status or [timeout]. Dropped
/// connections, server errors and "not found yet" are retried; any other
/// error ends the stream.
Stream<LencoCollection> pollCollection(
  Future<LencoCollection> Function() fetch, {
  Duration interval = const Duration(seconds: 5),
  Duration timeout = const Duration(minutes: 10),
}) {
  final controller = StreamController<LencoCollection>();
  Timer? timer;
  var isCancelled = false;
  var waited = Duration.zero;

  Future<void> poll() async {
    try {
      final collection = await fetch();
      if (isCancelled) return;
      controller.add(collection);
      if (collection.status.isFinal) {
        await controller.close();
        return;
      }
    } on LencoException catch (error, stackTrace) {
      if (isCancelled) return;
      final isTemporary = switch (error) {
        LencoNetworkException() ||
        LencoServerException() ||
        LencoRateLimitException() ||
        LencoNotFoundException() => true,
        _ => false,
      };
      if (!isTemporary) {
        controller.addError(error, stackTrace);
        await controller.close();
        return;
      }
    } on Exception catch (error, stackTrace) {
      // Only a custom checkout gateway can get here.
      if (isCancelled) return;
      controller.addError(error, stackTrace);
      await controller.close();
      return;
    }
    waited += interval;
    if (waited > timeout) {
      await controller.close();
    } else {
      timer = Timer(interval, () => unawaited(poll()));
    }
  }

  controller
    ..onListen = () {
      unawaited(poll());
    }
    ..onCancel = () {
      isCancelled = true;
      timer?.cancel();
    };
  return controller.stream.distinct();
}
