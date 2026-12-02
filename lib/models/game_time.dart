const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

String _clock(DateTime time) {
  final hour = time.hour % 12 == 0 ? 12 : time.hour % 12;
  final minute = time.minute.toString().padLeft(2, '0');
  return '$hour:$minute ${time.hour < 12 ? 'AM' : 'PM'}';
}

/// Kickoff in the phone's time zone, such as "Today · 7:20 PM" or
/// "Sun 11/8 · 1:00 PM".
String friendlyKickoff(DateTime kickoff, {DateTime? now}) {
  final local = kickoff.toLocal();
  final current = (now ?? DateTime.now()).toLocal();
  // Compare calendar dates in UTC so a daylight-saving change cannot shift them.
  final days = DateTime.utc(
    local.year,
    local.month,
    local.day,
  ).difference(DateTime.utc(current.year, current.month, current.day)).inDays;
  final day = switch (days) {
    0 => 'Today',
    1 => 'Tomorrow',
    -1 => 'Yesterday',
    _ => '${_weekdays[local.weekday - 1]} ${local.month}/${local.day}',
  };
  return '$day · ${_clock(local)}';
}

/// How long ago the schedule was fetched. A phone clock running behind the
/// server gives a negative age, which also reads as "just now".
String updatedAgo(DateTime fetchedAt, {DateTime? now}) {
  final age = (now ?? DateTime.now()).difference(fetchedAt);
  if (age.inMinutes < 1) return 'Updated just now';
  if (age.inMinutes < 60) return 'Updated ${age.inMinutes} min ago';
  if (age.inHours < 24) return 'Updated ${age.inHours} hr ago';
  return 'Updated ${age.inDays} ${age.inDays == 1 ? 'day' : 'days'} ago';
}

/// Time left before kickoff, for games starting within 24 hours. Null otherwise.
String? kickoffCountdown(DateTime kickoff, {DateTime? now}) {
  final left = kickoff.difference(now ?? DateTime.now());
  if (left.isNegative || left > const Duration(hours: 24)) return null;
  if (left.inMinutes < 1) return 'Kicks off in under a minute';
  final minutes = left.inMinutes % 60;
  return left.inHours == 0
      ? 'Kicks off in ${minutes}m'
      : 'Kicks off in ${left.inHours}h ${minutes}m';
}
