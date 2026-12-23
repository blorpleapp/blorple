// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Korean (`ko`).
class AppLocalizationsKo extends AppLocalizations {
  AppLocalizationsKo([String locale = 'ko']) : super(locale);

  @override
  String get appTitle => 'Blorple';

  @override
  String get chatSettings => '대화 설정';

  @override
  String get enableTools => '네이티브 에이전트 도구';

  @override
  String get enableRag => '지식 베이스 (RAG)';

  @override
  String get temperature => '온도';

  @override
  String get topP => '탑P';

  @override
  String get systemPrompt => '시스템 프롬프트';

  @override
  String get applyChanges => '변경 적용';

  @override
  String get cancel => '취소';

  @override
  String get deleteMessage => '메시지 삭제';

  @override
  String get clearChat => '대화 비우기';

  @override
  String get settings => '설정';

  @override
  String get benchmarks => '벤치마크';

  @override
  String get history => '기록';

  @override
  String get chat => '채팅';

  @override
  String get language => '언어';

  @override
  String get languageSystemDefault => '기기 언어';

  @override
  String get languageUnreviewed => '아직 검토되지 않은 번역';

  @override
  String get languageCoverageNote =>
      '현재 앱의 일부만 번역되어 있습니다. 번역이 없는 부분은 영어로 표시됩니다.';

  @override
  String get modelSetupTitle => '첫 모델 받기';

  @override
  String get chatInputAttachImageTitle => '이미지 첨부';

  @override
  String get chatInputCamera => '카메라';

  @override
  String get chatInputGallery => '갤러리';

  @override
  String get chatInputFileTooLarge => '파일이 너무 큽니다. 200KB 이하로 첨부해 주세요.';

  @override
  String chatInputMessageTooLong(int maxLength) {
    return '메시지가 너무 깁니다. $maxLength자 이하로 입력해 주세요.';
  }

  @override
  String get chatInputNoImageCapability => '선택한 모델은 이미지 입력 기능이 확인되지 않았습니다.';

  @override
  String get chatInputOllamaNotConnectedTitle => 'Ollama 연결 안 됨';

  @override
  String get chatInputOllamaNotConnectedBody =>
      'Ollama가 실행 중이고 연결되어 있는지 확인하세요. 설정을 확인한 후 다시 시도해 주세요.';

  @override
  String get chatInputSetupGuide => '설정 가이드';

  @override
  String get chatInputCannotEnhance => '프롬프트를 개선할 수 없습니다: Ollama 연결 안 됨';

  @override
  String get chatInputSelectEnhancer => '먼저 설정에서 프롬프트 개선 모델을 선택하세요.';

  @override
  String get chatInputPromptEnhanced => '프롬프트가 개선되었습니다!';

  @override
  String get chatInputEnhancementFailed => '개선에 실패했습니다. 선택한 모델과 실행 환경을 확인하세요.';

  @override
  String get chatInputTavilyKeyTitle => 'Tavily API 키가 필요합니다';

  @override
  String get chatInputTavilyKeyBody =>
      '웹 검색에는 Tavily API 키가 필요합니다. 설정에서 키를 등록해 주세요.';

  @override
  String get chatInputWebSearchUnavailableTitle => '웹 검색을 사용할 수 없음';

  @override
  String get chatInputWebSearchUnavailableBody =>
      '모든 웹 검색 제공자가 꺼져 있습니다. 설정 › 웹 검색에서 무료 제공자를 켜거나 키를 추가하세요.';

  @override
  String get chatInputAddImage => '이미지 추가';

  @override
  String get chatInputChooseImageSource => '카메라 또는 갤러리에서 이미지를 선택하세요';

  @override
  String get chatInputNoVisionSupport => '사용 불가: 선택한 모델은 시각 기능이 확인되지 않았습니다';

  @override
  String get chatInputAttachTextFile => '텍스트 파일 첨부';

  @override
  String get chatInputUsePromptTemplate => '프롬프트 템플릿 사용';

  @override
  String get chatInputEnhancePrompt => '프롬프트 개선';

  @override
  String get chatInputSelectEnhancerHint => '먼저 설정에서 개선 모델을 선택하세요';

  @override
  String get chatInputEditingMessage => '메시지 편집 중';

  @override
  String chatInputAttachedFile(String name) {
    return '첨부된 파일: $name';
  }

  @override
  String get chatInputHintEnhancing => '프롬프트를 개선하는 중...';

  @override
  String get chatInputHintMessage => 'Blorple에 메시지 보내기...';

  @override
  String get chatInputSelectPersona => '페르소나 선택';

  @override
  String chatInputActivePersona(String name) {
    return '활성 페르소나: $name';
  }

  @override
  String get chatInputMoreActions => '추가 메시지 작업';

  @override
  String get chatInputAddImageTitle => '이미지 추가';

  @override
  String get chatInputImageNotVerified => '이 모델은 이미지 입력이 확인되지 않았습니다';

  @override
  String get chatInputAttachFile => '파일 첨부';

  @override
  String get chatInputTemplates => '템플릿';

  @override
  String get chatInputListening => '듣는 중...';

  @override
  String get chatInputVoiceInput => '음성 입력';

  @override
  String get chatInputWebSearchEnabled => '웹 검색 켜짐';

  @override
  String get chatInputWebSearchDisabled => '웹 검색 꺼짐';

  @override
  String get chatInputStopGenerating => '생성 중지';

  @override
  String get chatInputSendShortcut => '전송 (Ctrl/⌘ + Enter)';

  @override
  String get chatInputAiLimitationsLabel => 'AI의 한계에 대해';

  @override
  String get chatInputAiLimitationsTitle => 'AI의 한계';

  @override
  String get chatInputAiLimitationsBody =>
      'Blorple는 호환 모델을 기기에서 실행하거나 설정한 엔드포인트를 사용할 수 있습니다. 모델은 실수를 하거나 사실을 지어낼 수 있으니 중요한 내용은 확인하세요.';

  @override
  String get chatInputGotIt => '알겠습니다';

  @override
  String get chatInputAiDisclaimer => 'AI는 실수를 할 수 있습니다. 중요한 정보는 확인하세요.';

  @override
  String get chatInputSelectAiPersona => 'AI 페르소나 선택';

  @override
  String get chatInputManage => '관리';

  @override
  String get chatMenuMoreOptions => '추가 옵션';

  @override
  String get chatMenuVoice => '음성 대화';

  @override
  String get chatMenuChatSettings => '대화 설정';

  @override
  String get chatMenuMedia => '이 대화의 미디어';

  @override
  String get chatMenuAppSettings => '앱 설정';

  @override
  String get chatMenuUnload => '메모리에서 모델 언로드';

  @override
  String get chatBodyScrollToBottom => '맨 아래로 스크롤';

  @override
  String get chatBodyNoModelReady => '사용 가능한 모델 없음';

  @override
  String get chatBodyDisconnectedBody =>
      '기기용 모델을 다운로드하거나 Ollama 또는 OpenAI 호환 서버에 연결하세요.';

  @override
  String get chatBodyGetModel => '모델 가져오기';

  @override
  String get chatBodyConnectServer => '서버 연결';

  @override
  String get chatBodySetupGuide => '설정 가이드';

  @override
  String get chatBodyRemoteModel => '원격 모델';

  @override
  String chatBodyGreetingNamed(String name) {
    return '$name님, 안녕하세요! 어떤 이야기를 나눠볼까요?';
  }

  @override
  String get chatBodyGreeting => '안녕하세요! 어떤 이야기를 나눠볼까요?';

  @override
  String get chatBodyOnThisPhone => '이 기기에서';

  @override
  String get chatBodyYourServer => '내 서버';

  @override
  String get chatBodyLoadingModel => '*모델을 불러오는 중입니다. 잠시만 기다려 주세요...*';

  @override
  String get historySearchHint => '대화 검색...';

