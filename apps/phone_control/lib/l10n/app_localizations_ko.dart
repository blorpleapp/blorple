// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Korean (`ko`).
class AppLocalizationsKo extends AppLocalizations {
  AppLocalizationsKo([String locale = 'ko']) : super(locale);

  @override
  String get cancel => '취소';

  @override
  String get phoneTitle => '휴대전화 제어';

  @override
  String get phoneIntro =>
      '화면을 읽고 앱에서 탭하고 스크롤하고 입력합니다. 사용자가 시작한 작업이 실행되는 동안에만 작동합니다.';

  @override
  String get phoneIntroModel =>
      '모델은 허용한 앱의 화면 텍스트를 받으며, 켜 두면 이미지도 받습니다. 온라인 모델을 쓰면 이 내용이 휴대전화 밖으로 나갑니다.';

  @override
  String get phoneIntroAsk => '새 앱을 사용하기 전과 보내기, 게시, 통화, 삭제 전에 물어봅니다.';

  @override
  String get phoneIntroNever =>
      '설정, 은행, 결제, 비밀번호 앱은 열지 않습니다. 비밀번호 입력이나 결제도 하지 않습니다.';

  @override
  String get phoneHero => '무엇을 할까요?';

  @override
  String get phoneTapToTalk => '탭하여 말하기';

  @override
  String get phoneListening => '듣는 중';

  @override
  String get phoneExamples => '사용해 보기';

  @override
  String get phoneExampleMusic => 'YouTube에서 편안한 음악 틀어 줘';

  @override
  String get phoneExampleMaps => '지도에서 가까운 빵집 찾아 줘';

  @override
  String get phoneOptions => '옵션';

  @override
  String get phoneSlow => '천천히 진행';

  @override
  String get phoneAloud => '단계 소리 내어 읽기';

  @override
  String get phoneAnswer => '답하기';

  @override
  String get phoneIntroTitle => 'Blorple이 휴대전화를 대신 사용합니다';

  @override
  String get phoneIntroStop =>
      '언제든지 중지를 탭하거나 화면을 터치하세요. 모델은 실수할 수 있으니 동작을 지켜봐 주세요.';

  @override
  String get phoneSwitchTitle => '스위치 하나만 남았습니다';

  @override
  String get phoneSwitchStep1 => '아래 버튼으로 Android 설정을 여세요.';

  @override
  String phoneSwitchStep2(String name) {
    return '$name을(를) 선택하고 켜세요.';
  }

  @override
  String get phoneSwitchStep3 => '여기로 돌아오세요.';

  @override
  String get phoneGreyedHelp =>
      '스토어 밖에서 설치한 앱은 Android가 이 스위치를 막아 둡니다. 다음 페이지에서 위쪽의 점 세 개를 탭한 뒤 제한된 설정 허용을 탭하세요.';

  @override
  String get phoneTurnOffConfirm =>
      'Android 설정의 스위치도 꺼집니다. 다시 사용하려면 그곳에서 켜야 합니다.';

  @override
  String get phoneTurnOn => '켜기';

  @override
  String get phoneTurnOff => '휴대전화 제어 끄기';

  @override
  String get phoneNotNow => '나중에';

  @override
  String get phoneOpenSettings => 'Android 설정 열기';

  @override
  String get phoneGreyedOut => '스위치가 회색인가요?';

  @override
  String get phoneNoModel => '먼저 Blorple에서 모델을 추가하세요.';

  @override
  String get phoneModel => '모델';

  @override
  String get phoneImages => '스크린샷 보내기';

  @override
  String get phoneApps => '앱';

  @override
  String get phoneAppAllowed => '허용';

  @override
  String get phoneAppNever => '사용 안 함';

  @override
  String get phoneAppAsk => '묻기';

  @override
  String get phoneTask => '작업';

  @override
  String get phoneTaskHint => '10분 타이머 맞춰 줘';

  @override
  String get phoneStart => '시작';

  @override
  String get phoneStop => '중지';

  @override
  String get phoneStarting => '시작하는 중';

  @override
  String get phoneTellHint => '새 지시';

  @override
  String get phoneSend => '보내기';

  @override
  String get phoneClose => '닫기';

  @override
  String get phoneContinue => '계속';

  @override
  String get phoneOnce => '이번만';

  @override
  String get phoneAlways => '항상 허용';

  @override
  String get phoneAllow => '허용';

  @override
  String get phoneNo => '허용 안 함';

  @override
  String phoneAskApp(String app) {
    return 'Blorple이 $app 앱을 사용하도록 허용할까요?';
  }

  @override
  String phoneAskTap(String button, String app) {
    return '$app에서 \"$button\" 버튼을 탭할까요?';
  }

  @override
  String phoneAskEnter(String app) {
    return '$app에서 Enter를 누를까요? 텍스트가 전송될 수 있습니다.';
  }

  @override
  String get phoneUnnamedButton => '이름 없는 버튼';

  @override
  String phoneYourTurn(String app) {
    return '직접 할 차례입니다. $app에서 이 단계를 마친 뒤 계속을 탭하세요.';
  }

  @override
  String get phonePaused => '화면을 터치하여 일시중지했습니다.';

  @override
  String get phoneStopped => '중지됨';

  @override
  String get phoneDone => '완료';

  @override
  String get phoneStuck => '중지됨: 같은 단계가 계속 실패했습니다.';

  @override
  String get phoneTooLong => '중지됨: 작업이 너무 오래 걸렸습니다.';

  @override
  String get phoneModelConfused => '이 모델은 단계를 따르지 못했습니다. 더 큰 모델을 사용해 보세요.';

  @override
  String get phoneModelFailed => '모델이 응답하지 않았습니다. Blorple에서 확인한 뒤 다시 시도하세요.';

  @override
  String get linkGetTitle => '먼저 Blorple을 설치하세요';

  @override
  String get linkGet => '휴대전화 제어는 Blorple에서 설정한 모델을 사용합니다.';

  @override
  String get linkGetButton => 'Blorple 받기';

  @override
  String get linkOldTitle => 'Blorple을 업데이트하세요';

  @override
  String get linkOld => '휴대전화 제어에는 더 새로운 버전의 Blorple이 필요합니다.';

  @override
  String get linkConnectTitle => 'Blorple에 연결';

  @override
  String get linkConnect => '이 앱이 모델을 사용해도 되는지 Blorple이 한 번 물어봅니다.';

  @override
  String get linkConnectButton => '연결';

  @override
  String get linkConnecting => 'Blorple에 연결 중';

  @override
  String get linkOpen => 'Blorple 열기';

  @override
  String updateTo(String version) {
    return '$version(으)로 업데이트';
  }

  @override
  String get updateCheck => '업데이트 확인';

  @override
  String get updateAllow => '이 앱에서 설치를 허용한 뒤 돌아와 업데이트를 다시 탭하세요.';

  @override
  String get updateFailed => '업데이트하지 못했습니다. 나중에 다시 시도하세요.';
}
