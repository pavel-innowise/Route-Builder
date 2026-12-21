import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/painting.dart';
import 'package:route_builder/domain/entities/delivery_photo.dart';
import 'package:route_builder/domain/repositories/photos_repository.dart';
import 'package:route_builder/presentation/widgets/photo_tile.dart';

import 'package:route_builder/core/utils/clock.dart';
import 'package:route_builder/core/utils/idempotency_keys.dart';
import 'package:route_builder/domain/entities/created_route.dart';
import 'package:route_builder/domain/entities/notify_outcome.dart';
import 'package:route_builder/domain/entities/route_submission.dart';
import 'package:route_builder/domain/repositories/routes_repository.dart';
import 'package:route_builder/core/utils/result.dart';
import 'package:route_builder/domain/entities/instructions_args.dart';
import 'package:route_builder/domain/entities/stop.dart';
import 'package:route_builder/domain/entities/stops_failure.dart';
import 'package:route_builder/domain/entities/stops_page.dart';
import 'package:route_builder/domain/repositories/stops_repository.dart';
import 'package:route_builder/presentation/navigation/app_navigator.dart';

/// One recorded repository call; complete it to deliver the result.
class PendingCall {
  PendingCall(this.page, this.query, this.cancel);
  final int page;
  final String? query;
  final CancelSignal? cancel;
  final Completer<Result<StopsPage, StopsFailure>> completer =
      Completer<Result<StopsPage, StopsFailure>>();

  void succeed(
    List<Stop> items, {
    int pageSize = 50,
    int? total,
    bool? isLast,
    int dropped = 0,
  }) {
    completer.complete(
      Ok(
        StopsPage(
          items: items,
          page: page,
          pageSize: pageSize,
          reportedTotal: total ?? items.length + 1,
          isLastPage: isLast ?? items.length < pageSize,
          droppedInvalid: dropped,
        ),
      ),
    );
  }

  void fail(StopsFailure failure) => completer.complete(Err(failure));
}

/// Repository whose calls are completed manually by the test.
class ManualStopsRepository implements StopsRepository {
  final List<PendingCall> calls = <PendingCall>[];

  PendingCall get last => calls.last;

  @override
  Future<Result<StopsPage, StopsFailure>> fetchStops({
    required int page,
    required int pageSize,
    String? query,
    CancelSignal? cancel,
  }) {
    final call = PendingCall(page, query, cancel);
    calls.add(call);
    return call.completer.future;
  }
}

/// Repository that answers immediately from a fixed address book, applying
/// the backend's search (case-sensitive name/address, digits for phone).
class InMemoryStopsRepository implements StopsRepository {
  InMemoryStopsRepository(this.stops, {this.pageSize});
  final List<Stop> stops;
  final int? pageSize;
  final List<String?> queries = <String?>[];
  StopsFailure? nextFailure;

  @override
  Future<Result<StopsPage, StopsFailure>> fetchStops({
    required int page,
    required int pageSize,
    String? query,
    CancelSignal? cancel,
  }) async {
    queries.add(query);
    final failure = nextFailure;
    if (failure != null) {
      nextFailure = null;
      return Err(failure);
    }
    final size = this.pageSize ?? pageSize;
    var rows = stops;
    if (query != null && query.isNotEmpty) {
      final digits = query.replaceAll(RegExp(r'\D'), '');
      rows = rows
          .where(
            (s) =>
                s.name.contains(query) ||
                (s.address ?? '').contains(query) ||
                (digits.length >= 3 &&
                    (s.phone ?? '')
                        .replaceAll(RegExp(r'\D'), '')
                        .contains(digits)),
          )
          .toList();
    }
    final start = (page - 1) * size;
    final items = start >= rows.length
        ? <Stop>[]
        : rows.sublist(start, (start + size).clamp(0, rows.length));
    return Ok(
      StopsPage(
        items: items,
        page: page,
        pageSize: size,
        reportedTotal: rows.length + 1,
        isLastPage: items.length < size,
      ),
    );
  }
}

class RecordingNavigator implements AppNavigator {
  final List<InstructionsArgs> calls = <InstructionsArgs>[];
  int backToStopsCalls = 0;
  final List<String> messages = <String>[];

  @override
  void goToInstructions(InstructionsArgs args) => calls.add(args);

  @override
  void backToStops() => backToStopsCalls++;

  @override
  void showMessage(String message) => messages.add(message);
}

class FakeClock implements Clock {
  FakeClock(this.current);
  DateTime current;
  @override
  DateTime now() => current;
}

