/// Result of one `POST /v1/routes/{id}/notify` that returned `200`
/// (data-model.md › NotifyOutcome). `200` alone is not success (D20).
sealed class NotifyOutcome {
  const NotifyOutcome();
}

/// `status: "sent"` for the requested stop.
final class NotifySent extends NotifyOutcome {
  const NotifySent([this.sentAt]);
  final DateTime? sentAt;
}

/// `status: "failed"`: the driver was definitely not notified.
final class NotifyRejected extends NotifyOutcome {
  const NotifyRejected([this.reason]);
  final String? reason;
}

/// Any other payload: the outcome is unknown.
final class NotifyUnknown extends NotifyOutcome {
  const NotifyUnknown(this.detail);
  final String detail;
}
