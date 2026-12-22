// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Khmer Central Khmer (`km`).
class AppLocalizationsKm extends AppLocalizations {
  AppLocalizationsKm([String locale = 'km']) : super(locale);

  @override
  String get appTitle => 'Switch';

  @override
  String get tabTasks => 'កិច្ចការ';

  @override
  String get tabCharge => 'សាកថ្ម';

  @override
  String get tabLoan => 'កម្ចី';

  @override
  String get tabMe => 'ខ្ញុំ';

  @override
  String get done => 'រួចរាល់';

  @override
  String get claimed => 'បានទទួល';

  @override
  String get km => 'គ.ម';

  @override
  String get inviteTitle => 'ណែនាំមិត្តប្ដូរមក EV';

  @override
  String get inviteBody => 'រង្វាន់ក្នុងមិត្តម្នាក់ តាមប្រភេទយានដែលប្ដូរ';

  @override
  String inviteEarned(int count, String amount) {
    return 'ប្ដូរបាន $count នាក់ · ទទួលបាន $amount';
  }

  @override
  String get inviteButton => 'អញ្ជើញមិត្ត';

  @override
  String inviteMessage(String code) {
    return 'ប្ដូរមក EV ជាមួយខ្ញុំតាមកម្មវិធី Switch។ កូដអញ្ជើញរបស់ខ្ញុំ៖ $code';
  }

  @override
  String get inviteCopied => 'បានចម្លងសារអញ្ជើញ។ សូមផ្ញើទៅមិត្តរបស់អ្នក។';

  @override
  String tasksSummary(int done, int rewards) {
    return 'កិច្ចការរួចរាល់ $done · រង្វាន់ $rewards';
  }

  @override
  String daysLeft(int days) {
    return '$days ថ្ងៃ';
  }

  @override
  String discount(int pct) {
    return 'បញ្ចុះ $pct%';
  }

  @override
  String chargingCredit(String amount) {
    return 'ប្រាក់សាកថ្ម $amount';
  }

  @override
  String claim(String reward) {
    return 'ទទួល$reward';
  }

  @override
  String get stationSearch => 'ស្វែងរកតំបន់ ឬស្ថានីយ';

  @override
  String get filterAll => 'ទាំងអស់';

  @override
  String get filterFast => 'DC លឿន';

  @override
  String get filterFree => 'ទំនេរឥឡូវ';

  @override
  String get stationsEmpty => 'រកមិនឃើញស្ថានីយ';

  @override
  String stationFree(int free, int total) {
    return 'ទំនេរ $free/$total';
  }

  @override
  String get stationFull => 'ពេញ';

  @override
  String stationWait(int minutes) {
    return 'រង់ចាំ ~$minutes នាទី';
  }

  @override
  String get myLocation => 'ទីតាំងរបស់ខ្ញុំ';

  @override
  String get rewardOff => 'បញ្ចុះ';

  @override
  String get rewardCredit => 'ប្រាក់សាកថ្ម';

  @override
  String get allClaimed => 'បានទទួលរង្វាន់ទាំងអស់';

  @override
  String remaining(int count) {
    return 'នៅសល់ $count';
  }

  @override
  String get inProgress => 'កំពុងធ្វើ';

  @override
  String get completed => 'បានបញ្ចប់';

  @override
  String get findStation => 'រកស្ថានីយសាកថ្ម';

  @override
  String get vehicleMoto => 'ម៉ូតូ';

  @override
  String get vehicleTuktuk => 'តុកតុក';

  @override
  String get vehicleCar => 'រថយន្ត';

  @override
  String get showAll => 'បង្ហាញស្ថានីយទាំងអស់';
}
