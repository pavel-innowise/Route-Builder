/// What a last-delivery photo shows (data-model.md › PhotoTag).
enum PhotoTag {
  entrance,
  parking,
  backDoor;

  /// Server tag → [PhotoTag]; unknown or missing → `null` (no label strip).
  static PhotoTag? fromRaw(String? raw) => switch (raw) {
    'entrance' => PhotoTag.entrance,
    'parking' => PhotoTag.parking,
    'back_door' => PhotoTag.backDoor,
    _ => null,
  };
}