  @override
  String historySelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count개 선택됨',
      one: '$count개 선택됨',
    );
    return '$_temp0';
  }

  @override
  String get historyTitle => '대화 기록';

  @override
  String get historyCancelSelection => '선택 취소';

  @override
  String get historyTagSelected => '선택한 대화에 태그 지정';

  @override
  String get historyArchiveSelected => '선택한 대화 보관';

  @override
  String get historyExportSelected => '선택한 대화 내보내기';

  @override
  String get historyDeleteSelected => '선택한 대화 삭제';

  @override
  String get historySearchChats => '대화 검색';

  @override
  String get historyFilterChats => '대화 필터';

  @override
  String get historyArchivedChats => '보관된 대화';

  @override
  String get historyManageChats => '대화 관리';

  @override
  String get historyDeselectAll => '전체 선택 해제';

  @override
  String get historySelectAll => '전체 선택';

  @override
  String historyModelFilter(String model) {
    return '모델: $model';
  }

  @override
  String historyTagFilter(String tag) {
    return '태그: $tag';
  }

  @override
  String historyAfterFilter(String date) {
    return '이후: $date';
  }

  @override
  String get historyNoResultsTitle => '검색 결과가 없습니다';

  @override
  String get historyNoResultsSubtitle => '검색어나 필터를 조정해 보세요';

  @override
  String get historyNoChatTitle => '대화 기록이 없습니다';

  @override
  String get historyNoChatSubtitle => '새 대화를 시작해 보세요';

  @override
  String get historyStartNewChat => '새 대화 시작';

  @override
  String get historyNoActiveTitle => '진행 중인 대화가 없습니다';

  @override
  String get historyNoActiveSubtitle => '모든 대화가 보관되었습니다';

  @override
  String get historyViewArchived => '보관된 대화 보기';

  @override
  String get historyPinned => '고정됨';

  @override
  String get historyRecent => '최근';

  @override
  String get historyNewChat => '새 대화';

  @override
  String get historyFilterTitle => '대화 필터링';

  @override
  String get historyDateRange => '기간';

  @override
  String get historyAnytime => '전체 기간';

  @override
  String get historyLast7Days => '최근 7일';

  @override
  String get historyLast30Days => '최근 30일';

  @override
  String get historyModelLabel => '모델';

  @override
  String get historyAllModels => '모든 모델';

  @override
  String get historyTagLabel => '태그';

  @override
  String get historyAllTags => '모든 태그';

  @override
  String get historyApply => '적용';

  @override
  String get historyChatOptions => '대화 옵션';

  @override
  String get historyUnpinChat => '대화 고정 해제';

  @override
  String get historyPinChat => '대화 고정';

  @override
  String get historyChatUnpinned => '대화 고정이 해제되었습니다';

  @override
  String get historyChatPinned => '대화가 고정되었습니다';

  @override
  String get historyArchiveChat => '대화 보관';

  @override
  String get historyChatArchived => '대화가 보관되었습니다';

  @override
  String get historyManageTags => '태그 관리';

  @override
  String get historyRenameChat => '대화 이름 변경';

  @override
  String get historyDeleteChat => '대화 삭제';

  @override
  String get historyChatTitleLabel => '대화 제목';

  @override
  String get historySave => '저장';

  @override
  String get historyDeleteChatTitle => '대화를 삭제할까요?';

  @override
  String get historyDeleteChatBody => '이 대화는 영구적으로 삭제됩니다.';

  @override
  String get historyDelete => '삭제';

  @override
  String get historyChatDeleted => '대화가 삭제되었습니다!';

  @override
  String get historyDeleteSelectedTitle => '선택한 대화를 삭제할까요?';

  @override
  String historyDeleteSelectedBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count개의 대화를 삭제할까요? 되돌릴 수 없습니다.',
      one: '$count개의 대화를 삭제할까요? 되돌릴 수 없습니다.',
    );
    return '$_temp0';
  }

  @override
  String get historyDeleteAll => '전체 삭제';

  @override
  String get historyChatsDeleted => '대화가 삭제되었습니다!';

  @override
  String get historySelectedChatsArchived => '선택한 대화를 보관했습니다';

  @override
  String get historyTagSelectedTitle => '선택한 대화에 태그 지정';

  @override
  String get historyTagNameLabel => '태그 이름';

  @override
  String get historySuggestions => '추천 태그';

  @override
  String get historyRemoveTag => '태그 제거';

  @override
  String get historyAddTag => '태그 추가';

  @override
  String historyTagAdded(String tag) {
    return '대화에 $tag 태그를 추가했습니다';
  }

  @override
  String historyTagRemoved(String tag) {
    return '대화에서 $tag 태그를 제거했습니다';
  }

  @override
  String get historyOpenChat => '대화 열기';

  @override
  String get onboardingWelcomeTitle => 'Blorple에 오신 것을 환영합니다';

  @override
  String get onboardingWelcomeBody =>
      '네트워크 제어가 명확한 로컬 우선 어시스턴트입니다.\n\n이 기기에서 모델을 실행하거나 원하는 Ollama 또는 OpenAI 호환 서버에 연결하세요. 선택적 온라인 기능은 항상 사용자가 제어합니다.';

  @override
  String get onboardingSetupTitle => '설정 및 대화';

  @override
  String get onboardingSetupBody =>
      '확인된 기기용 모델을 선택하거나 신뢰하는 컴퓨터의 Ollama 서버에 연결하세요. Android/Termux 빌드는 실험적이며 Ollama에서 공식 지원하지 않습니다.\n\n다양한 모델, 시스템 프롬프트, 테마로 사용 환경을 꾸밀 수 있습니다.';

  @override
  String get onboardingPrivacyTitle => '개인정보 및 연결 제어';

  @override
  String get onboardingPrivacyBody =>
      '원하는 개인정보 보호 수준에 맞게 네트워크 권한을 설정하세요. 모든 설정은 나중에 변경할 수 있습니다.';

  @override
  String get onboardingAutoUpdateTitle => 'GitHub에서 자동으로 업데이트를 확인할까요?';

  @override
  String get onboardingAutoUpdateBody =>
      '새 릴리스를 확인하기 위해 api.github.com에 연결합니다. (기본값: 꺼짐)';

  @override
  String get onboardingOnlineModelsTitle => '온라인 모델 탐색을 허용할까요?';

  @override
  String get onboardingOnlineModelsBody =>
      '다운로드 가능한 GGUF 모델을 Hugging Face에서 검색할 수 있습니다.';

  @override
  String get onboardingStrictOfflineTitle => '엄격한 오프라인 모드 사용';

  @override
  String get onboardingStrictOfflineBody => '루프백 외의 모든 네트워크 호출을 앱 수준에서 차단합니다.';

  @override
  String get onboardingGetStarted => '시작하기';

  @override
  String get onboardingNext => '다음';

  @override
  String get setupTitle => '첫 모델 준비하기';

  @override
  String get setupIntro =>
      '모델이 바로 AI입니다. 이 기기에서 실행하거나 직접 관리하는 서버에 연결하세요. 언제든지 변경할 수 있습니다.';

  @override
  String get setupNoFitMessage =>
      '이 기기의 메모리와 저장 공간에 맞는 카탈로그 모델이 없습니다. 직접 만든 서버를 사용하거나 GGUF 파일을 가져올 수 있습니다.';

  @override
  String setupCatalogError(String error) {
    return '모델 카탈로그를 불러올 수 없습니다: $error';
  }

  @override
  String setupDownloadTitle(String name) {
    return '$name 다운로드할까요?';
  }

  @override
  String setupDownloadBody(int sizeMb, String license) {
    return 'Hugging Face에서 $sizeMb MB를 다운로드하여 공개된 크기와 SHA-256으로 검증한 뒤 이 기기에 안전하게 저장합니다. 데이터 요금제를 사용 중이라면 Wi-Fi를 이용하세요.\n\n라이선스: $license.';
  }

  @override
  String get setupLicenseNotSupplied => '카탈로그 정보에 없음';

  @override
  String get setupDiscoveryOffTitle => '모델 검색이 꺼져 있습니다';

  @override
  String get setupDiscoveryOffBody =>
      '엄격한 오프라인 모드 또는 온라인 모델 탐색 스위치가 켜져 있어 카탈로그에 연결하지 않습니다. 이전 단계로 돌아가 설정을 변경하거나, GGUF 파일을 가져오거나 아래에서 직접 서버를 사용하세요.';

  @override
  String get setupFindTitle => '이 기기에 맞는 모델 찾기';

  @override
  String get setupFindBody =>
      'Blorple가 사용 가능한 메모리와 저장 공간을 확인한 뒤 설치 가능한 모델을 표시합니다. 모델을 선택하면 Hugging Face에서 다운로드하며 개인 정보는 전송되지 않습니다.';

  @override
  String get setupFindModels => '모델 찾기';

  @override
  String get setupCheckingDevice => '기기와 카탈로그를 확인하는 중…';

  @override
  String get setupCouldNotLoad => '모델을 불러오지 못했습니다';

  @override
  String get setupUnknownError => '알 수 없는 오류입니다.';

  @override
  String get setupTryAgain => '다시 시도';

  @override
  String get setupHeadsUp => '참고';

  @override
  String setupDownloading(String name) {
    return '$name 다운로드 중';
  }

  @override
  String get setupModelGeneric => '모델';

  @override
  String get setupProgressStarting => '시작하는 중…';

  @override
  String setupProgress(
    String phase,
    String percent,
    String downloaded,
    String total,
  ) {
    return '$phase · $percent% · $downloaded/$total MB';
  }

  @override
  String get setupCancelDownload => '다운로드 취소';

  @override
  String setupInstalled(String name) {
    return '$name 사용 준비가 완료되었습니다';
  }

  @override
  String get setupModelFallbackTitle => '모델';

  @override
  String get setupInstalledBody =>
      '설치되어 기본 모델로 설정되었습니다. 시작하기를 누르면 채팅이 열립니다. 첫 응답은 모델을 불러오느라 시간이 걸릴 수 있습니다.';

  @override
  String get setupUnknown => '알 수 없음';

  @override
  String setupSizeMb(String sizeMb) {
    return '$sizeMb MB';
  }

  @override
  String setupSizeGb(String sizeGb) {
    return '$sizeGb GB';
  }

  @override
  String setupModelSubtitle(String size, String license, String badge) {
    return '$size · $license · $badge · 이 기기에서 로드 테스트되지 않음';
  }

  @override
  String setupDownloadModelTooltip(String name) {
    return '$name 다운로드';
  }

  @override
  String get setupOtherWays => '다른 시작 방법';

  @override
  String get setupOwnServerTitle => '내 Ollama 또는 호환 서버 사용';

  @override
  String get setupOwnServerSubtitle => '개인정보 및 네트워크에서 주소를 설정하세요';

  @override
  String get setupImportGguf => '기존 GGUF 파일 가져오기';

  @override
  String get setupDecideLater => '나중에 결정';

  @override
  String get setupDecideLaterSubtitle => '모델이 필요할 때 채팅에서 안내합니다';

  @override
  String setupDownloadFailed(String error) {
    return '다운로드가 완료되지 않았습니다: $error. 설치된 항목이 없습니다. 다시 시도하거나 다른 모델을 선택하세요.';
  }

  @override
  String get setupDownload => '다운로드';

  @override
  String setupDeviceSummary(
    String totalRam,
    String freeRam,
    String freeStorage,
  ) {
    return '이 기기: RAM $totalRam(여유 $freeRam), 저장 공간 $freeStorage 여유.';
  }

  @override
  String get setupPhaseDownloading => '다운로드 중';

  @override
  String get skillDetailsTitle => '스킬 세부정보';

  @override
  String get skillNotFound => '스킬을 찾을 수 없음';

  @override
  String get skillDescription => '설명';

  @override
  String get skillSource => '소스';

  @override
  String get skillActive => '활성 및 실행 중';

  @override
  String get skillDisabled => '비활성화 / 일시 중지';

  @override
  String get skillInstructions => '스킬 지침';

  @override
  String get cloudAgentEngineTitle => '코딩 엔진';

  @override
  String get cloudAgentLeavesPhone => '기기 외부로 전송';

  @override
  String get cloudAgentLocalTitle => '로컬 (온디바이스)';

  @override
  String get cloudAgentBridgeUpdateTitle => '브릿지를 v1.1.0+로 업데이트';

  @override
  String get cloudAgentEgressFilterTitle => '최선형 이그레스 필터';

  @override
  String get cloudAgentConsentConfirm => '이해했습니다';

  @override
  String get cloudAgentKeepLocal => '로컬만 유지';

  @override
  String get chatGptContinueButton => 'ChatGPT로 계속하기';

  @override
  String get chatGptUsingPlanBadge => 'ChatGPT 플랜 사용 중';

  @override
  String get chatGptManageUsage => '사용량 관리';

  @override
  String get chatGptSignOut => '로그아웃';

  @override
  String get backgroundTasksAgentCommands => '에이전트 명령';

  @override
  String get backgroundTasksStop => '중지';

  @override
  String get backgroundTasksStopTurn => '턴 중지';

  @override
  String get backgroundTasksStopTurnTitle => '에이전트 턴을 중지할까요?';

  @override
  String backgroundTasksStopTurnBody(String agent) {
    return '이 명령뿐만 아니라 $agent의 현재 턴이 중지됩니다.';
  }

  @override
  String get backgroundTasksManagedByClaude => '백그라운드 (Claude 관리)';

  @override
  String get backgroundTasksInterrupted => '중단됨';

  @override
  String get backgroundTasksUnknown => '상태 알 수 없음';

  @override
  String get backgroundTasksOpenInChat => '채팅에서 열기';

  @override
  String get backgroundTasksOutputTruncated => '출력의 마지막 512 KiB를 표시합니다.';

  @override
  String get bridgeStartButton => '브릿지 시작';

  @override
  String get bridgeStartCopied => '`blorple start` 복사됨';

  @override
  String get bridgeUpdateRunCommand => '브릿지 업데이트: `blorple update` 실행';

  @override
  String get bridgeUpdateUseSetup =>
      '브릿지 업데이트: 설치 명령을 실행하세요 (1.3.0 이전에는 `blorple update`가 없습니다)';

  @override
  String get bridgeUpdateCopyButton => '업데이트 복사';

  @override
  String get bridgeUpdateCopied => '업데이트 명령이 복사되었습니다';

  @override
  String get bridgeCommandsDocTitle => '브릿지 명령 (blorple)';

  @override
  String get liteModeTitle => '라이트 모드';

  @override
  String get liteSuggestionTitle => '라이트 모드 사용해 보기';

  @override
  String get liteSuggestionTurnOn => '켜기';

  @override
  String get liteSuggestionDismiss => '나중에';

  @override
  String liteOfferSmallestModel(String model) {
    return '설치된 로컬 모델이 없습니다. $model을(를) 받을까요?';
  }

  @override
  String get liteOfferDownloadAction => '받기';

  @override
  String get handoffSnapshotTitle => '스냅샷';

  @override
  String get handoffGoal => '목표';

  @override
  String get handoffConstraints => '제약 조건';

  @override
  String get handoffDecisions => '결정 사항';

  @override
  String get handoffProgress => '진행 상황';

  @override
  String get handoffOpenQuestions => '열린 질문';

  @override
  String get handoffSave => '저장';

  @override
  String get loadToolsWhenNeededTitle => '필요할 때만 도구 불러오기';

  @override
  String get mcpToolPinnedBadge => '고정됨';

  @override
  String contextToolTokensSaved(String tokens) {
    return '도구 토큰 $tokens개 절약';
  }

  @override
  String get projectsTitle => '프로젝트';

  @override
  String get projectNew => '새 프로젝트';

  @override
  String get projectEdit => '프로젝트 편집';

  @override
  String get projectDelete => '프로젝트 삭제';

  @override
  String get projectDeleteTitle => '프로젝트를 삭제할까요?';

  @override
  String get projectDeleteChats => '채팅 삭제';

  @override
  String get projectDeleteFiles => '파일 삭제';

  @override
  String get projectTabChats => '채팅';

  @override
  String get projectTabFiles => '파일';

  @override
  String get projectTabMemory => '메모리';

  @override
  String get projectNewChat => '프로젝트에서 새 채팅';

  @override
  String get projectMoveChat => '프로젝트로 이동';

  @override
  String get projectNoneOption => '프로젝트 없음';

  @override
  String get projectNameLabel => '프로젝트 이름';

  @override
  String get projectPersonaLabel => '페르소나';

  @override
  String get projectModelLabel => '기본 모델';

  @override
  String get projectNoDefault => '기본값';

  @override
  String get projectRerollAvatar => '아바타 다시 뽑기';

  @override
  String get projectAddFile => '파일 추가';

  @override
  String get projectAssignExistingFile => '파일 연결';

  @override
  String get projectRemoveFromProject => '프로젝트에서 제거';

  @override
  String get projectNoChats => '채팅 없음';

  @override
  String get projectNoFiles => '파일 없음';

  @override
  String get projectMemoryHint => '프로젝트 메모리…';

  @override
  String get projectSave => '저장';

  @override
  String get projectCreate => '만들기';

  @override
  String get automationsTitle => '자동화';

  @override
  String get automationNew => '새 자동화';

  @override
  String get automationEdit => '자동화 편집';

  @override
  String get automationDelete => '자동화 삭제';

  @override
  String get automationDeleteTitle => '자동화를 삭제할까요?';

  @override
  String get automationEmpty => '자동화 없음';

  @override
  String get automationNameLabel => '이름';

  @override
  String get automationSourceLabel => '소스';

  @override
  String get automationSourceUrl => 'URL';

  @override
  String get automationSourceRss => '피드';

  @override
  String get automationSourceProjectFiles => '프로젝트 파일';

  @override
  String get automationSourceNotes => '메모';

  @override
  String get automationUrlLabel => 'URL';

  @override
  String get automationAllNotes => '모든 메모';

  @override
  String get automationNoteLabel => '메모';

  @override
  String get automationPromptLabel => '지시사항';

  @override
  String get automationScheduleLabel => '일정';

  @override
  String get automationScheduleHourly => '1시간';

  @override
  String get automationScheduleSixHours => '6시간';

  @override
  String get automationScheduleDaily => '매일';

  @override
  String get automationWifiOnly => 'Wi-Fi만 사용';

  @override
  String get automationAutoRun => '앱 열릴 때 실행';

  @override
  String get automationCheckNow => '지금 확인';

  @override
  String get automationRunNow => '지금 실행';

  @override
  String get automationOpenChat => '채팅 열기';

  @override
  String get automationHistory => '기록';

  @override
  String get automationNoHistory => '확인 기록 없음';

  @override
  String automationStatusQueued(int count) {
    return '$count개 대기 중';
  }

  @override
  String get automationStatusUnchanged => '변경 없음';

  @override
  String get automationStatusBlocked => '오프라인';

  @override
  String get automationStatusError => '오류';

  @override
  String get automationStatusDone => '완료';

  @override
  String get errorLogTitle => '오류 로그';

  @override
  String get errorLogExport => '로그 내보내기';

  @override
  String get errorLogClearTooltip => '로그 지우기';

  @override
  String get errorLogClearTitle => '오류 로그를 지울까요?';

  @override
  String get errorLogClearDescription => '저장된 모든 진단 기록이 삭제됩니다.';

  @override
  String get errorLogClear => '지우기';

  @override
  String get errorLogCleared => '오류 로그를 지웠습니다';

  @override
  String get errorLogSeverity => '심각도';

  @override
  String get errorLogCategory => '카테고리';

  @override
  String get errorLogAllSeverities => '모든 심각도';

  @override
  String get errorLogAllCategories => '모든 카테고리';

  @override
  String get errorLogEmpty => '기록된 오류가 없습니다';

  @override
  String get errorLogEmptyHint => '확인이 필요한 문제가 있으면 여기에 진단 정보가 표시됩니다.';

  @override
  String get errorLogAll => '전체';

  @override
  String get errorLogTime => '시간';

  @override
  String get errorLogDetails => '세부 정보';

  @override
  String get errorLogSuggestedFix => '권장 해결 방법';

  @override
  String get errorLogStackTrace => '스택 추적';

  @override
  String get errorLogClose => '닫기';

  @override
  String get errorLogInfo => '정보';

  @override
  String get errorLogWarning => '경고';

  @override
  String get errorLogError => '오류';

  @override
  String get errorLogCritical => '심각';

  @override
  String get errorLogConnection => '연결';

  @override
  String get errorLogModelLoading => '모델 로드';

  @override
  String get errorLogInference => '추론';

  @override
  String get errorLogStorage => '저장 공간';

  @override
  String get errorLogNetwork => '네트워크';

  @override
  String get errorLogPermission => '권한';

  @override
  String get reportBugTitle => '버그 신고';

  @override
  String get reportBugPrompt => '무슨 문제가 있었나요?';

  @override
  String get reportBugOpenGithub => 'GitHub 이슈 열기';

  @override
  String get reportBugShareLog => '오류 로그와 함께 공유';

  @override
  String get cloudTitle => 'Supabase 백업';

  @override
  String get cloudQuestion => 'Supabase 프로젝트가 있나요?';

  @override
  String get cloudYesConnect => '네, 연결할게요';

  @override
  String get cloudCreateProject => '무료 프로젝트 만들기';

  @override
  String get cloudAutomatic => '자동';

  @override
  String get cloudByHand => '직접';

  @override
  String get cloudProjectUrl => '프로젝트 URL';

  @override
  String get cloudPublishableKey => '공개 키';

  @override
  String get cloudCopySql => 'SQL 복사';

  @override
  String get cloudSqlCopied => 'SQL을 복사했습니다';

  @override
  String get cloudOpenSqlEditor => 'SQL 편집기 열기';

  @override
  String get cloudAccessToken => '액세스 토큰';

  @override
  String get cloudTokenNote => '설정할 때 한 번만 쓰고 저장하지 않습니다.';

  @override
  String get cloudCreateToken => '토큰 만들기';

  @override
  String get cloudSkipConfirmation => '이메일 확인 건너뛰기';

  @override
  String get cloudConnect => '연결';

  @override
  String get cloudLogIn => '로그인';

  @override
  String get cloudSignUp => '가입';

  @override
  String get cloudEmail => '이메일';

  @override
  String get cloudPassword => '비밀번호';

  @override
  String get cloudOtherProject => '다른 프로젝트 사용';

  @override
  String get cloudChecking => '변경 사항 확인 중';

  @override
  String cloudRestoring(String what) {
    return '복원 중: $what';
  }

  @override
  String cloudBackingUp(String what) {
    return '백업 중: $what';
  }

  @override
  String get cloudNotYet => '아직 백업 안 됨';

  @override
  String cloudBackedUp(String when) {
    return '백업됨 $when';
  }

  @override
  String get cloudBringBack => '되돌리기';

  @override
  String get cloudDeleteToo => '백업에서도 삭제';

  @override
  String cloudFilesTooLarge(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '파일 $count개가 너무 커서 백업할 수 없습니다',
    );
    return '$_temp0';
  }

  @override
  String get cloudContinue => '계속';

  @override
  String get cloudBackUpNow => '지금 백업';

  @override
  String get cloudAutomaticBackup => '자동 백업';

  @override
  String get cloudUnlockKeys => '저장된 API 키 잠금 해제';

  @override
  String get cloudViewData => 'Supabase에서 데이터 보기';

  @override
  String get cloudSignOut => '로그아웃';

  @override
  String get cloudSignOutMessage =>
      '채팅은 이 휴대폰에 남습니다. Supabase 프로젝트도 저장되어 다시 로그인할 때 비밀번호만 있으면 됩니다.';

  @override
  String get cloudDisconnect => '프로젝트 연결 해제';

  @override
  String get cloudDisconnectMessage =>
      '이 휴대폰에서 프로젝트 정보를 지웁니다. 백업과 휴대폰의 모든 내용은 그대로 남습니다.';

  @override
  String get cloudCancel => '취소';

  @override
  String get cloudDelete => '삭제';

  @override
  String cloudMassDeleteTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '백업에서 $count개 항목을 삭제할까요?',
    );
    return '$_temp0';
  }

  @override
  String get cloudMassDeleteMessage => '이 휴대폰에는 이미 없습니다. 삭제하면 되돌릴 수 없습니다.';

  @override
  String get cloudOtherAccountTitle => '다른 계정';

  @override
  String get cloudOtherAccountMessage =>
      '이 휴대폰은 다른 계정에 백업되어 있었습니다. 계속하면 휴대폰의 모든 내용을 방금 사용한 계정에 추가합니다.';

  @override
  String get cloudUnlock => '잠금 해제';

  @override
  String get cloudOldPassword => '이전 비밀번호';

  @override
  String get cloudReplaceKeys => '새 키로 시작';

  @override
  String get cloudReplaceKeysMessage =>
      '이전 비밀번호로 백업에 저장한 API 키는 삭제됩니다. 이 휴대폰의 키는 다시 저장됩니다.';

  @override
  String get cloudStepChats => '채팅';

  @override
  String get cloudStepCode => 'Code 세션';

  @override
  String get cloudStepDocuments => '문서';

  @override
  String get cloudStepFiles => '파일';

  @override
  String get cloudStepSettings => '설정';

  @override
  String get cloudStepOther => '나머지';

  @override
  String get cloudErrorUrl => 'Supabase 프로젝트 주소가 아닙니다.';

  @override
  String get cloudErrorKey => '이 프로젝트의 키가 아닙니다. 공개 키를 사용하세요.';

  @override
  String get cloudErrorSecretKey =>
      '비밀 키입니다. 프로젝트 전체에 접근할 수 있어 Blorple은 받지 않습니다. 공개 키를 사용하세요.';

  @override
  String get cloudErrorUnreachable => 'Supabase 프로젝트가 응답하지 않습니다. 연결을 확인하세요.';

  @override
  String get cloudErrorBlocked => '엄격한 오프라인 모드가 막고 있습니다. 개인정보 및 네트워크에서 끄세요.';

  @override
  String get cloudErrorPaused =>
      'Supabase 프로젝트가 일시 중지되었습니다. Supabase 대시보드에서 다시 시작하세요.';

  @override
  String get cloudErrorSetup =>
      'Blorple 테이블이 없습니다. 프로젝트에서 SQL을 실행한 뒤 다시 시도하세요.';

  @override
  String get cloudErrorUpdate => '더 새로운 버전에서 만든 백업입니다. Blorple을 업데이트하세요.';

  @override
  String get cloudErrorToken =>
      'Supabase가 토큰을 거부했습니다. 이 프로젝트의 데이터베이스, 인증 설정, API 키 접근 권한이 필요합니다.';

  @override
  String get cloudErrorPassword => '이메일 또는 비밀번호가 틀렸습니다.';

  @override
  String get cloudErrorEmailTaken => '이미 가입된 이메일입니다. 로그인하세요.';

  @override
  String get cloudErrorEmail => '이메일 주소를 확인하세요.';

  @override
  String get cloudErrorConfirm =>
      '먼저 이메일을 확인한 뒤 로그인하세요. 건너뛰려면 프로젝트 인증 설정에서 “Confirm email”을 끄세요.';

  @override
  String get cloudErrorWeak => '더 긴 비밀번호를 사용하세요.';

  @override
  String get cloudErrorSignups => '프로젝트 인증 설정에서 가입이 꺼져 있습니다.';

  @override
  String get cloudErrorSession => '다시 로그인하세요.';

  @override
  String get cloudErrorFull => 'Supabase 프로젝트의 저장 공간이 부족합니다.';

  @override
  String get cloudErrorRate => 'Supabase가 바쁩니다. 곧 다시 시도합니다.';

  @override
  String get cloudErrorVault => '이 키는 이전 비밀번호로 잠겨 있습니다.';

  @override
  String get cloudErrorMassDelete =>
      '이 휴대폰에서 많은 항목이 사라졌습니다. 백업에서는 아직 아무것도 삭제하지 않았습니다.';

  @override
  String get cloudErrorServer =>
      'Supabase 프로젝트에 문제가 생겼습니다. 자세한 내용은 오류 로그와 Supabase에 있습니다.';

  @override
  String get showPassword => '표시';

  @override
  String get hidePassword => '숨기기';

  @override
  String get connectorsSheetTitle => '커넥터';

  @override
  String get connectorsAdd => '추가';

  @override
  String get connectorsOffline => '엄격한 오프라인이 켜져 있습니다.';

  @override
  String get connectorOther => '다른 MCP 서버';

  @override
  String get connectorSignIn => '로그인';

  @override
  String get connectorSignOut => '로그아웃';

  @override
  String get connectorConnect => '연결';

  @override
  String get connectorDismiss => '닫기';

  @override
  String get connectorGetToken => '토큰 받기';

  @override
  String get connectorReads => '묻지 않고 읽기';

  @override
  String connectorNeedsSignIn(String name) {
    return '$name에 로그인해야 합니다';
  }

  @override
  String connectorNotConnected(String name) {
    return '$name이(가) 연결되어 있지 않습니다';
  }

  @override
  String connectorToolCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '도구 $count개',
    );
    return '$_temp0';
  }

  @override
  String get connectorsConnectService => '서비스 연결';

  @override
  String get connectorFolders => '휴대폰 폴더';

  @override
  String get connectorFolderAdd => '휴대폰 폴더';

  @override
  String get connectorFolderRemove => '폴더 제거';

  @override
  String get connectorFolderMissing => '찾을 수 없음';

  @override
  String get mcpProgramTitle => '기기의 프로그램';

  @override
  String get mcpProgramCommand => '명령어 또는 JSON 설정';

  @override
  String get mcpProgramName => '이름';

  @override
  String get mcpProgramVariables => '환경 변수';

  @override
  String get mcpProgramDevice => '기기';

  @override
  String get mcpProgramReview => '검토';

  @override
  String get mcpProgramRemove => '제거';

  @override
  String get mcpProgramBack => '뒤로';

  @override
  String get mcpProgramRun => '승인하고 실행';

  @override
  String get mcpProgramStarting => '시작하는 중…';

  @override
  String get mcpProgramDone => '완료';

  @override
  String get mcpProgramPair => '기기 연결';

  @override
  String get mcpProgramNeedsDevice => 'Code에서 Termux나 컴퓨터를 연결해야 합니다.';

  @override
  String mcpProgramRunTitle(String device) {
    return '$device에서 실행할까요?';
  }

  @override
  String mcpProgramWarning(String device) {
    return '$device에서 내 사용자 권한으로 파일을 읽고 인터넷에 접속할 수 있습니다. 신뢰하는 프로그램만 실행하세요.';
  }

  @override
  String get usageTitle => '사용량';

  @override
  String get usageRefresh => '사용량 새로고침';

  @override
  String get usageLimitsTab => '한도';

  @override
  String get usageModelsTab => '모델별';

  @override
  String get usageNoDevice => '연결된 기기 없음';

  @override
  String get usageConnectDevice => '기기 연결';

  @override
  String get usageNoAgents => '이 기기에 코딩 에이전트가 없습니다';

  @override
  String get usageNoTokens => '이 기간에 사용한 토큰이 없습니다';

  @override
  String get usageToday => '오늘';

  @override
  String usageDays(int count) {
    return '$count일';
  }

  @override
  String usageHours(int count) {
    return '$count시간';
  }

  @override
  String get usageDaily => '일간';

  @override
  String get usageWeekly => '주간';

  @override
  String get usageMonthly => '월간';

  @override
  String get usageLimit => '한도';

  @override
  String usageLeft(int percent) {
    return '$percent% 남음';
  }

  @override
  String usageResetsIn(String time) {
    return '$time 후 초기화';
  }

  @override
  String get usageHasReset => '초기화되었습니다. 새로고침하여 확인하세요.';

  @override
  String usageChecked(String time) {
    return '확인: $time';
  }

  @override
  String get usageJustNow => '방금';

  @override
  String usageAgo(String time) {
    return '$time 전';
  }

  @override
  String usageSpanDaysHours(int days, int hours) {
    return '$days일 $hours시간';
  }

  @override
  String usageSpanDays(int days) {
    return '$days일';
  }

  @override
  String usageSpanHoursMinutes(int hours, int minutes) {
    return '$hours시간 $minutes분';
  }

  @override
  String usageSpanHours(int hours) {
    return '$hours시간';
  }

  @override
  String usageSpanMinutes(int minutes) {
    return '$minutes분';
  }

  @override
  String usageTokens(String count) {
    return '토큰 $count';
  }

  @override
  String usageInput(String count) {
    return '입력 $count';
  }

  @override
  String usageOutput(String count) {
    return '출력 $count';
  }

  @override
  String usageCached(String count) {
    return '캐시 $count';
  }

  @override
  String get usageNoPlan => '이 로그인에는 요금제 한도가 없습니다';

  @override
  String get usageNotReported => '한도를 제공하지 않습니다';

  @override
  String get usageSignIn => '한도를 보려면 이 에이전트에 로그인하세요';

  @override
  String usageNoModelCounts(String name) {
    return '$name은(는) 모델별 토큰을 제공하지 않습니다';
  }

  @override
  String get usageStrictOffline => '엄격한 오프라인 모드가 켜져 있어 한도를 확인하지 않습니다';

  @override
  String usageUnreachable(String name) {
    return '$name에 연결할 수 없습니다';
  }

  @override
  String get usageUpdateBridge => '사용량을 보려면 브리지를 업데이트하세요';

  @override
  String get serverAllowedDevices => '허용된 기기';

  @override
  String get connectDeviceTitle => '기기 연결';

  @override
  String get connectDeviceScanHint => '스캔하면 다른 기기의 브라우저에서 채팅할 수 있습니다';

  @override
  String get connectDeviceNotEncrypted => '네트워크 내 트래픽은 암호화되지 않습니다';

  @override
  String get connectDeviceQrLabel => '주소와 키가 담긴 QR 코드';

  @override
  String get connectDeviceAddress => '주소';

  @override
  String get connectDeviceKey => 'API 키';

  @override
  String get connectDeviceVariables => '환경 변수';

  @override
  String get connectDeviceCopySettings => '설정 복사';

  @override
  String get connectDeviceCopied => '복사됨';

  @override
  String get connectDeviceRecent => '최근 기기';

  @override
  String get connectDeviceBlocked => '차단됨';

  @override
  String get connectDeviceNoNetwork => '먼저 Wi-Fi에 연결하세요';

  @override
  String get replySettingsTitle => '응답 설정';

  @override
  String get replySettingsAdvanced => '고급';

  @override
  String get replySettingsReset => '초기화';

  @override
  String get replySettingsMinP => 'Min-P';

  @override
  String get replySettingsTopK => 'Top-K';

  @override
  String get replySettingsRepeatPenalty => '반복 페널티';

  @override
  String get replySettingsPresencePenalty => '존재 페널티';

  @override
  String get replySettingsFrequencyPenalty => '빈도 페널티';

  @override
  String get replySettingsSeed => '시드';

  @override
  String get replySettingsMaxTokens => '최대 토큰';

  @override
  String get replySettingsUnsupported => '이 모델은 샘플링 설정을 자체적으로 관리합니다.';

  @override
  String get replySettingsApply => '적용';

  @override
  String get chatTemplateLabel => '채팅 템플릿';

  @override
  String get chatTemplateFromFile => '파일 기본값';

  @override
  String get chatTemplateChatMl => 'ChatML';

  @override
  String get chatTemplateLlama3 => 'Llama 3';

  @override
  String get chatTemplateMistral => 'Mistral';

  @override
  String get chatTemplateGemma => 'Gemma';

  @override
  String get chatTemplatePhi => 'Phi';

  @override
  String get chatTemplateAlpaca => 'Alpaca';

  @override
  String get chatTemplatePlain => '단순 완성';

  @override
  String get chatTemplateOverrideWarning => '잘못된 템플릿은 응답 품질을 떨어뜨립니다.';

  @override
  String get lorebooksTitle => '로어북';

  @override
  String get lorebooksEmpty => '아직 로어북이 없습니다';

  @override
  String get lorebooksCreate => '로어북 만들기';

  @override
  String get lorebooksImport => '로어북 가져오기';

  @override
  String get lorebooksEdit => '로어북 편집';

  @override
  String get lorebooksDelete => '로어북 삭제';

  @override
  String get lorebooksDeleteTitle => '로어북을 삭제할까요?';

  @override
  String lorebooksDeleteMessage(String name) {
    return '\"$name\"과(와) 모든 항목을 삭제할까요?';
  }

  @override
  String get lorebooksNameLabel => '이름';

  @override
  String get lorebooksScanDepth => '스캔 깊이';

  @override
  String get lorebooksBudgetPercent => '토큰 예산';

  @override
  String get lorebooksRecursive => '재귀 스캔';

  @override
  String lorebooksEntryCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '항목 $count개',
      one: '항목 1개',
    );
    return '$_temp0';
  }

  @override
  String get lorebooksEntriesEmpty => '아직 항목이 없습니다';

  @override
  String get lorebooksAddEntry => '항목 추가';

  @override
  String get lorebooksEditEntry => '항목 편집';

  @override
  String get lorebooksDeleteEntryTitle => '항목을 삭제할까요?';

  @override
  String get lorebooksDeleteEntryMessage => '이 로어북 항목을 삭제할까요?';

  @override
  String get lorebooksEntryKeys => '키';

  @override
  String get lorebooksEntryContent => '텍스트';

  @override
  String get lorebooksEntryConstant => '항상 켜기';

  @override
  String get lorebooksEntryOrder => '순서';

  @override
  String get lorebooksEntryTitle => '제목';

  @override
  String get lorebooksEntrySecondaryKeys => '보조 키';

  @override
  String get lorebooksEntrySelectiveLogic => '보조 조건';

  @override
  String get lorebooksEntryCaseSensitive => '대소문자 구분';

  @override
  String get lorebooksEntryMatchWholeWords => '전체 단어 일치';

  @override
  String get lorebooksLogicAndAny => 'AND ANY';

  @override
  String get lorebooksLogicAndAll => 'AND ALL';

  @override
  String get lorebooksLogicNotAny => 'NOT ANY';

  @override
  String get lorebooksLogicNotAll => 'NOT ALL';

  @override
  String lorebooksImported(String name) {
    return '\"$name\"을(를) 가져왔습니다';
  }

  @override
  String get lorebooksLinkedSection => '연결된 로어북';

  @override
  String get lorebooksManage => '로어북 관리';

  @override
  String get lorebooksSave => '저장';

  @override
  String get lorebooksDeleteAction => '삭제';

  @override
  String get ragSearchOptionsTitle => '검색 옵션';

  @override
  String get ragSearchSourcesLabel => '검색 소스';

  @override
  String get ragSourceDocuments => '문서';

  @override
  String get ragSourceMemories => '메모리';

  @override
  String get ragSourceBoth => '모두';

  @override
  String get ragQueryRewriteTitle => '쿼리 재작성';

  @override
  String get ragHydeTitle => '가상 답변 (HyDE)';

  @override
  String get ragListwiseRerankTitle => '목록 기반 재순위화';

  @override
  String get ragReindexDocuments => '문서 다시 인덱싱';

  @override
  String get ragReindexDocument => '다시 인덱싱';

  @override
  String ragReindexDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '문서 $count개를 다시 인덱싱했습니다',
      zero: '모든 문서가 최신 상태입니다',
    );
    return '$_temp0';
  }

  @override
  String get ragNeedsReview => '검토 필요';

  @override
  String get ragOcrConfidenceSection => '페이지별 OCR 신뢰도';

  @override
  String ragOcrPageConfidence(int page, int percent) {
    return '$page페이지: $percent%';
  }

  @override
  String get ragOcrConfidenceUnavailable => '페이지별 OCR 신뢰도가 보고되지 않았습니다.';

  @override
  String get ragIndexingCancelled => '문서 인덱싱이 취소되었습니다.';

  @override
  String get ragCancelIndexing => '취소';

  @override
  String get ragEditMemoryTitle => '메모리 편집';

  @override
  String get ragSaveChanges => '저장';

  @override
  String get replyVersionPrevious => '이전 버전';

  @override
  String get replyVersionNext => '다음 버전';

  @override
  String replyVersionCounter(int current, int total) {
    return '버전 $current / $total';
  }

  @override
  String get replyRegenerate => '다시 생성';

  @override
  String get replyDeleteVersion => '이 버전 삭제';

  @override
  String get replyMoreActions => '답변 추가 작업';

  @override
  String get temporaryChat => '임시 채팅';

  @override
  String get temporaryChatBadge => '임시';

  @override
  String get temporaryChatTurnOff => '임시 채팅 종료';

  @override
  String get temporaryChatEmptyHint => '기록이나 메모리에 저장되지 않습니다.';

  @override
  String get temporaryChatKeep => '채팅 저장';

  @override
  String get temporaryChatLeaveTitle => '임시 채팅을 나갈까요?';

  @override
  String get temporaryChatLeaveBody => '이 채팅은 저장되지 않았습니다. 기록에 남길지 삭제할지 선택하세요.';

  @override
  String get temporaryChatDelete => '삭제';

  @override
  String get modelFitFilterChip => '내 기기에 맞음';

  @override
  String get modelFitSortOption => '내 기기에 맞음';

  @override
  String get modelFitBadgeFits => '적합 (추정)';

  @override
  String get modelFitBadgeTight => '여유 적음 (추정)';

  @override
  String get modelFitBadgeTooLarge => '너무 큼 (추정)';

  @override
  String get modelFitBadgeUnknown => '알 수 없음';

  @override
  String get modelFitEstimateNote => '파일 크기와 기기 RAM을 기반으로 한 추정치입니다.';

  @override
  String get storageTitle => '저장소';

  @override
  String get storageFreeSpace => '여유 공간';

  @override
  String get storageFreeSpaceUnknown => '알 수 없음';

  @override
  String get storageModelsUsed => '모델';

  @override
  String get storageLeftoversSection => '남아 있는 미완료 다운로드';

  @override
  String get storageInstalledSection => '설치된 모델';

  @override
  String get storageNoModels => '저장된 모델 없음';

  @override
  String get storageQuantUnknown => '양자화 알 수 없음';

  @override
  String get storageVerified => '검증됨';

  @override
  String get storageHashAvailable => '미확인';

  @override
  String get storageNoHashKnown => '해시 알 수 없음';

  @override
  String get storageChecksumMismatch => '체크섬 불일치';

  @override
  String get storageVerifyFile => '파일 검증';

  @override
  String get storageVerifying => '검증 중…';

  @override
  String get storageVerifyPassed => 'SHA-256 검증 완료';

  @override
  String get storageVerifyFailed => 'SHA-256 불일치 — 파일이 불완전하거나 손상되었을 수 있습니다';

  @override
  String get storageVerifyNoHash => '이 파일에 대해 알려진 신뢰할 수 있는 SHA-256 해시가 없습니다';

  @override
  String storageVerifyError(String error) {
    return '검증 실패: $error';
  }

  @override
  String storageDeleteModelTitle(String name) {
    return '$name을(를) 삭제할까요?';
  }

  @override
  String storageDeleteModelBody(String size) {
    return '기기 저장소에서 $size를 제거합니다.';
  }

  @override
  String get storageDeleteLeftoverTitle => '미완료 파일을 삭제할까요?';

  @override
  String storageDeleteLeftoverBody(String name, String size) {
    return '남아 있는 파일 $name($size)을(를) 제거합니다.';
  }

  @override
  String get storageDeleteAllLeftovers => '모두 정리';

  @override
  String get storageDeleteAllLeftoversTitle => '남아 있는 미완료 파일을 모두 삭제할까요?';

  @override
  String storageDeleteAllLeftoversBody(int count, String size) {
    return '남아 있는 미완료 파일 $count개($size)를 제거합니다.';
  }

  @override
  String get storageDeleteAction => '삭제';

  @override
  String storageDeletedMessage(String name) {
    return '$name 삭제됨';
  }

  @override
  String get abiUnsupportedTitle => '온디바이스 모델 사용 불가';

  @override
  String abiUnsupportedBody(String abi) {
    return '이 기기($abi)에는 온디바이스 모델 런타임이 없습니다. 대신 Ollama 또는 OpenAI 호환 서버 같은 원격 공급자를 사용하세요.';
  }

  @override
  String get abiCactusUnsupportedTitle => 'Cactus 런타임 사용 불가';

  @override
  String abiCactusUnsupportedBody(String abi) {
    return '이 기기($abi)에는 Cactus 런타임이 포함되어 있지 않습니다. 대신 GGUF 모델을 다운로드하거나 원격 공급자를 사용하세요.';
  }

  @override
  String get abiOpenProvidersAction => '공급자 열기';

  @override
  String get ollamaTreatAsVisionTitle => '비전 모델로 취급';

  @override
  String get ollamaVisionSetByYou => '직접 설정함';

  @override
  String get ollamaVisionSetByYouNotice =>
      '사용자가 비전을 활성화했습니다(Ollama에서 확인되지 않음).';

  @override
  String get ollamaVisionBadge => '비전 · 직접 설정함';

  @override
  String get ragIndexAgain => '다시 색인';

  @override
  String ragDocumentsNeedReindex(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '문서 $count개를 다시 색인해야 합니다',
    );
    return '$_temp0';
  }

  @override
  String get ragEmbedderMissingNotice =>
      '임베딩 모델이 설치되어 있지 않습니다. 다운로드될 때까지 키워드 검색을 사용합니다.';

  @override
  String ragEmbedderBrokenNotice(String error) {
    return '임베딩 모델을 실행할 수 없습니다($error). 대신 키워드 검색을 사용합니다.';
  }

  @override
  String get ragConnectionsTitle => '연결';

  @override
  String ragConnectionsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '연결 $count개',
    );
    return '$_temp0';
  }

  @override
  String ragConnectionsFull(int count) {
    return '연결 $count개(한도 도달)';
  }

  @override
  String get ragConnectionsNeedModel => '이 기기에 있는 채팅 모델이 필요합니다';

  @override
  String get voiceTitle => '음성';

  @override
  String get voiceReadRepliesAloud => '답변 소리 내어 읽기';

  @override
  String get voicePickerLabel => '음성';

  @override
  String get voiceAutomatic => '자동';

  @override
  String get voiceNeedsInternet => '인터넷 필요';

  @override
  String get voiceNeuralGroup => '신경망 음성';

  @override
  String get voiceSpeedLabel => '속도';

  @override
  String get voiceListen => '미리 듣기';

  @override
  String get voiceStop => '중지';

  @override
  String get voiceReadAloudTooltip => '소리 내어 읽기';

  @override
  String get voiceStopReadingTooltip => '읽기 중지';

  @override
  String get voiceSampleSentence => 'Blorple이 답변을 이렇게 소리 내어 읽어 줍니다.';

  @override
  String get providerInputPriceLabel => '입력 100만 토큰당 가격 (USD, 선택)';

  @override
  String get providerOutputPriceLabel => '출력 100만 토큰당 가격 (USD, 선택)';

  @override
  String get providerPriceInvalidError => '0 이상의 올바른 가격을 입력하세요.';

  @override
  String get usageRemoteProviders => '원격 공급자';

  @override
  String get usageMonthLabel => '월';

  @override
  String usageTokensInOut(String input, String output) {
    return '입력 $input · 출력 $output';
  }

  @override
  String usageAboutCost(String amount) {
    return '약 $amount';
  }

  @override
  String usageRepliesWithoutCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '카운트 없는 답변 $count개',
    );
    return '$_temp0';
  }

  @override
  String get usageClearAction => '지우기';

  @override
  String get usageClearTitle => '원격 사용량을 지울까요?';

  @override
  String get usageClearBody => '이 기기에 기록된 원격 공급자의 토큰 수와 비용을 삭제합니다.';

  @override
  String get audioWorkspace => '오디오 작업 공간';

  @override
  String get audioSource => '녹음';

  @override
  String get audioRecord => '녹음하기';

  @override
  String get audioUpload => '파일 선택';

  @override
  String get audioResume => '계속';

  @override
  String get audioPause => '일시정지';

  @override
  String get audioPlay => '재생';

  @override
  String get audioStopSave => '중지하고 저장';

  @override
  String get audioDiscard => '취소하고 삭제';

  @override
  String get audioRename => '이름 변경';

  @override
  String get audioReplace => '다른 것 선택';

  @override
  String get transcribe => '받아쓰기';

  @override
  String get transcriptLanguage => '말하는 언어';

  @override
  String get transcriptLanguageAuto => '자동 감지';

  @override
  String get transcriptModel => '음성 모델';

  @override
  String get transcriptModelSetup => '음성 모델 다운로드';

  @override
  String transcriptModelWhy(String model) {
    return '$model은(는) 이 휴대전화에서 음성을 글로 바꿉니다. 녹음은 절대 업로드되지 않습니다.';
  }

  @override
  String get transcripts => '받아쓴 글';

  @override
  String get transcriptGone => '이 받아쓰기는 삭제되었습니다.';

  @override
  String get transcriptReading => '녹음을 읽는 중';

  @override
  String transcriptProgress(String done, String total) {
    return '$done / $total';
  }

  @override
  String transcriptStoppedAt(String time) {
    return '$time에서 멈춤';
  }

  @override
  String get transcriptContinue => '계속하기';

  @override
  String get transcriptBusy => '다른 녹음을 받아쓰는 중입니다.';

  @override
  String get transcriptProblemMissing =>
      '녹음이 이 휴대전화에 더 이상 없습니다. 글은 그대로 남아 있습니다.';

  @override
  String get transcriptProblemNoSound => '이 파일에는 소리가 없습니다.';

  @override
  String get transcriptProblemUnsupported => '이 휴대전화는 이런 오디오 파일을 읽을 수 없습니다.';

  @override
  String get transcriptProblemTooLong => '녹음은 최대 4시간까지 가능합니다.';

  @override
  String get transcriptProblemBroken => '이 오디오 파일은 손상되었습니다.';

  @override
  String get transcriptProblemNoSpeech => '이 녹음에서 말소리를 찾지 못했습니다.';

  @override
  String get transcriptProblemNoModel => '음성 모델이 이 휴대전화에 없습니다.';

  @override
  String get transcriptProblemReplyRunning => '채팅 답변이 끝난 뒤 계속하세요.';

  @override
  String get transcriptProblemLowMemory =>
      '이 음성 모델을 쓰기에 남은 메모리가 부족합니다. 다른 앱을 닫거나 더 작은 모델을 고르세요.';

  @override
  String get transcriptProblemEngine => '음성 모델에 오류가 났습니다. 지금까지 읽은 내용은 유지됩니다.';

  @override
  String get transcriptNotUnderstood => '알아듣지 못함';

  @override
  String get transcriptSpeakerChange => '말하는 사람 바뀜(추측)';

  @override
  String get transcriptGuessSpeakers => '말하는 사람 바뀜 추측';

  @override
  String get transcriptHideSpeakers => '말하는 사람 바뀜 숨기기';

  @override
  String get transcriptSearch => '글에서 검색';

  @override
  String get transcriptEdit => '글 편집';

  @override
  String get transcriptEditDone => '편집 마치기';

  @override
  String get transcriptMore => '더보기';

  @override
  String get transcriptCopy => '복사';

  @override
  String get transcriptCopied => '복사됨';

  @override
  String get transcriptShare => '공유';

  @override
  String get transcriptSaveFile => '파일로 저장';

  @override
  String get transcriptFormatText => '텍스트';

  @override
  String get transcriptFormatSubtitles => '자막(SRT)';

  @override
  String get transcriptAgain => '다시 받아쓰기';

  @override
  String get transcriptAgainMessage => '글을 다시 쓰며 편집한 내용은 사라집니다.';

  @override
  String get transcriptDelete => '삭제';

  @override
  String get transcriptDeleteMessage => '글과 녹음이 이 휴대전화에서 삭제됩니다.';

  @override
  String get transcriptDeleteKnowledge => '지식 베이스에서도 삭제할까요?';

  @override
  String get transcriptKeep => '유지';

  @override
  String get transcriptNotes => '메모';

  @override
  String get transcriptNotesCreate => '메모 만들기';

  @override
  String get transcriptNotesAgain => '메모 다시 쓰기';

  @override
  String get transcriptNotesActions => '할 일';

  @override
  String transcriptNotesPart(int part, int parts) {
    return '메모 쓰는 중 $part/$parts';
  }

  @override
  String get transcriptNotesFailed => '메모를 쓰지 못했습니다.';

  @override
  String get transcriptNotesNoModel => '먼저 채팅 모델을 고르세요.';

  @override
  String transcriptNotesRemote(String model) {
    return '글을 $model(으)로 보낼까요?';
  }

  @override
  String get transcriptNotesRemoteMessage =>
      '이 모델은 이 휴대전화에서 실행되지 않습니다. 받아쓴 글 전체가 밖으로 나갑니다.';

  @override
  String get transcriptNotesSend => '보내기';

  @override
  String get transcriptKnowledgeAdd => '지식에 추가';

  @override
  String get transcriptKnowledgeUpdate => '지식에서 업데이트';

  @override
  String get transcriptKnowledgeAdded => '지식 베이스에 추가됨';

  @override
  String get transcriptBack10 => '10초 뒤로';

  @override
  String get transcriptForward10 => '10초 앞으로';

  @override
  String transcriptOpenAt(String time) {
    return '$time부터 녹음 열기';
  }

  @override
  String get transcriptSave => '저장';

  @override
  String get computersTitle => '컴퓨터';

  @override
  String get computersEmpty => '아직 컴퓨터가 없습니다';

  @override
  String get computersEmptyHint =>
      '컴퓨터에서 “blorple share-models”를 실행하고 코드를 스캔하세요';

  @override
  String get computersScan => '코드 스캔';

  @override
  String get computersPaste => '링크 붙여넣기';

  @override
  String get computersFind => '이 네트워크에서 찾기';

  @override
  String get computersStop => '중지';

  @override
  String get computersFound => '이 네트워크';

  @override
  String get computersNoneFound => '모델 서버를 찾지 못했습니다';

  @override
  String get computersConnected => '연결됨';

  @override
  String get computersUnreachable => '연결할 수 없음';

  @override
  String get computersPairAgain => '다시 페어링';

  @override
  String get computersPair => '페어링';

  @override
  String get computersPaired => '페어링됨';

  @override
  String get computersNoCode => '이 사진에 QR 코드가 없습니다';

  @override
  String get computersWrongCode => '컴퓨터용 코드가 아닙니다';

  @override
  String get computersOtherCode => '다른 컴퓨터의 코드입니다';

  @override
  String get computersLink => '링크';

  @override
  String computersEncrypted(String fingerprint) {
    return '암호화됨 · $fingerprint';
  }

  @override
  String get computersNotEncrypted => '암호화되지 않음: 이 네트워크의 다른 사람이 메시지를 읽을 수 있습니다';

  @override
  String computersModelCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '모델 $count개',
      zero: '모델 없음',
    );
    return '$_temp0';
  }

  @override
  String get computersName => '이름';

  @override
  String get computersFallback => '응답하지 않으면';

  @override
  String get computersFallbackNone => '메시지 표시';

  @override
  String get computersVision => '이미지 입력 지원';

  @override
  String get computersTools => '도구 지원';

  @override
  String get computersRemove => '삭제';

  @override
  String computersRemoveTitle(String name) {
    return '$name을(를) 삭제할까요?';
  }

  @override
  String get computersRemoveBody => '이 휴대전화에서 키가 삭제됩니다. 다시 사용하려면 다시 페어링하세요.';

  @override
  String computersAnsweredHere(String computer, String model) {
    return '$computer을(를) 사용할 수 없어 이 휴대전화의 $model이(가) 답했습니다.';
  }

  @override
  String get computersConnect => '연결';

  @override
  String get computersRefused => '거부되었습니다. 이 컴퓨터에서 새 코드를 받으세요.';

  @override
  String get computersRetry => '다시 시도';

  @override
  String get templateManagementTitle => '메시지 템플릿';

  @override
  String get templateManagementCopied => '클립보드에 복사됨';

  @override
  String get networkAuditTitle => '네트워크 감사 로그';

  @override
  String get networkAuditRefresh => '새로고침';

  @override
  String get networkAuditEmpty => '이 세션에서 기록된 외부 연결이 없습니다.';

  @override
  String get networkAuditPurposePairedHost => '페어링된 컴퓨터';

  @override
  String get networkAuditPurposeHostDiscovery => '컴퓨터 찾는 중';

  @override
  String get promptLibraryTitle => '시스템 프롬프트 라이브러리';

  @override
  String get promptLibraryAdd => '새 프롬프트 추가';

  @override
  String get promptLibraryEmptyTitle => '저장된 프롬프트가 아직 없습니다';

  @override
  String get promptLibraryEmptyBody => '사용자 지정 시스템 프롬프트를 만들어\n채팅에서 재사용하세요.';

  @override
  String get promptLibraryCreate => '프롬프트 만들기';

  @override
  String get promptDetailsCreated => '프롬프트가 생성됨';

  @override
  String get promptDetailsUpdated => '프롬프트가 업데이트됨';

  @override
  String get promptDetailsDeleteTitle => '프롬프트를 삭제할까요?';

  @override
  String promptDetailsDeleteBody(String title) {
    return '\"$title\"을(를) 삭제하시겠습니까?';
  }

  @override
  String get promptDetailsNewTitle => '새 시스템 프롬프트';

  @override
  String get promptDetailsEditTitle => '프롬프트 편집';

  @override
  String get promptDetailsDeleteTooltip => '프롬프트 삭제';

  @override
  String get promptDetailsDelete => '삭제';

  @override
  String get promptDetailsSave => '저장';

  @override
  String get promptDetailsSection => '프롬프트 세부 정보';

  @override
  String get promptDetailsTitleLabel => '제목';

  @override
  String get promptDetailsTitleHint => '예: Python 전문가, 창작 작가';

  @override
  String get promptDetailsTitleRequired => '제목을 입력하세요';

  @override
  String get promptDetailsInstructions => '지침';

  @override
  String get promptDetailsInstructionsHelp => 'AI 모델의 페르소나와 규칙을 정의하세요.';

  @override
  String get promptDetailsContentHint => '당신은 친절한 도우미로...';

  @override
  String get promptDetailsContentRequired => '프롬프트 내용을 입력하세요';

  @override
  String get notesDeleteTitle => '노트를 삭제할까요?';

  @override
  String notesDeleteBody(String title) {
    return '\"$title\"이(가) 이 기기에서 제거됩니다.';
  }

  @override
  String get notesDelete => '삭제';

  @override
  String get notesTitle => '노트';

  @override
  String get notesEmpty => '노트가 아직 없습니다';

  @override
  String get notesActions => '노트 작업';

  @override
  String get notesCopied => '노트가 복사되었습니다.';

  @override
  String get notesCopyText => '텍스트 복사';

  @override
  String get notesEditTitle => '노트 편집';

  @override
  String get notesSave => '저장';

  @override
  String get notesTitleLabel => '제목';

  @override
  String get notesContentLabel => '노트';

  @override
  String get notesValidationError => '노트에는 제목과 내용이 모두 필요합니다.';

  @override
  String get docsTitle => '문서';

  @override
  String get promptLabTitle => '프롬프트 랩';

  @override
  String get promptLabDefaultSystemPrompt =>
      '당신은 숙련된 소프트웨어 엔지니어입니다. 개념을 명확하게 설명하세요.';

  @override
  String promptLabDefaultUserPrompt(String placeholder) {
    return '$placeholder을(를) 간단한 예로 설명하세요.';
  }

  @override
  String get promptLabDefaultVariable => 'Dart의 재귀';

  @override
  String promptLabOutputTokensMeasured(int count) {
    return '측정된 출력 토큰 $count개';
  }

  @override
  String promptLabOutputTokensEstimated(int count) {
    return '추정 출력 토큰 $count개';
  }

  @override
  String get promptLabOutputTokensUnavailable => '출력 토큰 수를 사용할 수 없음';

  @override
  String promptLabTokenRate(String rate) {
    return '초당 $rate 토큰';
  }

  @override
  String promptLabTokenRateEstimated(String rate) {
    return '초당 $rate 토큰(추정 토큰 수)';
  }

  @override
  String get promptLabTokenRateUnavailable => '토큰 속도를 사용할 수 없음';

  @override
  String promptLabResultModel(String model) {
    return '모델: $model';
  }

  @override
  String promptLabResultLatency(int ms) {
    return '지연 시간: $ms ms';
  }

  @override
  String promptLabResultMetrics(String tokens, String rate) {
    return '측정값: $tokens · $rate';
  }

  @override
  String promptLabResultParameters(
    String temperature,
    String topP,
    String topK,
    String maxTokens,
  ) {
    return '적용된 매개변수: temperature $temperature, top_p $topP, top_k $topK, max_tokens $maxTokens';
  }

  @override
  String promptLabExperimentFailed(String error) {
    return '실험 실패: $error';
  }

  @override
  String promptLabModelsLoadError(String error) {
    return '모델을 불러올 수 없습니다: $error';
  }

  @override
  String get promptLabNoModel => '실행 가능한 모델 없음';

  @override
  String get promptLabModelSection => '모델';

  @override
  String get promptLabSelectModel => '모델 선택';

  @override
  String get promptLabSystemPrompt => '시스템 프롬프트';

  @override
  String get promptLabUserPromptTemplate => '사용자 프롬프트 템플릿';

  @override
  String promptLabUserPromptHelper(String placeholder) {
    return '아래 변수를 삽입하려면 $placeholder을(를) 사용하세요.';
  }

  @override
  String get promptLabVariableValue => '변수 값';

  @override
  String get promptLabTemperatureHint => '값이 높을수록 창의성과 다양성이 증가합니다.';

  @override
  String get promptLabTopPHint => '뉴클리어스 샘플링으로 다양성을 조절합니다.';

  @override
  String get promptLabTopK => 'Top K';

  @override
  String get promptLabTopKHint => '토큰 선택을 상위 K개 후보로 제한합니다.';

  @override
  String get promptLabMaxTokens => '최대 토큰';

  @override
  String get promptLabReset => '초기화';

  @override
  String get promptLabRunning => '실행 중…';

  @override
  String get promptLabRun => '실험 실행';

  @override
  String get promptLabOutput => '실험 출력';

  @override
  String get diagnosticsTitle => '진단';

  @override
  String get diagnosticsCopyTooltip => '복사';

  @override
  String get diagnosticsShareTooltip => '공유';

  @override
  String get diagnosticsClearTooltip => '지우기';

  @override
  String get diagnosticsCopied => '진단 정보가 복사되었습니다';

  @override
  String get diagnosticsShareSubject => 'Blorple 진단';

  @override
  String get diagnosticsClearTitle => '진단 정보를 지울까요?';

  @override
  String get diagnosticsClearBody => '이 기기에서 저장된 모든 턴 진단 정보를 제거합니다.';

  @override
  String get diagnosticsClearAction => '지우기';

  @override
  String get diagnosticsCleared => '진단 정보가 지워졌습니다';

  @override
  String get diagnosticsEmpty => '진단 정보가 아직 없습니다';

  @override
  String get diagnosticsOutcomeCompleted => '완료됨';

  @override
  String get diagnosticsOutcomeCancelled => '취소됨';

  @override
  String get diagnosticsOutcomeThermalStop => '발열로 중지';

  @override
  String get diagnosticsOutcomeBudgetStop => '응답 한도';

  @override
  String get diagnosticsOutcomeError => '오류';

  @override
  String diagnosticsContextWindow(int tokens) {
    return '$tokens 컨텍스트';
  }

  @override
  String diagnosticsTtft(int ms) {
    return 'TTFT $ms ms';
  }

  @override
  String diagnosticsTokensPerSecond(String rate) {
    return '$rate tok/s';
  }

  @override
  String diagnosticsDurationSeconds(String seconds) {
    return '$seconds초';
  }

  @override
  String diagnosticsTokensInOut(String prompt, String completion) {
    return '$prompt 입력 / $completion 출력';
  }

  @override
  String diagnosticsMessages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '메시지 $count개',
    );
    return '$_temp0';
  }

  @override
  String diagnosticsTools(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '도구 $count개',
    );
    return '$_temp0';
  }

  @override
  String diagnosticsTemplate(String name) {
    return '템플릿 $name';
  }

  @override
  String diagnosticsThermal(String state) {
    return '열 상태 $state';
  }

  @override
  String get diagnosticsCompacted => '압축됨';

  @override
  String get diagnosticsDropped => '삭제됨';

  @override
  String diagnosticsCompactedCount(int count) {
    return '$count개 압축됨';
  }

  @override
  String diagnosticsDroppedCount(int count) {
    return '$count개 삭제됨';
  }

  @override
  String diagnosticsCompactionDuration(String label, int ms) {
    return '$label · $ms ms';
  }

  @override
  String get privacyNetworkTitle => '개인정보 및 네트워크 센터';

  @override
  String get privacyNetworkStrictActive => '엄격한 오프라인 모드 활성';

  @override
  String get privacyNetworkLocalFirst => '로컬 우선 추론 활성';

  @override
  String get privacyNetworkStrictMode => '엄격한 오프라인 모드';

  @override
  String get privacyNetworkExternalSection => '외부 연결 및 서비스';

  @override
  String get privacyNetworkAutoUpdate => 'GitHub 자동 업데이트 확인';

  @override
  String get privacyNetworkAutoUpdateOffTitle => '자동 업데이트를 끌까요?';

  @override
  String get privacyNetworkAutoUpdateOffBody =>
      'Blorple이 GitHub의 새 릴리스 감지를 중지합니다. 업데이트를 수동으로 확인해야 합니다.';

  @override
  String get privacyNetworkTurnOff => '끄기';

  @override
  String get privacyNetworkKeepOn => '켜진 상태 유지';

  @override
  String get privacyNetworkHuggingFace => 'Hugging Face 모델 검색';

  @override
  String get privacyNetworkWebSearch => '웹 검색';

  @override
  String get privacyNetworkGitHubSkills => 'GitHub 스킬 설치';

  @override
  String get privacyNetworkMlKit => 'Google ML Kit';

  @override
  String get privacyNetworkBundledFonts => '번들 로컬 글꼴';

  @override
  String get privacyNetworkOfflineOnly => '오프라인 전용';

  @override
  String get activityLogTitle => '활동 감사 기록';

  @override
  String get activityLogExportTooltip => '로그 내보내기';

  @override
  String get activityLogClearTooltip => '로그 지우기';

  @override
  String get activityLogExportTitle => '활동 로그 내보내기';

  @override
  String get activityLogExportCsv => 'CSV(Excel/스프레드시트)';

  @override
  String get activityLogExportJson => 'JSON(원시 데이터)';

  @override
  String get activityLogExportCsvSubject => '활동 로그(CSV)';

  @override
  String get activityLogExportJsonSubject => '활동 로그(JSON)';

  @override
  String get activityLogExportText => 'Blorple 활동 로그';

  @override
  String activityLogExportFailed(String error) {
    return '내보내기 실패: $error';
  }

  @override
  String get activityLogSearchHint => '로그 검색...';

  @override
  String get activityLogFilterAll => '전체';

  @override
  String get activityLogFilterChats => '채팅';

  @override
  String get activityLogFilterPrompts => '프롬프트';

  @override
  String get activityLogFilterSystem => '시스템';

  @override
  String get activityLogEmpty => '활동 로그가 아직 없습니다';

  @override
  String get activityLogNoMatches => '일치하는 로그를 찾을 수 없습니다';

  @override
  String get activityLogUnknownAction => '알 수 없음';

  @override
  String get activityLogCopied => '로그 세부 정보가 클립보드에 복사됨';

  @override
  String get activityLogToday => '오늘';

  @override
  String get activityLogYesterday => '어제';

  @override
  String get activityLogClearTitle => '감사 기록을 지울까요?';

  @override
  String get activityLogClearBody => '이 작업은 전체 활동 기록을 영구적으로 삭제합니다. 되돌릴 수 없습니다.';

  @override
  String get activityLogClear => '지우기';

  @override
  String get toolPermissionsTitle => '커넥터';

  @override
  String get toolPermissionsToolsTab => '도구';

  @override
  String get toolPermissionsAppPermissionsTab => '앱 권한';

  @override
  String get toolPermissionsContextSection => '컨텍스트 및 기기';

  @override
  String get toolPermissionsProductivitySection => '생산성 및 지식';

  @override
  String get toolPermissionsAgentsSection => '에이전트 및 자동화';

  @override
  String get toolPermissionsLinksSection => '링크 및 로컬 네트워크';

  @override
  String get toolPermissionsLocalFolder => '로컬 폴더 / 지식 보관소';

  @override
  String get toolPermissionsLocalApi => '로컬 API / LAN 엔드포인트';

  @override
  String get toolPermissionsLoopbackOnly => '루프백 전용 · 엄격한 오프라인으로 차단됨';

  @override
  String get toolPermissionsLanBadge => 'LAN';

  @override
  String get toolPermissionsRuntimeTitle => '상시 날짜, 시간 및 텔레메트리';

  @override
  String toolPermissionsRuntimePreview(
    String date,
    String time,
    String battery,
    String thermal,
  ) {
    return '$date · $time · 배터리 $battery% · $thermal';
  }

  @override
  String get toolPermissionsBadgeBlocked => '차단됨';

  @override
  String get toolPermissionsBadgeOffline => '오프라인';

  @override
  String get toolPermissionsBadgeLan => 'LAN';

  @override
  String get toolPermissionsBadgeApp => '앱';

  @override
  String get toolPermissionsBadgeInternet => '인터넷';

  @override
  String toolPermissionsPersonasCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '페르소나 $count개',
    );
    return '$_temp0';
  }

  @override
  String get toolPermissionsAppBanner =>
      'Blorple이 휴대폰의 실제 기본 앱을 감지합니다. 앱을 탭하여 읽기/쓰기 기능을 구성하고, OS 권한을 부여하거나 Android 제한 설정을 해제하세요.';

  @override
  String get toolPermissionsDefaultApp => '기본 앱';

  @override
  String toolPermissionsNoAppFound(String app) {
    return '$app용 앱을 찾을 수 없습니다';
  }

  @override
  String get appearanceThemesTitle => '외관 및 테마';

  @override
  String get appearancePreviewUser => '안녕! 새 디자인은 어때요?';

  @override
  String get appearancePreviewAssistant => '깔끔한 리퀴드 글래스와 즉시 실시간 미리보기.';

  @override
  String get appearanceThemeSection => '테마';

  @override
  String get appearanceUserBubbleColor => '사용자 말풍선 색상';

  @override
  String get appearanceReset => '초기화';

  @override
  String get appearanceTypographyLayout => '서체 및 레이아웃';

  @override
  String get appearanceBehavior => '동작';

  @override
  String get appearanceFontSize => '글꼴 크기';

  @override
  String get appearanceBubbleRadius => '말풍선 반경';

  @override
  String get appearancePadding => '패딩';

  @override
  String get appearanceHapticFeedback => '햅틱 피드백';

  @override
  String get appearanceShowAvatars => '아바타 표시';

  @override
  String get appearanceAnimatedIcons => '애니메이션 아이콘';

  @override
  String get appearanceAsciiAnimations => 'ASCII 애니메이션';

  @override
  String get appearanceThemeLight => '라이트';

  @override
  String get appearanceThemeDark => '다크';

  @override
  String get appearanceThemeSystem => '시스템';

  @override
  String appearanceThemeSemantics(String theme) {
    return '$theme 테마';
  }

  @override
  String appearancePresetSemantics(String name) {
    return '$name 프리셋';
  }

  @override
  String get benchmarkTitle => '성능 벤치마크';

  @override
  String get benchmarkShareTooltip => '벤치마크 결과 공유';

  @override
  String benchmarkShareText(
    String model,
    String backend,
    String tps,
    int ttft,
    int tokens,
    String seconds,
    String arch,
    String thermal,
  ) {
    return 'Blorple 온디바이스 벤치마크\n모델: $model\n백엔드: $backend\n디코드 속도: $tps tok/s\n첫 토큰까지 시간: $ttft ms\n토큰: $tokens개 / $seconds초\n아키텍처: $arch$thermal';
  }

  @override
  String benchmarkShareThermalSuffix(String state) {
    return ' · 열 상태: $state';
  }

  @override
  String benchmarkShareSubject(String model) {
    return 'Blorple 벤치마크 · $model';
  }

  @override
  String get benchmarkClearHistoryTooltip => '기록 지우기';

  @override
  String get benchmarkClearHistoryTitle => '벤치마크 기록을 지울까요?';

  @override
  String get benchmarkClearHistoryBody => '이전의 모든 로컬 성능 기록이 삭제됩니다.';

  @override
  String get benchmarkClearAction => '지우기';

  @override
  String get benchmarkTargetModel => '벤치마크 대상 모델';

  @override
  String get benchmarkNoModels =>
      '다운로드되었거나 연결된 모델이 없습니다. 카탈로그에서 모델을 다운로드하거나 Ollama를 시작하여 벤치마크를 실행하세요.';

  @override
  String benchmarkRuntimeNote(String backend) {
    return '런타임: $backend. 네트워크 동작은 구성된 엔드포인트와 엄격한 오프라인 정책을 따릅니다.';
  }

  @override
  String benchmarkModelsLoadError(String error) {
    return '모델을 불러오는 중 오류: $error';
  }

  @override
  String get benchmarkScenario => '벤치마크 시나리오';

  @override
  String get benchmarkQuickTest => '빠른 테스트';

  @override
  String get benchmarkComplexReasoning => '복잡한 추론';

  @override
  String get benchmarkCustomPrompt => '사용자 지정 프롬프트';

  @override
  String get benchmarkCustomPromptHint => '사용자 지정 테스트 프롬프트 입력...';

  @override
  String get benchmarkDefaultCustomPrompt => 'AI 프로그램을 위한 세 단어 모토를 짧게 작성하세요.';

  @override
  String get benchmarkStart => '성능 테스트 시작';

  @override
  String get benchmarkSelectModelFirst => '먼저 모델을 선택하거나 다운로드하세요.';

  @override
  String get benchmarkStatusConnecting => '모델에 연결 중...';

  @override
  String get benchmarkStatusRunningPrompt => '테스트 프롬프트 실행 중(TTFT 측정)...';

  @override
  String get benchmarkStatusGenerating => '토큰 생성 중...';

  @override
  String get benchmarkStatusCompleted => '완료됨!';

  @override
  String benchmarkStatusError(String error) {
    return '오류: $error';
  }

  @override
  String get benchmarkLiveSpeed => '실시간 속도';

  @override
  String get benchmarkApproxLiveTokens => '대략 실시간 토큰';

  @override
  String get benchmarkElapsedTime => '경과 시간';

  @override
  String benchmarkTpsValue(String rate) {
    return '$rate t/s';
  }

  @override
  String benchmarkApproxTokens(int count) {
    return '약 $count개 토큰';
  }

  @override
  String benchmarkElapsedSeconds(String seconds) {
    return '$seconds초';
  }

  @override
  String get benchmarkLatestResults => '최신 결과';

  @override
  String get benchmarkGenerationSpeed => '생성 속도';

  @override
  String get benchmarkTimeToFirstToken => '첫 토큰까지 시간';

  @override
  String get benchmarkEstimatedOutput => '추정 출력 크기';

  @override
  String get benchmarkMeasuredOutput => '측정된 출력 크기';

  @override
  String get benchmarkTotalDuration => '총 소요 시간';

  @override
  String benchmarkTokenCount(int count) {
    return '$count개 토큰';
  }

  @override
  String get benchmarkCopyReport => '호환성 보고서 복사';

  @override
  String get benchmarkCopyReportNote =>
      '하드웨어 정보와 이 속도 수치를 클립보드에 복사합니다. 프롬프트나 출력은 포함되지 않으며 아무것도 업로드되지 않습니다. 원하면 GitHub 보고서에 붙여넣으세요.';

  @override
  String get benchmarkReportCopied =>
      '보고서가 복사되었습니다. 아무것도 업로드되지 않았습니다. 공유하려면 GitHub 호환성 보고서에 붙여넣으세요.';

  @override
  String benchmarkReportFailed(String error) {
    return '보고서를 만들 수 없습니다: $error';
  }

  @override
  String get benchmarkHistoryTitle => '벤치마크 기록';

  @override
  String get benchmarkNoPastRuns => '이전 실행 없음';

  @override
  String benchmarkHistorySummary(String tps, int ttft) {
    return '$tps t/s • ${ttft}ms TTFT';
  }

  @override
  String benchmarkHistoryModel(String model, String promptType) {
    return '모델: $model ($promptType)';
  }

  @override
  String benchmarkHistoryDate(String date) {
    return '날짜: $date';
  }

  @override
  String benchmarkHistoryBackendDevice(
    String backend,
    String device,
    String thermal,
  ) {
    return '백엔드: $backend · 기기: $device$thermal';
  }

  @override
  String benchmarkHistoryThermalSuffix(String state) {
    return ' · 열 상태: $state';
  }

  @override
  String get benchmarkTokenCountEstimated => '토큰 수는 추정치입니다.';
}
