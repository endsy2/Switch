const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

/// Turns 31 January into "31 Jan".
String dayAndMonth(DateTime day) => '${day.day} ${_months[day.month - 1]}';

/// Turns 31 January 2027 into "31 Jan 2027".
String fullDate(DateTime day) => '${dayAndMonth(day)} ${day.year}';

/// Turns 5 January 2027, 9:00 into "Tue 5 Jan 2027, 9:00".
String meetingTime(DateTime at) =>
    '${_weekdays[at.weekday - 1]} ${fullDate(at)}, ${_time(at)}';

/// Turns a time into "today 14:05", or "27 Dec 14:05" on another day. Both times are
/// in Cambodia.
String dayAndTime(DateTime at, {required DateTime now}) {
  final isToday =
      at.year == now.year && at.month == now.month && at.day == now.day;
  return '${isToday ? 'today' : dayAndMonth(at)} ${_time(at)}';
}

/// Cambodia is always 7 hours ahead of UTC. The phone may be set to another
/// country, so its own time zone isn't used.
DateTime inCambodia(DateTime at) => at.toUtc().add(const Duration(hours: 7));

String _time(DateTime at) => '${at.hour}:${'${at.minute}'.padLeft(2, '0')}';
