// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Japanese (`ja`).
class AppLocalizationsJa extends AppLocalizations {
  AppLocalizationsJa([String locale = 'ja']) : super(locale);

  @override
  String get cancel => 'キャンセル';

  @override
  String get phoneTitle => 'スマホ操作';

  @override
  String get phoneIntro => '画面を読み取り、アプリでタップ、スクロール、入力をします。あなたが始めたタスクの実行中だけ動きます。';

  @override
  String get phoneIntroModel =>
      'モデルには、許可したアプリの画面の文字が送られ、オンにした場合は画像も送られます。オンラインのモデルでは、この内容がスマートフォンの外に出ます。';

  @override
  String get phoneIntroAsk => '新しいアプリを使う前と、送信、投稿、発信、削除の前に確認します。';

  @override
  String get phoneIntroNever => '設定、銀行、決済、パスワードのアプリは開きません。パスワードの入力や支払いもしません。';

  @override
  String get phoneHero => '何をしましょうか？';

  @override
  String get phoneTapToTalk => 'タップして話す';

  @override
  String get phoneListening => '聞いています';

  @override
  String get phoneExamples => '試してみる';

  @override
  String get phoneExampleMusic => 'YouTube でリラックスできる音楽を流して';

  @override
  String get phoneExampleMaps => 'マップで近くのパン屋を探して';

  @override
  String get phoneOptions => 'オプション';

  @override
  String get phoneSlow => 'ゆっくり操作する';

  @override
  String get phoneAloud => '操作を読み上げる';

  @override
  String get phoneAnswer => '答える';

  @override
  String get phoneIntroTitle => 'Blorple がスマホを代わりに操作します';

  @override
  String get phoneIntroStop =>
      'いつでも「停止」をタップするか、画面に触れてください。モデルは間違えることがあるため、動作を見守ってください。';

  @override
  String get phoneSwitchTitle => 'あと1つのスイッチです';

  @override
  String get phoneSwitchStep1 => '下のボタンで Android の設定を開きます。';

  @override
  String phoneSwitchStep2(String name) {
    return '「$name」を選んでオンにします。';
  }

  @override
  String get phoneSwitchStep3 => 'この画面に戻ります。';

  @override
  String get phoneGreyedHelp =>
      'ストア以外から入れたアプリでは、Android がこのスイッチを止めています。次のページで上部の3つの点をタップし、「制限付き設定を許可」を選んでください。';

  @override
  String get phoneTurnOffConfirm =>
      'Android の設定のスイッチもオフになります。もう一度使うには、そこでオンにします。';

  @override
  String get phoneTurnOn => 'オンにする';

  @override
  String get phoneTurnOff => 'スマホ操作をオフにする';

  @override
  String get phoneNotNow => '後で';

  @override
  String get phoneOpenSettings => 'Android の設定を開く';

  @override
  String get phoneGreyedOut => 'スイッチがグレーですか？';

  @override
  String get phoneNoModel => '先に Blorple でモデルを追加してください。';

  @override
  String get phoneModel => 'モデル';

  @override
  String get phoneImages => 'スクリーンショットを送る';

  @override
  String get phoneApps => 'アプリ';

  @override
  String get phoneAppAllowed => '許可';

  @override
  String get phoneAppNever => '使わない';

  @override
  String get phoneAppAsk => '確認する';

  @override
  String get phoneTask => 'タスク';

  @override
  String get phoneTaskHint => '10分のタイマーをセットして';

  @override
  String get phoneStart => '開始';

  @override
  String get phoneStop => '停止';

  @override
  String get phoneStarting => '開始しています';

  @override
  String get phoneTellHint => '新しい指示';

  @override
  String get phoneSend => '送信';

  @override
  String get phoneClose => '閉じる';

  @override
  String get phoneContinue => '続ける';

  @override
  String get phoneOnce => '今回だけ';

  @override
  String get phoneAlways => '常に許可';

  @override
  String get phoneAllow => '許可';

  @override
  String get phoneNo => '許可しない';

  @override
  String phoneAskApp(String app) {
    return 'Blorple に $app の使用を許可しますか？';
  }

  @override
  String phoneAskTap(String button, String app) {
    return '$app で「$button」をタップしますか？';
  }

  @override
  String phoneAskEnter(String app) {
    return '$app で Enter を押しますか？文字が送信されることがあります。';
  }

  @override
  String get phoneUnnamedButton => '名前のないボタン';

  @override
  String phoneYourTurn(String app) {
    return 'あなたの番です。$app でこの操作を行い、「続ける」をタップしてください。';
  }

  @override
  String get phonePaused => '画面に触れたため一時停止しました。';

  @override
  String get phoneStopped => '停止しました';

  @override
  String get phoneDone => '完了';

  @override
  String get phoneStuck => '停止しました：同じ操作が何度も失敗しました。';

  @override
  String get phoneTooLong => '停止しました：時間がかかりすぎました。';

  @override
  String get phoneModelConfused => 'このモデルは手順に従えませんでした。より大きなモデルを試してください。';

  @override
  String get phoneModelFailed => 'モデルが応答しませんでした。Blorple で確認してからもう一度お試しください。';

  @override
  String get linkGetTitle => 'まず Blorple を入れてください';

  @override
  String get linkGet => 'スマホ操作は、Blorple で設定したモデルを使います。';

  @override
  String get linkGetButton => 'Blorple を入手';

  @override
  String get linkOldTitle => 'Blorple を更新してください';

  @override
  String get linkOld => 'スマホ操作には、より新しい Blorple が必要です。';

  @override
  String get linkConnectTitle => 'Blorple に接続';

  @override
  String get linkConnect => 'このアプリがモデルを使ってよいか、Blorple が一度だけ確認します。';

  @override
  String get linkConnectButton => '接続';

  @override
  String get linkConnecting => 'Blorple に接続中';

  @override
  String get linkOpen => 'Blorple を開く';

  @override
  String updateTo(String version) {
    return '$version に更新';
  }

  @override
  String get updateCheck => '更新を確認';

  @override
  String get updateAllow => 'このアプリからのインストールを許可し、戻ってもう一度「更新」をタップしてください。';

  @override
  String get updateFailed => '更新できませんでした。後でもう一度お試しください。';
}
