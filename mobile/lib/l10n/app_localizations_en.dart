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
  String get loanTitle => 'Drive your own EV';

  @override
  String get loanIntro => 'Apply for your loan right here in the app.';

  @override
  String get loanApply => 'Apply for a loan';

  @override
  String get howItWorks => 'How it works';

  @override
  String get loanStep1 => 'Choose your EV';

  @override
  String get loanStep2 => 'Pick your bank';

  @override
  String get loanStep3 => 'Add your papers and details';

  @override
  String get loanStep4 => 'See what you would pay, then send';

  @override
  String get loanTermsTitle => 'Loan terms';

  @override
  String get loanNote =>
      'This is an estimate. The bank gives you the final amounts.';

  @override
  String get termDeposit => 'Deposit';

  @override
  String get termFee => 'Admin fee';

  @override
  String get termInterest => 'Interest';

  @override
  String get termLength => 'Time to pay';

  @override
  String ofPrice(int pct) {
    return '$pct% of the price';
  }

  @override
  String perYear(String rate) {
    return '$rate a year';
  }

  @override
  String get chooseEv => 'Choose your EV';

  @override
  String get evPrice => 'Price';

  @override
  String get payUpfront => 'Pay at the start';

  @override
  String get payMonthly => 'Pay each month';

  @override
  String get next => 'Next';

  @override
  String sentOn(String date) {
    return 'Sent $date';
  }

  @override
  String papersMissing(int count) {
    return 'Papers missing: $count';
  }

  @override
  String papersCount(int count, int total) {
    return '$count of $total added';
  }

  @override
  String filesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files',
      one: '1 file',
    );
    return '$_temp0';
  }

  @override
  String get maritalStatus => 'Marital status';

  @override
  String get acceptOffer => 'Accept and book a visit';

  @override
  String get declinedNote =>
      'This bank did not approve the loan. You can apply again.';

  @override
  String get applyAgain => 'Apply again';

  @override
  String get visitTitle => 'Book a branch visit';

  @override
  String get branch => 'Branch';

  @override
  String get day => 'Day';

  @override
  String get time => 'Time';

  @override
  String get confirmVisit => 'Confirm visit';

  @override
  String get yourVisit => 'Your branch visit';

  @override
  String get bringPapers => 'Bring your original papers with you.';

  @override
  String get estimateTitle => 'Your estimate';

  @override
  String get eachMonth => 'Each month';

  @override
  String get yourEarnings => 'Your earnings';

  @override
  String get otherLoansShort => 'Other loans';

  @override
  String get thisLoan => 'This loan, from';

  @override
  String get leftForYou => 'Left for you';

  @override
  String get shortBy => 'You are short by';

  @override
  String get shortTryCheaper =>
      'Your earnings do not cover this loan. A cheaper EV may fit better.';

  @override
  String get shortBankDecides =>
      'Your earnings do not cover this loan. You can still apply, and the bank will decide.';

  @override
  String get errFullName => 'Enter your full name, as on your ID card';

  @override
  String get docBills => 'Water and electricity bills, last 3 months';

  @override
  String get papersTitle => 'Your papers';

  @override
  String get papersBody =>
      'Add photos or PDFs. If one is missing you can still continue, and the bank may ask for it later.';

  @override
  String get addFile => 'Add file';

  @override
  String get addAnother => 'Add another';

  @override
  String get removeFile => 'Remove file';

  @override
  String get errPaper => 'Use a photo (JPG, PNG) or PDF under 10 MB';

  @override
  String get errPicker => 'Could not open your files. Please try again.';

  @override
  String upToMonths(int count) {
    return 'Up to $count months';
  }

  @override
  String get askBank => 'Ask the bank';

  @override
  String get docsNeeded => 'Documents to prepare';

  @override
  String get docIdCard => 'National ID card, front and back';

  @override
  String get docFamilyBook => 'Family book or residence book';

  @override
  String get docAddress => 'Address certified by the local authority';

  @override
  String get docIncome => 'Salary or earnings, last 3 months';

  @override
  String get chooseBank => 'Choose this bank';

  @override
  String get removeBank => 'Remove this bank';

  @override
  String get chosen => 'Chosen';

  @override
  String stepOf(int step, int total) {
    return 'Step $step of $total';
  }

  @override
  String get detailsTitle => 'Your details';

  @override
  String get aboutYou => 'About you';

  @override
  String get fullName => 'Full name';

  @override
  String get birthDate => 'Date of birth';

  @override
  String get idNumber => 'National ID number';

  @override
  String get single => 'Single';

  @override
  String get married => 'Married';

  @override
  String get address => 'Address';

  @override
  String get province => 'Province or city';

  @override
  String get district => 'District';

  @override
  String get commune => 'Commune';

  @override
  String get workIncome => 'Work and income';

  @override
  String get yearsDriving => 'Years working as a driver';

  @override
  String get monthlyIncome => 'Earnings each month (\$)';

  @override
  String get otherLoans => 'Other loan payments each month (\$)';

  @override
  String get otherLoansHelp => 'Enter 0 if you have none';

  @override
  String get errRequired => 'Please fill this in';

  @override
  String get errIdNumber => 'Needs at least 9 digits';

  @override
  String get pickBanks => 'Pick your banks';

  @override
  String get pickBanksBody => 'Tap a bank to see the papers it needs.';

  @override
  String get sendApplication => 'Send application';

  @override
  String get yourApplication => 'Your application';

  @override
  String get bankAnswers => 'Answers from banks';

  @override
  String get statusPending => 'Waiting for the bank';

  @override
  String get statusDocs => 'The bank needs a document';

  @override
  String get statusOffered => 'Offer received';

  @override
  String get statusDeclined => 'Declined';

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
}
