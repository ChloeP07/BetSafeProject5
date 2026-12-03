import 'demo_state.dart';

DateTime calendarDay(DateTime date) =>
    DateTime(date.year, date.month, date.day);
DateTime weekStart(DateTime date) =>
    DateTime(date.year, date.month, date.day - date.weekday + 1);
List<DateTime> weekDays(DateTime start) => [
  for (var i = 0; i < 7; i++) DateTime(start.year, start.month, start.day + i),
];

/// Use calendar days rather than elapsed hours across daylight-saving changes.
Game? nextScheduledGame(Iterable<Game> games, DateTime day, DateTime now) {
  final afterDay = DateTime(day.year, day.month, day.day + 1);
  final candidates =
      games
          .where(
            (game) =>
                !game.isSimulation &&
                game.status == 'scheduled' &&
                game.kickoff != null &&
                !game.kickoff!.toLocal().isBefore(afterDay) &&
                game.kickoff!.isAfter(now),
          )
          .toList()
        ..sort((a, b) => a.kickoff!.compareTo(b.kickoff!));
  return candidates.firstOrNull;
}