Stop stop(
  String id,
  String name, {
  int? max = 5,
  String? phone = '020 7946 0000',
  String? address = '1 Test St',
}) =>
    Stop(id: id, name: name, packagesMax: max, phone: phone, address: address);

/// The staging address book (backend/server.js), as domain stops.
final List<Stop> stagingStops = <Stop>[
  stop(
    'stp_1000',
    'Bluebell Event Hall',
    max: null,
    phone: '020 7946 0220',
    address: '42 Harbor St, Westfield',
  ),
  stop(
    'stp_1001',
    'North Cafe',
    max: 5,
    phone: '+44-20-7946-0188',
    address: '12 North Rd, Northbridge',
  ),
  stop(
    'stp_1002',
    'Sova Studio Gallery',
    max: 6,
    phone: '02079460477',
    address: '42 King St, Northbridge',
  ),
  stop(
    'stp_1003',
    'Daily Farm Deli',
    max: 7,
    phone: '020-7946-0909',
    address: '71 Queen St, Northbridge',
  ),
  stop(
    'stp_1004',
    'Green Bay Hostel',
    max: 8,
    phone: '+44 20 7946 0633',
    address: '120 Bay St, Northbridge',
  ),
  stop(
    'stp_1005',
    'Rosewood Interiors',
    max: null,
    phone: '020-7946-0101',
    address: '94 Mill Lane, Northbridge',
  ),
  stop(
    'stp_1006',
    'Zita Deli',
    max: 10,
    phone: '020-7946-0778',
    address: '190 High St, Northbridge',
  ),
  stop(
    'stp_1007',
    "Isaac's Hardware",
    max: 4,
    phone: '07700900123',
    address: '3 Market St, Northbridge',
  ),
  stop(
    'stp_1008',
    'Tal Optic',
    max: 5,
    phone: '020-7946-0202',
    address: '189 High St, Northbridge',
  ),
  stop(
    'stp_1009',
    'Eurocar Garage',
    max: 6,
    phone: '020-7946-0556',
    address: '22 Forge Rd, Northbridge',
  ),
  stop(
    'stp_1010',
    'Quicksilver Couriers',
    max: null,
    phone: '020-7946-0414',
    address: '28 Station Rd, Northbridge',
  ),
  stop(
    'stp_1011',
    'Fleur Boutique',
    max: 8,
    phone: '020-7946-0899',
    address: '60 Park Ave, Northbridge',
  ),
  stop(
    'stp_1012',
    'Oren Dental Clinic',
    max: 9,
    phone: '020-7946-0303',
    address: '14 Church St, Northbridge',
  ),
  stop(
    'stp_1013',
    'Net Sport',
    max: 10,
    phone: '020-7946-0141',
    address: '33 George St, Northbridge',
  ),
  stop(
    'stp_1014',
    'Pilates 9 Studio',
    max: 4,
    phone: '020-7946-0232',
    address: '31 Shore Rd, Northbridge',
  ),
  stop(
    'stp_1015',
    'Roma Pizza — Central Bus Station branch, 6th floor, next to the north elevator',
    max: null,
    phone: '020-7946-0100',
    address: '108 Market St, Northbridge',
  ),
  stop(
    'stp_1016',
    'Eden Organic Market',
    max: 6,
    phone: '020-7946-0999',
    address: '44 Garden Rd, Northbridge',
  ),
  stop(
    'stp_1017',
    'Checkpoint Logistics',
    max: 7,
    phone: '020-7946-0444',
    address: '5 Dock Rd, Northbridge',
  ),
  stop(
    'stp_1018',
    'Almond Patisserie',
    max: 8,
    phone: '020-7946-0171',
    address: '77 Bridge St, Northbridge',
  ),
  stop(
    'stp_1019',
    '24/7 Pharmacy',
    max: 9,
    phone: '020-7946-0808',
    address: '12 Trade St, Eastvale',
  ),
  stop(
    'stp_1020',
    'Ambassador Cars',
    max: null,
    phone: '020-7946-0737',
    address: '34 Ring Rd, Northbridge',
  ),
  stop(
    'stp_1021',
    'Taylor & Sons Distribution',
    max: 4,
    phone: '020-7946-0606',
    address: '18 Fiber Rd, Southgate',
  ),
  stop(
    'stp_1022',
    'Amber Wine Bar',
    max: 5,
    phone: '020-7946-0282',
    address: '24 Canal St, Northbridge',
  ),
  stop(
    'stp_1023',
    'Zen Nails ✨',
    max: 6,
    phone: '020-7946-0515',
    address: '30 Queen St, Northbridge',
  ),
];

