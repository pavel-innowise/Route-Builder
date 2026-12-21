import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:route_builder/core/utils/result.dart';
import 'package:route_builder/domain/entities/delivery_photo.dart';
import 'package:route_builder/domain/entities/stops_failure.dart';
import 'package:route_builder/domain/usecases/get_last_delivery_photos.dart';
import 'package:route_builder/presentation/providers/last_delivery_photos_provider.dart';

import '../../support/fakes.dart';

void main() {
  late FakePhotosRepository repo;
  late FakeClock clock;
  late LastDeliveryPhotosProvider provider;

  const photo = DeliveryPhoto(id: 'p1');

  setUp(() {
    repo = FakePhotosRepository();
    clock = FakeClock(DateTime(2026, 12, 21, 12));
    provider = LastDeliveryPhotosProvider(
      GetLastDeliveryPhotos(repo),
      clock: clock,
    );
  });

  var disposed = false;
  tearDown(() {
    if (!disposed) provider.dispose();
    disposed = false;
  });

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  test('nothing is requested until ensureLoaded', () {
    expect(provider.stateOf('a'), isNull);
    expect(repo.requests, isEmpty);
  });

  test('loading, then loaded; one request per stop, cached', () async {
    repo.script['a'] = [
      const Ok([photo]),
    ];
    provider.ensureLoaded('a');
    expect(provider.stateOf('a'), isA<PhotosLoading>());
    provider.ensureLoaded('a');
    await settle();
    expect((provider.stateOf('a')! as PhotosLoaded).photos, [photo]);
    provider.ensureLoaded('a');
    expect(repo.requests, ['a']);
  });

  test('an empty list → PhotosEmpty', () async {
    provider.ensureLoaded('b');
    await settle();
    expect(provider.stateOf('b'), isA<PhotosEmpty>());
  });

  test('failure → failed; ensureLoaded does not reload; retry does', () async {
    repo.script['a'] = [
      const Err(NotFoundFailure()),
      const Ok([photo]),
    ];
    provider.ensureLoaded('a');
    await settle();
    expect(provider.stateOf('a'), isA<PhotosFailed>());
    provider.ensureLoaded('a');
    expect(repo.requests, ['a']);
    provider.retry('a');
    await settle();
    expect(provider.stateOf('a'), isA<PhotosLoaded>());
    expect(repo.requests, ['a', 'a']);
  });

  test('after 429, retry waits for Retry-After', () async {
    repo.script['a'] = [
      const Err(RateLimitedFailure(Duration(seconds: 20))),
      const Ok([photo]),
    ];
    provider.ensureLoaded('a');
    await settle();
    final failed = provider.stateOf('a')! as PhotosFailed;
    expect(failed.retryAt, clock.now().add(const Duration(seconds: 20)));
    provider.retry('a');
    expect(repo.requests, hasLength(1));
    clock.current = clock.current.add(const Duration(seconds: 20));
    provider.retry('a');
    await settle();
    expect(provider.stateOf('a'), isA<PhotosLoaded>());
  });

  test('retry is ignored unless failed', () async {
    provider.ensureLoaded('a');
    await settle();
    provider.retry('a');
    provider.retry('zzz');
    expect(repo.requests, ['a']);
  });

  test(
    'dispose cancels requests in flight and ignores their results',
    () async {
      repo.hold = Completer<void>();
      provider.ensureLoaded('a');
      final signal = repo.signals.single!;
      expect(signal.isCancelled, isFalse);
      provider.dispose();
      disposed = true;
      expect(signal.isCancelled, isTrue);
      repo.hold!.complete();
      await settle(); // no notifyListeners after dispose → no error
    },
  );
}
