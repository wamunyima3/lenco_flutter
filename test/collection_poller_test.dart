import 'package:flutter_test/flutter_test.dart';
import 'package:lenco_flutter/lenco_flutter.dart';
import 'package:lenco_flutter/src/services/collection_poller.dart';

import 'support/recording_client.dart';

LencoCollection _status(String status) =>
    LencoCollection.fromJson(collectionJson(status: status));

Stream<LencoCollection> _poll(
  List<Object> script, {
  Duration timeout = const Duration(seconds: 1),
  void Function()? onFetch,
}) {
  var index = 0;
  return pollCollection(
    () async {
      onFetch?.call();
      final next = script[index < script.length - 1 ? index++ : index];
      if (next is LencoException) throw next;
      return next as LencoCollection;
    },
    interval: const Duration(milliseconds: 5),
    timeout: timeout,
  );
}

void main() {
  test('emits changes only and ends with the final status', () async {
    final stream = _poll([
      _status('pay-offline'),
      _status('pay-offline'),
      _status('successful'),
    ]);
    expect(await stream.map((c) => c.status).toList(), [
      LencoCollectionStatus.payOffline,
      LencoCollectionStatus.successful,
    ]);
  });

  test('survives lost connections and records that are not visible yet', () {
    expect(
      _poll([
        const LencoNotFoundException('not yet'),
        const LencoNetworkException('offline'),
        const LencoServerException('down'),
        _status('failed'),
      ]).map((c) => c.status),
      emitsInOrder([LencoCollectionStatus.failed, emitsDone]),
    );
  });

  test('stops on errors that waiting cannot fix', () {
    expect(
      _poll([const LencoAuthenticationException('bad key')]),
      emitsInOrder([
        emitsError(isA<LencoAuthenticationException>()),
        emitsDone,
      ]),
    );
  });

  test('gives up after the timeout', () async {
    final statuses = await _poll([
      _status('pending'),
    ], timeout: const Duration(milliseconds: 20)).toList();
    expect(statuses, hasLength(1));
  });

  test('cancelling stops the requests', () async {
    var fetches = 0;
    final subscription = _poll([
      _status('pending'),
    ], onFetch: () => fetches++).listen(null);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    await subscription.cancel();
    final before = fetches;
    await Future<void>.delayed(const Duration(milliseconds: 30));
    expect(fetches, before);
  });
}
