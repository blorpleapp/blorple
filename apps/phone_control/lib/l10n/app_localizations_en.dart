// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get cancel => 'Cancel';

  @override
  String get phoneTitle => 'Phone control';

  @override
  String get phoneIntro =>
      'Reads the screen, taps, scrolls and types in your apps, only while a task you started is running.';

  @override
  String get phoneIntroModel =>
      'Your model gets the text on the screen of apps you allow, and pictures if you turn that on. With an online model, this leaves your phone.';

  @override
  String get phoneIntroAsk =>
      'Asks before it uses a new app, and before it sends, posts, calls or deletes.';

  @override
  String get phoneIntroNever =>
      'Never opens Settings, bank, payment or password apps. Never types passwords or pays.';

  @override
  String get phoneHero => 'What should I do?';

  @override
  String get phoneTapToTalk => 'Tap to talk';

  @override
  String get phoneListening => 'Listening';

  @override
  String get phoneExamples => 'Try one';

  @override
  String get phoneExampleMusic => 'Play relaxing music on YouTube';

  @override
  String get phoneExampleMaps => 'Find a bakery near me in Maps';

  @override
  String get phoneOptions => 'Options';

  @override
  String get phoneSlow => 'Slower steps';

  @override
  String get phoneAloud => 'Read steps aloud';

  @override
  String get phoneAnswer => 'Answer';

  @override
  String get phoneIntroTitle => 'Blorple can use your phone for you';

  @override
  String get phoneIntroStop =>
      'Tap Stop or touch the screen at any time. A model can make mistakes, so watch what it does.';

  @override
  String get phoneSwitchTitle => 'One switch left';

  @override
  String get phoneSwitchStep1 => 'Open Android settings with the button below.';

  @override
  String phoneSwitchStep2(String name) {
    return 'Choose $name and switch it on.';
  }

  @override
  String get phoneSwitchStep3 => 'Come back here.';

  @override
  String get phoneGreyedHelp =>
      'Android holds this switch back for apps from outside a store. On the next page, tap the three dots at the top, then Allow restricted settings.';

  @override
  String get phoneTurnOffConfirm =>
      'This also turns the switch in Android settings off. To use phone control again, you turn it on there.';

  @override
  String get phoneTurnOn => 'Turn on';

  @override
  String get phoneTurnOff => 'Turn off phone control';

  @override
  String get phoneNotNow => 'Not now';

  @override
  String get phoneOpenSettings => 'Open Android settings';

  @override
  String get phoneGreyedOut => 'Is the switch greyed out?';

  @override
  String get phoneNoModel => 'Add a model in Blorple first.';

  @override
  String get phoneModel => 'Model';

  @override
  String get phoneImages => 'Send screenshots';

  @override
  String get phoneApps => 'Apps';

  @override
  String get phoneAppAllowed => 'Allowed';

  @override
  String get phoneAppNever => 'Never';

  @override
  String get phoneAppAsk => 'Ask';

  @override
  String get phoneTask => 'Task';

  @override
  String get phoneTaskHint => 'Set a 10 minute timer';

  @override
  String get phoneStart => 'Start';

  @override
  String get phoneStop => 'Stop';

  @override
  String get phoneStarting => 'Starting';

  @override
  String get phoneTellHint => 'New instruction';

  @override
  String get phoneSend => 'Send';

  @override
  String get phoneClose => 'Close';

  @override
  String get phoneContinue => 'Continue';

  @override
  String get phoneOnce => 'Only this time';

  @override
  String get phoneAlways => 'Always allow';

  @override
  String get phoneAllow => 'Allow';

  @override
  String get phoneNo => 'Don\'t allow';

  @override
  String phoneAskApp(String app) {
    return 'Let Blorple use $app?';
  }

  @override
  String phoneAskTap(String button, String app) {
    return 'Tap \"$button\" in $app?';
  }

  @override
  String phoneAskEnter(String app) {
    return 'Press Enter in $app? This may send the text.';
  }

  @override
  String get phoneUnnamedButton => 'a button without a name';

  @override
  String phoneYourTurn(String app) {
    return 'Your turn: do this step in $app yourself, then tap Continue.';
  }

  @override
  String get phonePaused => 'Paused because you touched the screen.';

  @override
  String get phoneStopped => 'Stopped';

  @override
  String get phoneDone => 'Done';

  @override
  String get phoneStuck => 'Stopped: the same step kept failing.';

  @override
  String get phoneTooLong => 'Stopped: the task took too long.';

  @override
  String get phoneModelConfused =>
      'This model could not follow the steps. Try a larger one.';

  @override
  String get phoneModelFailed =>
      'The model did not answer. Check it in Blorple and try again.';

  @override
  String get linkGetTitle => 'First, get Blorple';

  @override
  String get linkGet => 'Phone control uses the models you set up in Blorple.';

  @override
  String get linkGetButton => 'Get Blorple';

  @override
  String get linkOldTitle => 'Update Blorple';

  @override
  String get linkOld => 'Phone control needs a newer version of Blorple.';

  @override
  String get linkConnectTitle => 'Connect to Blorple';

  @override
  String get linkConnect =>
      'Blorple asks you once whether this app may use your models.';

  @override
  String get linkConnectButton => 'Connect';

  @override
  String get linkConnecting => 'Connecting to Blorple';

  @override
  String get linkOpen => 'Open Blorple';

  @override
  String updateTo(String version) {
    return 'Update to $version';
  }

  @override
  String get updateCheck => 'Check for updates';

  @override
  String get updateAllow =>
      'Allow installs from this app, then come back and tap Update again.';

  @override
  String get updateFailed => 'The update did not work. Try again later.';
}
