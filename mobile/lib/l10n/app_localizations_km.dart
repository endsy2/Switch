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

  @override
  String get loanTitle => 'បើកបរ EV ផ្ទាល់ខ្លួន';

  @override
  String get loanIntro => 'ដាក់ពាក្យសុំកម្ចី នៅក្នុងកម្មវិធីនេះផ្ទាល់។';

  @override
  String get loanApply => 'ដាក់ពាក្យសុំកម្ចី';

  @override
  String get howItWorks => 'របៀបដំណើរការ';

  @override
  String get loanStep1 => 'ជ្រើសរើស EV របស់អ្នក';

  @override
  String get loanStep2 => 'ជ្រើសរើសធនាគារ';

  @override
  String get loanStep3 => 'បន្ថែមឯកសារ និងព័ត៌មាន';

  @override
  String get loanStep4 => 'មើលចំនួនត្រូវបង់ ហើយផ្ញើ';

  @override
  String get loanTermsTitle => 'លក្ខខណ្ឌកម្ចី';

  @override
  String get loanNote => 'នេះជាការប៉ាន់ស្មាន។ ធនាគារនឹងប្រាប់ចំនួនពិតប្រាកដ។';

  @override
  String get termDeposit => 'ប្រាក់កក់';

  @override
  String get termFee => 'ថ្លៃរដ្ឋបាល';

  @override
  String get termInterest => 'ការប្រាក់';

  @override
  String get termLength => 'រយៈពេលបង់';

  @override
  String ofPrice(int pct) {
    return '$pct% នៃតម្លៃ';
  }

  @override
  String perYear(String rate) {
    return '$rate ក្នុងមួយឆ្នាំ';
  }

  @override
  String get chooseEv => 'ជ្រើសរើស EV របស់អ្នក';

  @override
  String get evPrice => 'តម្លៃ';

  @override
  String get payUpfront => 'បង់ដំបូង';

  @override
  String get payMonthly => 'បង់ប្រចាំខែ';

  @override
  String get next => 'បន្ទាប់';

  @override
  String sentOn(String date) {
    return 'បានផ្ញើ $date';
  }

  @override
  String papersMissing(int count) {
    return 'ខ្វះឯកសារ៖ $count';
  }

  @override
  String papersCount(int count, int total) {
    return 'បានបន្ថែម $count ក្នុងចំណោម $total';
  }

  @override
  String filesCount(int count) {
    return '$count ឯកសារ';
  }

  @override
  String get maritalStatus => 'ស្ថានភាពគ្រួសារ';

  @override
  String get acceptOffer => 'យល់ព្រម និងកក់ថ្ងៃទៅសាខា';

  @override
  String get declinedNote =>
      'ធនាគារនេះមិនបានអនុម័តកម្ចីទេ។ អ្នកអាចដាក់ពាក្យម្ដងទៀត។';

  @override
  String get applyAgain => 'ដាក់ពាក្យម្ដងទៀត';

  @override
  String get visitTitle => 'កក់ថ្ងៃទៅសាខា';

  @override
  String get branch => 'សាខា';

  @override
  String get day => 'ថ្ងៃ';

  @override
  String get time => 'ម៉ោង';

  @override
  String get confirmVisit => 'បញ្ជាក់ការណាត់';

  @override
  String get yourVisit => 'ការណាត់នៅសាខារបស់អ្នក';

  @override
  String get bringPapers => 'សូមយកឯកសារច្បាប់ដើមមកជាមួយ។';

  @override
  String get estimateTitle => 'ការប៉ាន់ស្មានរបស់អ្នក';

  @override
  String get eachMonth => 'ក្នុងមួយខែ';

  @override
  String get yourEarnings => 'ចំណូលរបស់អ្នក';

  @override
  String get otherLoansShort => 'កម្ចីផ្សេង';

  @override
  String get thisLoan => 'កម្ចីនេះ ចាប់ពី';

  @override
  String get leftForYou => 'នៅសល់សម្រាប់អ្នក';

  @override
  String get shortBy => 'អ្នកនៅខ្វះ';

  @override
  String get shortTryCheaper =>
      'ចំណូលរបស់អ្នកមិនគ្រប់សម្រាប់កម្ចីនេះទេ។ EV ដែលថោកជាងអាចសមជាង។';

  @override
  String get shortBankDecides =>
      'ចំណូលរបស់អ្នកមិនគ្រប់សម្រាប់កម្ចីនេះទេ។ អ្នកនៅតែអាចដាក់ពាក្យបាន ហើយធនាគារនឹងសម្រេច។';

  @override
  String get errFullName => 'សូមបញ្ចូលឈ្មោះពេញ ដូចក្នុងអត្តសញ្ញាណប័ណ្ណ';

  @override
  String get docBills => 'វិក្កយបត្រទឹកភ្លើង 3 ខែចុងក្រោយ';

  @override
  String get papersTitle => 'ឯកសាររបស់អ្នក';

  @override
  String get papersBody =>
      'បន្ថែមរូបថត ឬ PDF។ បើខ្វះឯកសារណាមួយ អ្នកនៅតែអាចបន្តបាន ហើយធនាគារអាចសុំនៅពេលក្រោយ។';

  @override
  String get addFile => 'បន្ថែមឯកសារ';

  @override
  String get addAnother => 'បន្ថែមទៀត';

  @override
  String get removeFile => 'លុបឯកសារ';

  @override
  String get errPaper => 'សូមប្រើរូបថត (JPG, PNG) ឬ PDF ក្រោម 10 MB';

  @override
  String get errPicker => 'មិនអាចបើកឯកសារបានទេ។ សូមព្យាយាមម្ដងទៀត។';

  @override
  String upToMonths(int count) {
    return 'រហូតដល់ $count ខែ';
  }

  @override
  String get askBank => 'សូមសួរធនាគារ';

  @override
  String get docsNeeded => 'ឯកសារត្រូវត្រៀម';

  @override
  String get docIdCard => 'អត្តសញ្ញាណប័ណ្ណ (មុខ និងក្រោយ)';

  @override
  String get docFamilyBook => 'សៀវភៅគ្រួសារ ឬសៀវភៅស្នាក់នៅ';

  @override
  String get docAddress => 'លិខិតបញ្ជាក់អាសយដ្ឋានពីអាជ្ញាធរ';

  @override
  String get docIncome => 'ប្រាក់ខែ ឬចំណូល 3 ខែចុងក្រោយ';

  @override
  String get chooseBank => 'ជ្រើសរើសធនាគារនេះ';

  @override
  String get removeBank => 'ដកធនាគារនេះចេញ';

  @override
  String get chosen => 'បានជ្រើសរើស';

  @override
  String stepOf(int step, int total) {
    return 'ជំហានទី $step នៃ $total';
  }

  @override
  String get detailsTitle => 'ព័ត៌មានរបស់អ្នក';

  @override
  String get aboutYou => 'អំពីអ្នក';

  @override
  String get fullName => 'ឈ្មោះពេញ';

  @override
  String get birthDate => 'ថ្ងៃខែឆ្នាំកំណើត';

  @override
  String get idNumber => 'លេខអត្តសញ្ញាណប័ណ្ណ';

  @override
  String get single => 'នៅលីវ';

  @override
  String get married => 'រៀបការហើយ';

  @override
  String get address => 'អាសយដ្ឋាន';

  @override
  String get province => 'ខេត្ត ឬរាជធានី';

  @override
  String get district => 'ស្រុក ឬខណ្ឌ';

  @override
  String get commune => 'ឃុំ ឬសង្កាត់';

  @override
  String get workIncome => 'ការងារ និងចំណូល';

  @override
  String get yearsDriving => 'ចំនួនឆ្នាំធ្វើជាអ្នកបើកបរ';

  @override
  String get monthlyIncome => 'ចំណូលប្រចាំខែ (\$)';

  @override
  String get otherLoans => 'បង់កម្ចីផ្សេងប្រចាំខែ (\$)';

  @override
  String get otherLoansHelp => 'បញ្ចូល 0 បើគ្មាន';

  @override
  String get errRequired => 'សូមបំពេញ';

  @override
  String get errIdNumber => 'ត្រូវមានយ៉ាងតិច 9 ខ្ទង់';

  @override
  String get pickBanks => 'ជ្រើសរើសធនាគារ';

  @override
  String get pickBanksBody => 'ចុចលើធនាគារដើម្បីមើលឯកសារត្រូវការ។';

  @override
  String get sendApplication => 'ផ្ញើពាក្យស្នើសុំ';

  @override
  String get yourApplication => 'ពាក្យស្នើសុំរបស់អ្នក';

  @override
  String get bankAnswers => 'ចម្លើយពីធនាគារ';

  @override
  String get statusPending => 'កំពុងរង់ចាំធនាគារ';

  @override
  String get statusDocs => 'ធនាគារត្រូវការឯកសារ';

  @override
  String get statusOffered => 'បានទទួលសំណើ';

  @override
  String get statusDeclined => 'ត្រូវបានបដិសេធ';

  @override
  String get settings => 'ការកំណត់';

  @override
  String get myLoan => 'កម្ចីរបស់ខ្ញុំ';

  @override
  String get insurance => 'ធានារ៉ាប់រង';

  @override
  String get help => 'ជំនួយ';

  @override
  String get comingSoon => 'នឹងមានឆាប់ៗនេះ';

  @override
  String get evNone => 'មិនទាន់មាន EV';

  @override
  String get evApplied => 'បានដាក់ពាក្យសុំ EV';

  @override
  String get evHas => 'មាន EV';

  @override
  String get language => 'ភាសា';
}
