// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get cancel => '取消';

  @override
  String get phoneTitle => '手机控制';

  @override
  String get phoneIntro => '读取屏幕，并在你的应用中点按、滚动和输入，只在你启动的任务运行期间进行。';

  @override
  String get phoneIntroModel =>
      '你的模型会收到你允许的应用屏幕上的文字；如果你开启截图，还会收到图片。使用在线模型时，这些内容会离开你的手机。';

  @override
  String get phoneIntroAsk => '使用新应用之前，以及发送、发布、拨打或删除之前，都会询问你。';

  @override
  String get phoneIntroNever => '绝不打开设置、银行、支付或密码应用，也绝不输入密码或付款。电话应用在你允许之前不会打开。';

  @override
  String get phoneHero => '要我做什么？';

  @override
  String get phoneTapToTalk => '点按说话';

  @override
  String get phoneListening => '正在聆听';

  @override
  String get phoneExamples => '试一试';

  @override
  String get phoneExampleMusic => '在 YouTube 上播放轻松的音乐';

  @override
  String get phoneExampleMaps => '在地图中查找附近的面包店';

  @override
  String get phoneOptions => '选项';

  @override
  String get phoneSlow => '放慢步骤';

  @override
  String get phoneAloud => '朗读步骤';

  @override
  String get phoneAnswer => '回答';

  @override
  String get phoneIntroTitle => 'Blorple 可以替你操作手机';

  @override
  String get phoneIntroStop =>
      '它工作时，你的触摸不会传到应用。点按暂停可接管，点按叉号可停止。模型可能会出错，请留意它的操作。';

  @override
  String get phoneSwitchTitle => '还差一个开关';

  @override
  String get phoneSwitchStep1 => '用下面的按钮打开 Android 设置。';

  @override
  String phoneSwitchStep2(String name) {
    return '选择“$name”并打开开关。';
  }

  @override
  String get phoneSwitchStep3 => '返回这里。';

  @override
  String get phoneGreyedHelp =>
      '对于非商店来源的应用，Android 会锁定此开关。在下一页点按顶部的三个点，然后点按“允许受限制的设置”。';

  @override
  String get phoneTurnOffConfirm => '这也会关闭 Android 设置中的开关。要再次使用手机控制，需要在那里重新打开。';

  @override
  String get phoneTurnOn => '开启';

  @override
  String get phoneTurnOff => '关闭手机控制';

  @override
  String get phoneNotNow => '暂不';

  @override
  String get phoneOpenSettings => '打开 Android 设置';

  @override
  String get phoneGreyedOut => '开关是灰色的？';

  @override
  String get phoneNoModel => '请先在 Blorple 中添加模型。';

  @override
  String get phoneModel => '模型';

  @override
  String get phoneImages => '发送截图';

  @override
  String get phoneApps => '应用';

  @override
  String get phoneAppAllowed => '允许';

  @override
  String get phoneAppNever => '从不';

  @override
  String get phoneAppAsk => '询问';

  @override
  String get phoneTask => '任务';

  @override
  String get phoneTaskHint => '设置一个 10 分钟的计时器';

  @override
  String get phoneStart => '开始';

  @override
  String get phoneStop => '停止';

  @override
  String get phoneNotReady => '请先打开手机控制应用并连接 Blorple。';

  @override
  String get phoneStarting => '正在开始';

  @override
  String get phoneTellHint => '新的指示';

  @override
  String get phoneSend => '发送';

  @override
  String get phoneClose => '关闭';

  @override
  String get phoneContinue => '继续';

  @override
  String get phoneOnce => '仅此一次';

  @override
  String get phoneAlways => '始终允许';

  @override
  String get phoneAllow => '允许';

  @override
  String get phoneNo => '不允许';

  @override
  String phoneAskApp(String app) {
    return '允许 Blorple 使用 $app 吗？';
  }

  @override
  String phoneAskTap(String button, String app) {
    return '要在 $app 中点按“$button”吗？';
  }

  @override
  String phoneAskEnter(String app) {
    return '要在 $app 中按回车键吗？这可能会发送文字。';
  }

  @override
  String get phoneUnnamedButton => '没有名称的按钮';

  @override
  String phoneYourTurn(String app) {
    return '轮到你了：请自己在 $app 中完成这一步，然后点按“继续”。';
  }

  @override
  String get phonePaused => '已暂停，手机交给你了。点按播放即可交还。';

  @override
  String get phonePause => '暂停';

  @override
  String get phoneStopped => '已停止';

  @override
  String get phoneDone => '完成';

  @override
  String get phoneStuck => '已停止：同一步骤一直失败。';

  @override
  String get phoneTooLong => '已停止：任务用时过长。';

  @override
  String get phoneModelConfused => '此模型无法按步骤操作。请试试更大的模型。';

  @override
  String get phoneModelFailed => '模型没有回答。请在 Blorple 中检查后重试。';

  @override
  String get linkGetTitle => '请先安装 Blorple';

  @override
  String get linkGet => '手机控制使用你在 Blorple 中设置的模型。';

  @override
  String get linkGetButton => '获取 Blorple';

  @override
  String get linkOldTitle => '请更新 Blorple';

  @override
  String get linkOld => '手机控制需要更新版本的 Blorple。';

  @override
  String get linkConnectTitle => '连接 Blorple';

  @override
  String get linkConnect => 'Blorple 会询问你一次，是否允许此应用使用你的模型。';

  @override
  String get linkConnectButton => '连接';

  @override
  String get linkConnecting => '正在连接 Blorple';

  @override
  String get linkOpen => '打开 Blorple';

  @override
  String updateTo(String version) {
    return '更新到 $version';
  }

  @override
  String get updateCheck => '检查更新';

  @override
  String get updateAllow => '请允许此应用安装应用，然后返回并再次点按“更新”。';

  @override
  String get updateFailed => '更新没有成功。请稍后重试。';

  @override
  String get wakeTitle => '唤醒词';

  @override
  String get wakeSetUp => '设置唤醒词';

  @override
  String get wakeName => '你想怎么称呼它？';

  @override
  String wakeSay(String words) {
    return '请说“$words”';
  }

  @override
  String get wakeQuiet => '没听到，请再说一次。';

  @override
  String get wakeShort => '太短了。请用两个词，例如“你好 Blorple”。';

  @override
  String get wakeDifferent => '听起来不一样，请再说一次。';

  @override
  String get wakeBusy => '其他应用正在使用麦克风。';

  @override
  String wakeDone(String words) {
    return '试试在房间另一头说“$words”。';
  }

  @override
  String get wakeLocked => '锁屏时回应';

  @override
  String get wakeEase => '反应';

  @override
  String get wakeCareful => '谨慎';

  @override
  String get wakeNormal => '标准';

  @override
  String get wakeEasily => '灵敏';

  @override
  String get wakeTeach => '重新学习';

  @override
  String get wakeAbout =>
      '它会一直聆听，但只在这部手机上处理，也不保存录音。Android 会显示麦克风标志，并消耗一些电量。声音与你相似的人也可能唤醒它。';

  @override
  String get wakeAllow => '请先允许此应用使用麦克风。';

  @override
  String get wakeFinish => '完成';
}
