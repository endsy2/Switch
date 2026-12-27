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
    '${_weekdays[at.weekday - 1]} ${fullDate(at)}, '
    '${at.hour}:${'${at.minute}'.padLeft(2, '0')}';