/// Keys "k1", "k2", … in order.
class SequentialKeys implements IdempotencyKeys {
  int _n = 0;
  @override
  String next() => 'k${++_n}';
}

/// One recorded notify call.
typedef NotifyCall = ({String routeId, String stopId, String key});

/// Routes repository driven by scripts: create returns [createResults] in
/// order (default: a new route each time), notify answers with [notifyScript]
/// for the stop (default: sent). Calls can also be held with [holdCreate].
class ScriptedRoutesRepository implements RoutesRepository {
  final List<List<RouteSubmissionStop>> creates = <List<RouteSubmissionStop>>[];
  final List<NotifyCall> notifies = <NotifyCall>[];
  final List<Result<CreatedRoute, StopsFailure>> createResults =
      <Result<CreatedRoute, StopsFailure>>[];
  final Map<String, List<Result<NotifyOutcome, StopsFailure>>> notifyScript =
      <String, List<Result<NotifyOutcome, StopsFailure>>>{};
  Completer<void>? holdCreate;
  int _routes = 0;

  @override
  Future<Result<CreatedRoute, StopsFailure>> createRoute(
    List<RouteSubmissionStop> stops,
  ) async {
    creates.add(stops);
    final hold = holdCreate;
    if (hold != null) await hold.future;
    if (createResults.isNotEmpty) return createResults.removeAt(0);
    return Ok(CreatedRoute(id: 'rt_${2000 + _routes++}', status: 'draft'));
  }

  @override
  Future<Result<NotifyOutcome, StopsFailure>> notifyDriver({
    required String routeId,
    required String stopId,
    required String idempotencyKey,
  }) async {
    notifies.add((routeId: routeId, stopId: stopId, key: idempotencyKey));
    final script = notifyScript[stopId];
    if (script != null && script.isNotEmpty) return script.removeAt(0);
    return const Ok(NotifySent());
  }
}

/// Photos by stop id; unknown stops get `Ok([])`. [hold] keeps requests
/// pending until completed. Records every request.
class FakePhotosRepository implements PhotosRepository {
  FakePhotosRepository([
    Map<String, List<Result<List<DeliveryPhoto>, StopsFailure>>>? script,
  ]) : script =
           script ??
           <String, List<Result<List<DeliveryPhoto>, StopsFailure>>>{};

  final Map<String, List<Result<List<DeliveryPhoto>, StopsFailure>>> script;
  final List<String> requests = <String>[];
  final List<CancelSignal?> signals = <CancelSignal?>[];
  Completer<void>? hold;

  @override
  Future<Result<List<DeliveryPhoto>, StopsFailure>> lastDeliveryPhotos(
    String stopId, {
    CancelSignal? cancel,
  }) async {
    requests.add(stopId);
    signals.add(cancel);
    final h = hold;
    if (h != null) await h.future;
    final queue = script[stopId];
    if (queue != null && queue.isNotEmpty) return queue.removeAt(0);
    return const Ok(<DeliveryPhoto>[]);
  }
}

/// A 1×1 transparent PNG.
final Uint8List onePixelPng = Uint8List.fromList(const <int>[
  0x89,
  0x50,
  0x4E,
  0x47,
  0x0D,
  0x0A,
  0x1A,
  0x0A,
  0x00,
  0x00,
  0x00,
  0x0D,
  0x49,
  0x48,
  0x44,
  0x52,
  0x00,
  0x00,
  0x00,
  0x01,
  0x00,
  0x00,
  0x00,
  0x01,
  0x08,
  0x06,
  0x00,
  0x00,
  0x00,
  0x1F,
  0x15,
  0xC4,
  0x89,
  0x00,
  0x00,
  0x00,
  0x0D,
  0x49,
  0x44,
  0x41,
  0x54,
  0x78,
  0x9C,
  0x63,
  0x00,
  0x01,
  0x00,
  0x00,
  0x05,
  0x00,
  0x01,
  0x0D,
  0x0A,
  0x2D,
  0xB4,
  0x00,
  0x00,
  0x00,
  0x00,
  0x49,
  0x45,
  0x4E,
  0x44,
  0xAE,
  0x42,
  0x60,
  0x82,
]);

/// In-memory images: every URL decodes [onePixelPng], except URLs whose path
/// contains "broken", which fail to decode.
PhotoImageFactory memoryPhotoImages() => PhotoImageFactory(
  (url) => MemoryImage(
    url.path.contains('broken') ? Uint8List.fromList([1, 2, 3]) : onePixelPng,
  ),
);
