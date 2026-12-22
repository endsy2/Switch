import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_km.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('km'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Switch'**
  String get appTitle;

  /// No description provided for @tabTasks.
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get tabTasks;

  /// No description provided for @tabCharge.
  ///
  /// In en, this message translates to:
  /// **'Charge'**
  String get tabCharge;

  /// No description provided for @tabLoan.
  ///
  /// In en, this message translates to:
  /// **'Loan'**
  String get tabLoan;

  /// No description provided for @tabMe.
  ///
  /// In en, this message translates to:
  /// **'Me'**
  String get tabMe;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @claimed.
  ///
  /// In en, this message translates to:
  /// **'Claimed'**
  String get claimed;

  /// No description provided for @km.
  ///
  /// In en, this message translates to:
  /// **'km'**
  String get km;

  /// No description provided for @inviteTitle.
  ///
  /// In en, this message translates to:
  /// **'Refer a friend to EV'**
  String get inviteTitle;

  /// No description provided for @inviteBody.
  ///
  /// In en, this message translates to:
  /// **'Bonus per friend, by the vehicle they switch to'**
  String get inviteBody;

  /// No description provided for @inviteEarned.
  ///
  /// In en, this message translates to:
  /// **'{count} switched · earned {amount}'**
  String inviteEarned(int count, String amount);

  /// No description provided for @inviteButton.
  ///
  /// In en, this message translates to:
  /// **'Invite friends'**
  String get inviteButton;

  /// No description provided for @inviteMessage.
  ///
  /// In en, this message translates to:
  /// **'Switch to an EV with me on the Switch app. My invite code: {code}'**
  String inviteMessage(String code);

  /// No description provided for @inviteCopied.
  ///
  /// In en, this message translates to:
  /// **'Invite copied. Paste it to a friend.'**
  String get inviteCopied;

  /// No description provided for @tasksSummary.
  ///
  /// In en, this message translates to:
  /// **'{done} tasks done · {rewards} to claim'**
  String tasksSummary(int done, int rewards);

  /// No description provided for @daysLeft.
  ///
  /// In en, this message translates to:
  /// **'{days}d left'**
  String daysLeft(int days);

  /// No description provided for @discount.
  ///
  /// In en, this message translates to:
  /// **'{pct}% off'**
  String discount(int pct);

  /// No description provided for @chargingCredit.
  ///
  /// In en, this message translates to:
  /// **'{amount} charging credit'**
  String chargingCredit(String amount);

  /// No description provided for @claim.
  ///
  /// In en, this message translates to:
  /// **'Claim {reward}'**
  String claim(String reward);

  /// No description provided for @stationSearch.
  ///
  /// In en, this message translates to:
  /// **'Search area or station'**
  String get stationSearch;

  /// No description provided for @filterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get filterAll;

  /// No description provided for @filterFast.
  ///
  /// In en, this message translates to:
  /// **'DC fast'**
  String get filterFast;

  /// No description provided for @filterFree.
  ///
  /// In en, this message translates to:
  /// **'Free now'**
  String get filterFree;

  /// No description provided for @stationsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No stations found'**
  String get stationsEmpty;

  /// No description provided for @stationFree.
  ///
  /// In en, this message translates to:
  /// **'Free {free}/{total}'**
  String stationFree(int free, int total);

  /// No description provided for @stationFull.
  ///
  /// In en, this message translates to:
  /// **'Full'**
  String get stationFull;

  /// No description provided for @stationWait.
  ///
  /// In en, this message translates to:
  /// **'~{minutes} min wait'**
  String stationWait(int minutes);

  /// No description provided for @myLocation.
  ///
  /// In en, this message translates to:
  /// **'My location'**
  String get myLocation;

  /// No description provided for @rewardOff.
  ///
  /// In en, this message translates to:
  /// **'off'**
  String get rewardOff;

  /// No description provided for @rewardCredit.
  ///
  /// In en, this message translates to:
  /// **'charging credit'**
  String get rewardCredit;

  /// No description provided for @allClaimed.
  ///
  /// In en, this message translates to:
  /// **'All rewards claimed'**
  String get allClaimed;

  /// No description provided for @remaining.
  ///
  /// In en, this message translates to:
  /// **'{count} to go'**
  String remaining(int count);

  /// No description provided for @inProgress.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get inProgress;

  /// No description provided for @completed.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get completed;

  /// No description provided for @findStation.
  ///
  /// In en, this message translates to:
  /// **'Find a station'**
  String get findStation;

  /// No description provided for @vehicleMoto.
  ///
  /// In en, this message translates to:
  /// **'Moto'**
  String get vehicleMoto;

  /// No description provided for @vehicleTuktuk.
  ///
  /// In en, this message translates to:
  /// **'Tuk-tuk'**
  String get vehicleTuktuk;

  /// No description provided for @vehicleCar.
  ///
  /// In en, this message translates to:
  /// **'Car'**
  String get vehicleCar;

  /// No description provided for @showAll.
  ///
  /// In en, this message translates to:
  /// **'Show all stations'**
  String get showAll;

  /// No description provided for @loanTitle.
  ///
  /// In en, this message translates to:
  /// **'Drive your own EV'**
  String get loanTitle;

  /// No description provided for @loanIntro.
  ///
  /// In en, this message translates to:
  /// **'Apply for your loan right here in the app.'**
  String get loanIntro;

  /// No description provided for @loanApply.
  ///
  /// In en, this message translates to:
  /// **'Apply for a loan'**
  String get loanApply;

  /// No description provided for @howItWorks.
  ///
  /// In en, this message translates to:
  /// **'How it works'**
  String get howItWorks;

  /// No description provided for @loanStep1.
  ///
  /// In en, this message translates to:
  /// **'Choose your EV'**
  String get loanStep1;

  /// No description provided for @loanStep2.
  ///
  /// In en, this message translates to:
  /// **'Pick your bank'**
  String get loanStep2;

  /// No description provided for @loanStep3.
  ///
  /// In en, this message translates to:
  /// **'Add your papers and details'**
  String get loanStep3;

  /// No description provided for @loanStep4.
  ///
  /// In en, this message translates to:
  /// **'See what you would pay, then send'**
  String get loanStep4;

  /// No description provided for @loanTermsTitle.
  ///
  /// In en, this message translates to:
  /// **'Loan terms'**
  String get loanTermsTitle;

  /// No description provided for @loanNote.
  ///
  /// In en, this message translates to:
  /// **'This is an estimate. The bank gives you the final amounts.'**
  String get loanNote;

  /// No description provided for @termDeposit.
  ///
  /// In en, this message translates to:
  /// **'Deposit'**
  String get termDeposit;

  /// No description provided for @termFee.
  ///
  /// In en, this message translates to:
  /// **'Admin fee'**
  String get termFee;

  /// No description provided for @termInterest.
  ///
  /// In en, this message translates to:
  /// **'Interest'**
  String get termInterest;

  /// No description provided for @termLength.
  ///
  /// In en, this message translates to:
  /// **'Time to pay'**
  String get termLength;

  /// No description provided for @ofPrice.
  ///
  /// In en, this message translates to:
  /// **'{pct}% of the price'**
  String ofPrice(int pct);

  /// No description provided for @perYear.
  ///
  /// In en, this message translates to:
  /// **'{rate} a year'**
  String perYear(String rate);

  /// No description provided for @chooseEv.
  ///
  /// In en, this message translates to:
  /// **'Choose your EV'**
  String get chooseEv;

  /// No description provided for @evPrice.
  ///
  /// In en, this message translates to:
  /// **'Price'**
  String get evPrice;

  /// No description provided for @payUpfront.
  ///
  /// In en, this message translates to:
  /// **'Pay at the start'**
  String get payUpfront;

  /// No description provided for @payMonthly.
  ///
  /// In en, this message translates to:
  /// **'Pay each month'**
  String get payMonthly;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// No description provided for @sentOn.
  ///
  /// In en, this message translates to:
  /// **'Sent {date}'**
  String sentOn(String date);

  /// No description provided for @papersMissing.
  ///
  /// In en, this message translates to:
  /// **'Papers missing: {count}'**
  String papersMissing(int count);

  /// No description provided for @papersCount.
  ///
  /// In en, this message translates to:
  /// **'{count} of {total} added'**
  String papersCount(int count, int total);

  /// No description provided for @filesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 file} other{{count} files}}'**
  String filesCount(int count);

  /// No description provided for @maritalStatus.
  ///
  /// In en, this message translates to:
  /// **'Marital status'**
  String get maritalStatus;

  /// No description provided for @acceptOffer.
  ///
  /// In en, this message translates to:
  /// **'Accept and book a visit'**
  String get acceptOffer;

  /// No description provided for @declinedNote.
  ///
  /// In en, this message translates to:
  /// **'This bank did not approve the loan. You can apply again.'**
  String get declinedNote;

  /// No description provided for @applyAgain.
  ///
  /// In en, this message translates to:
  /// **'Apply again'**
  String get applyAgain;

  /// No description provided for @visitTitle.
  ///
  /// In en, this message translates to:
  /// **'Book a branch visit'**
  String get visitTitle;

  /// No description provided for @branch.
  ///
  /// In en, this message translates to:
  /// **'Branch'**
  String get branch;

  /// No description provided for @day.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get day;

  /// No description provided for @time.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get time;

  /// No description provided for @confirmVisit.
  ///
  /// In en, this message translates to:
  /// **'Confirm visit'**
  String get confirmVisit;

  /// No description provided for @yourVisit.
  ///
  /// In en, this message translates to:
  /// **'Your branch visit'**
  String get yourVisit;

  /// No description provided for @bringPapers.
  ///
  /// In en, this message translates to:
  /// **'Bring your original papers with you.'**
  String get bringPapers;

  /// No description provided for @estimateTitle.
  ///
  /// In en, this message translates to:
  /// **'Your estimate'**
  String get estimateTitle;

  /// No description provided for @eachMonth.
  ///
  /// In en, this message translates to:
  /// **'Each month'**
  String get eachMonth;

  /// No description provided for @yourEarnings.
  ///
  /// In en, this message translates to:
  /// **'Your earnings'**
  String get yourEarnings;

  /// No description provided for @otherLoansShort.
  ///
  /// In en, this message translates to:
  /// **'Other loans'**
  String get otherLoansShort;

  /// No description provided for @thisLoan.
  ///
  /// In en, this message translates to:
  /// **'This loan, from'**
  String get thisLoan;

  /// No description provided for @leftForYou.
  ///
  /// In en, this message translates to:
  /// **'Left for you'**
  String get leftForYou;

  /// No description provided for @shortBy.
  ///
  /// In en, this message translates to:
  /// **'You are short by'**
  String get shortBy;

  /// No description provided for @shortTryCheaper.
  ///
  /// In en, this message translates to:
  /// **'Your earnings do not cover this loan. A cheaper EV may fit better.'**
  String get shortTryCheaper;

  /// No description provided for @shortBankDecides.
  ///
  /// In en, this message translates to:
  /// **'Your earnings do not cover this loan. You can still apply, and the bank will decide.'**
  String get shortBankDecides;

  /// No description provided for @errFullName.
  ///
  /// In en, this message translates to:
  /// **'Enter your full name, as on your ID card'**
  String get errFullName;

  /// No description provided for @docBills.
  ///
  /// In en, this message translates to:
  /// **'Water and electricity bills, last 3 months'**
  String get docBills;

  /// No description provided for @papersTitle.
  ///
  /// In en, this message translates to:
  /// **'Your papers'**
  String get papersTitle;

  /// No description provided for @papersBody.
  ///
  /// In en, this message translates to:
  /// **'Add photos or PDFs. If one is missing you can still continue, and the bank may ask for it later.'**
  String get papersBody;

  /// No description provided for @addFile.
  ///
  /// In en, this message translates to:
  /// **'Add file'**
  String get addFile;

  /// No description provided for @addAnother.
  ///
  /// In en, this message translates to:
  /// **'Add another'**
  String get addAnother;

  /// No description provided for @removeFile.
  ///
  /// In en, this message translates to:
  /// **'Remove file'**
  String get removeFile;

  /// No description provided for @errPaper.
  ///
  /// In en, this message translates to:
  /// **'Use a photo (JPG, PNG) or PDF under 10 MB'**
  String get errPaper;

  /// No description provided for @errPicker.
  ///
  /// In en, this message translates to:
  /// **'Could not open your files. Please try again.'**
  String get errPicker;

  /// No description provided for @upToMonths.
  ///
  /// In en, this message translates to:
  /// **'Up to {count} months'**
  String upToMonths(int count);

  /// No description provided for @askBank.
  ///
  /// In en, this message translates to:
  /// **'Ask the bank'**
  String get askBank;

  /// No description provided for @docsNeeded.
  ///
  /// In en, this message translates to:
  /// **'Documents to prepare'**
  String get docsNeeded;

  /// No description provided for @docIdCard.
  ///
  /// In en, this message translates to:
  /// **'National ID card, front and back'**
  String get docIdCard;

  /// No description provided for @docFamilyBook.
  ///
  /// In en, this message translates to:
  /// **'Family book or residence book'**
  String get docFamilyBook;

  /// No description provided for @docAddress.
  ///
  /// In en, this message translates to:
  /// **'Address certified by the local authority'**
  String get docAddress;

  /// No description provided for @docIncome.
  ///
  /// In en, this message translates to:
  /// **'Salary or earnings, last 3 months'**
  String get docIncome;

  /// No description provided for @chooseBank.
  ///
  /// In en, this message translates to:
  /// **'Choose this bank'**
  String get chooseBank;

  /// No description provided for @removeBank.
  ///
  /// In en, this message translates to:
  /// **'Remove this bank'**
  String get removeBank;

  /// No description provided for @chosen.
  ///
  /// In en, this message translates to:
  /// **'Chosen'**
  String get chosen;

  /// No description provided for @stepOf.
  ///
  /// In en, this message translates to:
  /// **'Step {step} of {total}'**
  String stepOf(int step, int total);

  /// No description provided for @detailsTitle.
  ///
  /// In en, this message translates to:
  /// **'Your details'**
  String get detailsTitle;

  /// No description provided for @aboutYou.
  ///
  /// In en, this message translates to:
  /// **'About you'**
  String get aboutYou;

  /// No description provided for @fullName.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get fullName;

  /// No description provided for @birthDate.
  ///
  /// In en, this message translates to:
  /// **'Date of birth'**
  String get birthDate;

  /// No description provided for @idNumber.
  ///
  /// In en, this message translates to:
  /// **'National ID number'**
  String get idNumber;

  /// No description provided for @single.
  ///
  /// In en, this message translates to:
  /// **'Single'**
  String get single;

  /// No description provided for @married.
  ///
  /// In en, this message translates to:
  /// **'Married'**
  String get married;

  /// No description provided for @address.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get address;

  /// No description provided for @province.
  ///
  /// In en, this message translates to:
  /// **'Province or city'**
  String get province;

  /// No description provided for @district.
  ///
  /// In en, this message translates to:
  /// **'District'**
  String get district;

  /// No description provided for @commune.
  ///
  /// In en, this message translates to:
  /// **'Commune'**
  String get commune;

  /// No description provided for @workIncome.
  ///
  /// In en, this message translates to:
  /// **'Work and income'**
  String get workIncome;

  /// No description provided for @yearsDriving.
  ///
  /// In en, this message translates to:
  /// **'Years working as a driver'**
  String get yearsDriving;

  /// No description provided for @monthlyIncome.
  ///
  /// In en, this message translates to:
  /// **'Earnings each month (\$)'**
  String get monthlyIncome;

  /// No description provided for @otherLoans.
  ///
  /// In en, this message translates to:
  /// **'Other loan payments each month (\$)'**
  String get otherLoans;

  /// No description provided for @otherLoansHelp.
  ///
  /// In en, this message translates to:
  /// **'Enter 0 if you have none'**
  String get otherLoansHelp;

  /// No description provided for @errRequired.
  ///
  /// In en, this message translates to:
  /// **'Please fill this in'**
  String get errRequired;

  /// No description provided for @errIdNumber.
  ///
  /// In en, this message translates to:
  /// **'Needs at least 9 digits'**
  String get errIdNumber;

  /// No description provided for @pickBanks.
  ///
  /// In en, this message translates to:
  /// **'Pick your banks'**
  String get pickBanks;

  /// No description provided for @pickBanksBody.
  ///
  /// In en, this message translates to:
  /// **'Tap a bank to see the papers it needs.'**
  String get pickBanksBody;

  /// No description provided for @sendApplication.
  ///
  /// In en, this message translates to:
  /// **'Send application'**
  String get sendApplication;

  /// No description provided for @yourApplication.
  ///
  /// In en, this message translates to:
  /// **'Your application'**
  String get yourApplication;

  /// No description provided for @bankAnswers.
  ///
  /// In en, this message translates to:
  /// **'Answers from banks'**
  String get bankAnswers;

  /// No description provided for @statusPending.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the bank'**
  String get statusPending;

  /// No description provided for @statusDocs.
  ///
  /// In en, this message translates to:
  /// **'The bank needs a document'**
  String get statusDocs;

  /// No description provided for @statusOffered.
  ///
  /// In en, this message translates to:
  /// **'Offer received'**
  String get statusOffered;

  /// No description provided for @statusDeclined.
  ///
  /// In en, this message translates to:
  /// **'Declined'**
  String get statusDeclined;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @myLoan.
  ///
  /// In en, this message translates to:
  /// **'My loan'**
  String get myLoan;

  /// No description provided for @insurance.
  ///
  /// In en, this message translates to:
  /// **'Insurance'**
  String get insurance;

  /// No description provided for @help.
  ///
  /// In en, this message translates to:
  /// **'Help'**
  String get help;

  /// No description provided for @comingSoon.
  ///
  /// In en, this message translates to:
  /// **'Coming soon'**
  String get comingSoon;

  /// No description provided for @evNone.
  ///
  /// In en, this message translates to:
  /// **'No EV yet'**
  String get evNone;

  /// No description provided for @evApplied.
  ///
  /// In en, this message translates to:
  /// **'Applied for an EV'**
  String get evApplied;

  /// No description provided for @evHas.
  ///
  /// In en, this message translates to:
  /// **'Has an EV'**
  String get evHas;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'km'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'km':
      return AppLocalizationsKm();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
