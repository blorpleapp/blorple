import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_hi.dart';
import 'app_localizations_ja.dart';
import 'app_localizations_ko.dart';
import 'app_localizations_zh.dart';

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

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('es'),
    Locale('hi'),
    Locale('ja'),
    Locale('ko'),
    Locale('zh')
  ];

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @phoneTitle.
  ///
  /// In en, this message translates to:
  /// **'Phone control'**
  String get phoneTitle;

  /// No description provided for @phoneIntro.
  ///
  /// In en, this message translates to:
  /// **'Reads the screen, taps, scrolls and types in your apps, only while a task you started is running.'**
  String get phoneIntro;

  /// No description provided for @phoneIntroModel.
  ///
  /// In en, this message translates to:
  /// **'Your model gets the text on the screen of apps you allow, and pictures if you turn that on. With an online model, this leaves your phone.'**
  String get phoneIntroModel;

  /// No description provided for @phoneIntroAsk.
  ///
  /// In en, this message translates to:
  /// **'Asks before it uses a new app, and before it sends, posts, calls or deletes.'**
  String get phoneIntroAsk;

  /// No description provided for @phoneIntroNever.
  ///
  /// In en, this message translates to:
  /// **'Never opens Settings, bank, payment or password apps. Never types passwords or pays.'**
  String get phoneIntroNever;

  /// No description provided for @phoneHero.
  ///
  /// In en, this message translates to:
  /// **'What should I do?'**
  String get phoneHero;

  /// No description provided for @phoneTapToTalk.
  ///
  /// In en, this message translates to:
  /// **'Tap to talk'**
  String get phoneTapToTalk;

  /// No description provided for @phoneListening.
  ///
  /// In en, this message translates to:
  /// **'Listening'**
  String get phoneListening;

  /// No description provided for @phoneExamples.
  ///
  /// In en, this message translates to:
  /// **'Try one'**
  String get phoneExamples;

  /// No description provided for @phoneExampleMusic.
  ///
  /// In en, this message translates to:
  /// **'Play relaxing music on YouTube'**
  String get phoneExampleMusic;

  /// No description provided for @phoneExampleMaps.
  ///
  /// In en, this message translates to:
  /// **'Find a bakery near me in Maps'**
  String get phoneExampleMaps;

  /// No description provided for @phoneOptions.
  ///
  /// In en, this message translates to:
  /// **'Options'**
  String get phoneOptions;

  /// No description provided for @phoneSlow.
  ///
  /// In en, this message translates to:
  /// **'Slower steps'**
  String get phoneSlow;

  /// No description provided for @phoneAloud.
  ///
  /// In en, this message translates to:
  /// **'Read steps aloud'**
  String get phoneAloud;

  /// No description provided for @phoneAnswer.
  ///
  /// In en, this message translates to:
  /// **'Answer'**
  String get phoneAnswer;

  /// No description provided for @phoneIntroTitle.
  ///
  /// In en, this message translates to:
  /// **'Blorple can use your phone for you'**
  String get phoneIntroTitle;

  /// No description provided for @phoneIntroStop.
  ///
  /// In en, this message translates to:
  /// **'Tap Stop or touch the screen at any time. A model can make mistakes, so watch what it does.'**
  String get phoneIntroStop;

  /// No description provided for @phoneSwitchTitle.
  ///
  /// In en, this message translates to:
  /// **'One switch left'**
  String get phoneSwitchTitle;

  /// No description provided for @phoneSwitchStep1.
  ///
  /// In en, this message translates to:
  /// **'Open Android settings with the button below.'**
  String get phoneSwitchStep1;

  /// No description provided for @phoneSwitchStep2.
  ///
  /// In en, this message translates to:
  /// **'Choose {name} and switch it on.'**
  String phoneSwitchStep2(String name);

  /// No description provided for @phoneSwitchStep3.
  ///
  /// In en, this message translates to:
  /// **'Come back here.'**
  String get phoneSwitchStep3;

  /// No description provided for @phoneGreyedHelp.
  ///
  /// In en, this message translates to:
  /// **'Android holds this switch back for apps from outside a store. On the next page, tap the three dots at the top, then Allow restricted settings.'**
  String get phoneGreyedHelp;

  /// No description provided for @phoneTurnOffConfirm.
  ///
  /// In en, this message translates to:
  /// **'This also turns the switch in Android settings off. To use phone control again, you turn it on there.'**
  String get phoneTurnOffConfirm;

  /// No description provided for @phoneTurnOn.
  ///
  /// In en, this message translates to:
  /// **'Turn on'**
  String get phoneTurnOn;

  /// No description provided for @phoneTurnOff.
  ///
  /// In en, this message translates to:
  /// **'Turn off phone control'**
  String get phoneTurnOff;

  /// No description provided for @phoneNotNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get phoneNotNow;

  /// No description provided for @phoneOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Open Android settings'**
  String get phoneOpenSettings;

  /// No description provided for @phoneGreyedOut.
  ///
  /// In en, this message translates to:
  /// **'Is the switch greyed out?'**
  String get phoneGreyedOut;

  /// No description provided for @phoneNoModel.
  ///
  /// In en, this message translates to:
  /// **'Add a model in Blorple first.'**
  String get phoneNoModel;

  /// No description provided for @phoneModel.
  ///
  /// In en, this message translates to:
  /// **'Model'**
  String get phoneModel;

  /// No description provided for @phoneImages.
  ///
  /// In en, this message translates to:
  /// **'Send screenshots'**
  String get phoneImages;

  /// No description provided for @phoneApps.
  ///
  /// In en, this message translates to:
  /// **'Apps'**
  String get phoneApps;

  /// No description provided for @phoneAppAllowed.
  ///
  /// In en, this message translates to:
  /// **'Allowed'**
  String get phoneAppAllowed;

  /// No description provided for @phoneAppNever.
  ///
  /// In en, this message translates to:
  /// **'Never'**
  String get phoneAppNever;

  /// No description provided for @phoneAppAsk.
  ///
  /// In en, this message translates to:
  /// **'Ask'**
  String get phoneAppAsk;

  /// No description provided for @phoneTask.
  ///
  /// In en, this message translates to:
  /// **'Task'**
  String get phoneTask;

  /// No description provided for @phoneTaskHint.
  ///
  /// In en, this message translates to:
  /// **'Set a 10 minute timer'**
  String get phoneTaskHint;

  /// No description provided for @phoneStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get phoneStart;

  /// No description provided for @phoneStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get phoneStop;

  /// No description provided for @phoneStarting.
  ///
  /// In en, this message translates to:
  /// **'Starting'**
  String get phoneStarting;

  /// No description provided for @phoneTellHint.
  ///
  /// In en, this message translates to:
  /// **'New instruction'**
  String get phoneTellHint;

  /// No description provided for @phoneSend.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get phoneSend;

  /// No description provided for @phoneClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get phoneClose;

  /// No description provided for @phoneContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get phoneContinue;

  /// No description provided for @phoneOnce.
  ///
  /// In en, this message translates to:
  /// **'Only this time'**
  String get phoneOnce;

  /// No description provided for @phoneAlways.
  ///
  /// In en, this message translates to:
  /// **'Always allow'**
  String get phoneAlways;

  /// No description provided for @phoneAllow.
  ///
  /// In en, this message translates to:
  /// **'Allow'**
  String get phoneAllow;

  /// No description provided for @phoneNo.
  ///
  /// In en, this message translates to:
  /// **'Don\'t allow'**
  String get phoneNo;

  /// No description provided for @phoneAskApp.
  ///
  /// In en, this message translates to:
  /// **'Let Blorple use {app}?'**
  String phoneAskApp(String app);

  /// No description provided for @phoneAskTap.
  ///
  /// In en, this message translates to:
  /// **'Tap \"{button}\" in {app}?'**
  String phoneAskTap(String button, String app);

  /// No description provided for @phoneAskEnter.
  ///
  /// In en, this message translates to:
  /// **'Press Enter in {app}? This may send the text.'**
  String phoneAskEnter(String app);

  /// No description provided for @phoneUnnamedButton.
  ///
  /// In en, this message translates to:
  /// **'a button without a name'**
  String get phoneUnnamedButton;

  /// No description provided for @phoneYourTurn.
  ///
  /// In en, this message translates to:
  /// **'Your turn: do this step in {app} yourself, then tap Continue.'**
  String phoneYourTurn(String app);

  /// No description provided for @phonePaused.
  ///
  /// In en, this message translates to:
  /// **'Paused because you touched the screen.'**
  String get phonePaused;

  /// No description provided for @phoneStopped.
  ///
  /// In en, this message translates to:
  /// **'Stopped'**
  String get phoneStopped;

  /// No description provided for @phoneDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get phoneDone;

  /// No description provided for @phoneStuck.
  ///
  /// In en, this message translates to:
  /// **'Stopped: the same step kept failing.'**
  String get phoneStuck;

  /// No description provided for @phoneTooLong.
  ///
  /// In en, this message translates to:
  /// **'Stopped: the task took too long.'**
  String get phoneTooLong;

  /// No description provided for @phoneModelConfused.
  ///
  /// In en, this message translates to:
  /// **'This model could not follow the steps. Try a larger one.'**
  String get phoneModelConfused;

  /// No description provided for @phoneModelFailed.
  ///
  /// In en, this message translates to:
  /// **'The model did not answer. Check it in Blorple and try again.'**
  String get phoneModelFailed;

  /// No description provided for @linkGetTitle.
  ///
  /// In en, this message translates to:
  /// **'First, get Blorple'**
  String get linkGetTitle;

  /// No description provided for @linkGet.
  ///
  /// In en, this message translates to:
  /// **'Phone control uses the models you set up in Blorple.'**
  String get linkGet;

  /// No description provided for @linkGetButton.
  ///
  /// In en, this message translates to:
  /// **'Get Blorple'**
  String get linkGetButton;

  /// No description provided for @linkOldTitle.
  ///
  /// In en, this message translates to:
  /// **'Update Blorple'**
  String get linkOldTitle;

  /// No description provided for @linkOld.
  ///
  /// In en, this message translates to:
  /// **'Phone control needs a newer version of Blorple.'**
  String get linkOld;

  /// No description provided for @linkConnectTitle.
  ///
  /// In en, this message translates to:
  /// **'Connect to Blorple'**
  String get linkConnectTitle;

  /// No description provided for @linkConnect.
  ///
  /// In en, this message translates to:
  /// **'Blorple asks you once whether this app may use your models.'**
  String get linkConnect;

  /// No description provided for @linkConnectButton.
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get linkConnectButton;

  /// No description provided for @linkConnecting.
  ///
  /// In en, this message translates to:
  /// **'Connecting to Blorple'**
  String get linkConnecting;

  /// No description provided for @linkOpen.
  ///
  /// In en, this message translates to:
  /// **'Open Blorple'**
  String get linkOpen;

  /// No description provided for @updateTo.
  ///
  /// In en, this message translates to:
  /// **'Update to {version}'**
  String updateTo(String version);

  /// No description provided for @updateCheck.
  ///
  /// In en, this message translates to:
  /// **'Check for updates'**
  String get updateCheck;

  /// No description provided for @updateAllow.
  ///
  /// In en, this message translates to:
  /// **'Allow installs from this app, then come back and tap Update again.'**
  String get updateAllow;

  /// No description provided for @updateFailed.
  ///
  /// In en, this message translates to:
  /// **'The update did not work. Try again later.'**
  String get updateFailed;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>[
        'en',
        'es',
        'hi',
        'ja',
        'ko',
        'zh'
      ].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
    case 'hi':
      return AppLocalizationsHi();
    case 'ja':
      return AppLocalizationsJa();
    case 'ko':
      return AppLocalizationsKo();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
