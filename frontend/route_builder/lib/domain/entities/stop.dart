/// A stop in the dispatcher's address book (data-model.md › Stop).
final class Stop {
  const Stop({
    required this.id,
    required this.name,
    this.address,
    this.phone,
    this.zone,
    this.packagesMax,
  }) : assert(id != ''),
       assert(packagesMax == null || packagesMax > 0);

  /// Stable, non-empty identifier. List identity.
  final String id;

  /// Non-empty display name.
  final String name;

  /// `null` when missing or empty.
  final String? address;

  /// `null` when missing or empty. Shown exactly as received.
  final String? phone;

  /// Raw zone value. Not used on the Stops screen.
  final String? zone;

  /// Largest number of packages per drop. `null` = unknown (research R5).
  final int? packagesMax;

  @override
  bool operator ==(Object other) =>
      other is Stop &&
      other.id == id &&
      other.name == name &&
      other.address == address &&
      other.phone == phone &&
      other.zone == zone &&
      other.packagesMax == packagesMax;

  @override
  int get hashCode => Object.hash(id, name, address, phone, zone, packagesMax);

  @override
  String toString() => 'Stop($id)';
}
