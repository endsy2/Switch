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

  /// No description provided for @shareData.
  ///
  /// In en, this message translates to:
  /// **'Share my Grab data'**
  String get shareData;

  /// No description provided for @shareDataBody.
  ///
  /// In en, this message translates to:
  /// **'Banks use it to review your loan application'**
  String get shareDataBody;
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
