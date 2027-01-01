/// The date span covered by the stored medication events.
///
/// Computed in SQL (`MIN(date)`/`MAX(date)` over the ISO-8601 `date` column)
/// by EventRepository.watchDateRange and surfaced through
/// eventDateRangeProvider: the graphs page uses it to populate its year
/// dropdown without loading the whole event history.
class EventDateRange {
  const EventDateRange(this.oldest, this.newest);

  /// Date of the oldest stored event.
  final DateTime oldest;

  /// Date of the newest stored event.
  final DateTime newest;
}
