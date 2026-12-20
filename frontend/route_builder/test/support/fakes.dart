import 'dart:async';

import 'package:route_builder/core/utils/clock.dart';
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
  @override
  void goToInstructions(InstructionsArgs args) => calls.add(args);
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
