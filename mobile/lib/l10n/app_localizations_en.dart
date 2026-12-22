// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Switch';

  @override
  String get tabTasks => 'Tasks';

  @override
  String get tabCharge => 'Charge';

  @override
  String get tabLoan => 'Loan';

  @override
  String get tabMe => 'Me';

  @override
  String get done => 'Done';

  @override
  String get claimed => 'Claimed';

  @override
  String get km => 'km';

  @override
  String get inviteTitle => 'Refer a friend to EV';

  @override
  String get inviteBody => 'Bonus per friend, by the vehicle they switch to';

  @override
  String inviteEarned(int count, String amount) {
    return '$count switched · earned $amount';
  }

  @override
  String get inviteButton => 'Invite friends';

  @override
  String inviteMessage(String code) {
    return 'Switch to an EV with me on the Switch app. My invite code: $code';
  }

  @override
  String get inviteCopied => 'Invite copied. Paste it to a friend.';

  @override
  String tasksSummary(int done, int rewards) {
    return '$done tasks done · $rewards to claim';
  }

  @override
  String daysLeft(int days) {
    return '${days}d left';
  }

  @override
  String discount(int pct) {
    return '$pct% off';
  }

  @override
  String chargingCredit(String amount) {
    return '$amount charging credit';
  }

  @override
  String claim(String reward) {
    return 'Claim $reward';
  }

  @override
  String get stationSearch => 'Search area or station';

  @override
  String get filterAll => 'All';

  @override
  String get filterFast => 'DC fast';

  @override
  String get filterFree => 'Free now';

  @override
  String get stationsEmpty => 'No stations found';

  @override
  String stationFree(int free, int total) {
    return 'Free $free/$total';
  }

  @override
  String get stationFull => 'Full';

  @override
  String stationWait(int minutes) {
    return '~$minutes min wait';
  }

  @override
  String get myLocation => 'My location';

  @override
  String get rewardOff => 'off';

  @override
  String get rewardCredit => 'charging credit';

  @override
  String get allClaimed => 'All rewards claimed';

  @override
  String remaining(int count) {
    return '$count to go';
  }

  @override
  String get inProgress => 'In progress';

  @override
  String get completed => 'Completed';

  @override
  String get findStation => 'Find a station';

  @override
  String get vehicleMoto => 'Moto';

  @override
  String get vehicleTuktuk => 'Tuk-tuk';

  @override
  String get vehicleCar => 'Car';

  @override
  String get showAll => 'Show all stations';

  @override
  String get settings => 'Settings';

  @override
  String get myLoan => 'My loan';

  @override
  String get insurance => 'Insurance';

  @override
  String get help => 'Help';

  @override
  String get comingSoon => 'Coming soon';

  @override
  String get evNone => 'No EV yet';

  @override
  String get evApplied => 'Applied for an EV';

  @override
  String get evHas => 'Has an EV';

  @override
  String get language => 'Language';

  @override
  String get shareData => 'Share my Grab data';

  @override
  String get shareDataBody => 'Banks use it to review your loan application';
}
