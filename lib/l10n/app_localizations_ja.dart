// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Japanese (`ja`).
class AppLocalizationsJa extends AppLocalizations {
  AppLocalizationsJa([String locale = 'ja']) : super(locale);

  @override
  String get appTitle => 'Blorple';

  @override
  String get chatSettings => 'チャット設定';

  @override
  String get enableTools => 'ネイティブエージェントツール';

  @override
  String get enableRag => '知識ベース (RAG)';

  @override
  String get temperature => '温度';

  @override
  String get topP => 'トップP';

  @override
  String get systemPrompt => 'システムプロンプト';

  @override
  String get applyChanges => '変更を適用';

  @override
  String get cancel => 'キャンセル';

  @override
  String get deleteMessage => 'メッセージを削除';

  @override
  String get clearChat => '会話をクリア';

  @override
  String get settings => '設定';

  @override
  String get benchmarks => 'ベンチマーク';

  @override
  String get history => '履歴';

  @override
  String get chat => 'チャット';

  @override
  String get language => '言語';

  @override
  String get languageSystemDefault => 'デバイスの言語';

  @override
  String get languageUnreviewed => '翻訳はまだ確認されていません';

  @override
  String get languageCoverageNote => '現在、アプリの一部のみが翻訳されています。翻訳がない箇所は英語で表示されます。';

  @override
  String get modelSetupTitle => '最初のモデルを入手';

  @override
  String get chatInputAttachImageTitle => '画像を添付';

  @override
  String get chatInputCamera => 'カメラ';

  @override
  String get chatInputGallery => 'ギャラリー';

  @override
  String get chatInputFileTooLarge => 'ファイルが大きすぎます。200KB までにしてください。';

  @override
  String chatInputMessageTooLong(int maxLength) {
    return 'メッセージが長すぎます。$maxLength 文字以内にしてください。';
  }

  @override
  String get chatInputNoImageCapability => '選択中のモデルには画像入力機能が確認されていません。';

  @override
  String get chatInputOllamaNotConnectedTitle => 'Ollama に接続できません';

  @override
  String get chatInputOllamaNotConnectedBody =>
      'Ollama が起動し、接続されていることを確認してください。設定を見直して、もう一度お試しください。';

  @override
  String get chatInputSetupGuide => '設定ガイド';

  @override
  String get chatInputCannotEnhance => 'プロンプトを改善できません: Ollama に接続されていません';

  @override
  String get chatInputSelectEnhancer => '設定でプロンプト改善用モデルを選択してください。';

  @override
  String get chatInputPromptEnhanced => 'プロンプトを改善しました';

  @override
  String get chatInputEnhancementFailed => '改善に失敗しました。選択中のモデルと実行環境を確認してください。';

  @override
  String get chatInputTavilyKeyTitle => 'Tavily API キーが必要です';

  @override
  String get chatInputTavilyKeyBody =>
      'ウェブ検索には Tavily API キーが必要です。設定で登録してください。';

  @override
  String get chatInputWebSearchUnavailableTitle => 'ウェブ検索を利用できません';

  @override
  String get chatInputWebSearchUnavailableBody =>
      'すべてのウェブ検索プロバイダーがオフになっています。設定 › ウェブ検索 で無料のプロバイダーをオンにするか、キーを追加してください。';

  @override
  String get chatInputAddImage => '画像を追加';

  @override
  String get chatInputChooseImageSource => 'カメラまたはギャラリーから画像を選択';

  @override
  String get chatInputNoVisionSupport => '利用できません: 選択中のモデルは画像認識に対応していません';

  @override
  String get chatInputAttachTextFile => 'テキストファイルを添付';

  @override
  String get chatInputUsePromptTemplate => 'プロンプトテンプレートを使用';

  @override
  String get chatInputEnhancePrompt => 'プロンプトを改善';

  @override
  String get chatInputSelectEnhancerHint => '設定で改善用モデルを選択してください';

  @override
  String get chatInputEditingMessage => 'メッセージを編集中';

  @override
  String chatInputAttachedFile(String name) {
    return '添付ファイル $name';
  }

  @override
  String get chatInputHintEnhancing => 'プロンプトを改善中...';

  @override
  String get chatInputHintMessage => 'Blorple にメッセージを入力...';

  @override
  String get chatInputSelectPersona => 'ペルソナを選択';

  @override
  String chatInputActivePersona(String name) {
    return '現在のペルソナ: $name';
  }

  @override
  String get chatInputMoreActions => 'その他のメッセージ操作';

  @override
  String get chatInputAddImageTitle => '画像を追加';

  @override
  String get chatInputImageNotVerified => 'このモデルでは画像入力が確認されていません';

  @override
  String get chatInputAttachFile => 'ファイルを添付';

  @override
  String get chatInputTemplates => 'テンプレート';

  @override
  String get chatInputListening => '音声を聞き取り中...';

  @override
  String get chatInputVoiceInput => '音声入力';

  @override
  String get chatInputWebSearchEnabled => 'ウェブ検索を有効化';

  @override
  String get chatInputWebSearchDisabled => 'ウェブ検索を無効化';

  @override
  String get chatInputStopGenerating => '生成を停止';

  @override
  String get chatInputSendShortcut => '送信 (Ctrl/⌘ + Enter)';

  @override
  String get chatInputAiLimitationsLabel => 'AI の限界について';

  @override
  String get chatInputAiLimitationsTitle => 'AI の限界';

  @override
  String get chatInputAiLimitationsBody =>
      'Blorple は対応するモデルを端末上で動かすか、設定したエンドポイントを利用できます。モデルは誤った情報や事実ではない内容を出力することがあります。重要なことは確認してください。';

  @override
  String get chatInputGotIt => '了解';

  @override
  String get chatInputAiDisclaimer => 'AI は誤答することがあります。重要な情報は確認してください。';

  @override
  String get chatInputSelectAiPersona => 'AI ペルソナを選択';

  @override
  String get chatInputManage => '管理';

  @override
  String get chatMenuMoreOptions => 'その他の操作';

  @override
  String get chatMenuVoice => '音声会話';

  @override
  String get chatMenuChatSettings => 'チャット設定';

  @override
  String get chatMenuMedia => 'このチャットのメディア';

  @override
  String get chatMenuAppSettings => 'アプリ設定';

  @override
  String get chatMenuUnload => 'モデルをメモリから解放';

  @override
  String get chatBodyScrollToBottom => '一番下までスクロール';

  @override
  String get chatBodyNoModelReady => '利用可能なモデルがありません';

  @override
  String get chatBodyDisconnectedBody =>
      '端末用モデルをダウンロードするか、Ollama または OpenAI 互換サーバーに接続してください。';

  @override
  String get chatBodyGetModel => 'モデルを取得';

  @override
  String get chatBodyConnectServer => 'サーバーに接続';

  @override
  String get chatBodySetupGuide => '設定ガイド';

  @override
  String get chatBodyRemoteModel => 'リモートモデル';

  @override
  String chatBodyGreetingNamed(String name) {
    return 'こんにちは、$name さん。今日は何を話しましょうか？';
  }

  @override
  String get chatBodyGreeting => 'こんにちは。今日は何を話しましょうか？';

  @override
  String get chatBodyOnThisPhone => 'この端末';

  @override
  String get chatBodyYourServer => '自分のサーバー';

  @override
  String get chatBodyLoadingModel => '*モデルを読み込み中です。お待ちください...*';

  @override
  String get historySearchHint => 'チャットを検索...';

  @override
  String historySelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count件選択中',
      one: '$count件選択中',
    );
    return '$_temp0';
  }

  @override
  String get historyTitle => 'チャット履歴';

  @override
  String get historyCancelSelection => '選択を解除';

  @override
  String get historyTagSelected => '選択したチャットにタグを付ける';

  @override
  String get historyArchiveSelected => '選択したチャットをアーカイブ';

  @override
  String get historyExportSelected => '選択したチャットを書き出す';

  @override
  String get historyDeleteSelected => '選択したチャットを削除';

  @override
  String get historySearchChats => 'チャットを検索';

  @override
  String get historyFilterChats => 'チャットを絞り込む';

  @override
  String get historyArchivedChats => 'アーカイブ済みのチャット';

  @override
  String get historyManageChats => 'チャットを管理';

  @override
  String get historyDeselectAll => 'すべて解除';

  @override
  String get historySelectAll => 'すべて選択';

  @override
  String historyModelFilter(String model) {
    return 'モデル: $model';
  }

  @override
  String historyTagFilter(String tag) {
    return 'タグ: $tag';
  }

  @override
  String historyAfterFilter(String date) {
    return '日付: $date 以降';
  }

  @override
  String get historyNoResultsTitle => '結果が見つかりません';

  @override
  String get historyNoResultsSubtitle => '検索条件や絞り込みを変更してください';

  @override
  String get historyNoChatTitle => 'チャット履歴がありません';

  @override
  String get historyNoChatSubtitle => '新しい会話を始めましょう';

  @override
  String get historyStartNewChat => '新しいチャットを開始';

  @override
  String get historyNoActiveTitle => '有効なチャットがありません';

  @override
  String get historyNoActiveSubtitle => 'すべてのチャットがアーカイブされています';

  @override
  String get historyViewArchived => 'アーカイブを表示';

  @override
  String get historyPinned => 'ピン留め';

  @override
  String get historyRecent => '最近';

  @override
  String get historyNewChat => '新しいチャット';

  @override
  String get historyFilterTitle => 'チャットを絞り込む';

  @override
  String get historyDateRange => '期間';

  @override
  String get historyAnytime => 'すべての期間';

  @override
  String get historyLast7Days => '過去 7 日間';

  @override
  String get historyLast30Days => '過去 30 日間';

  @override
  String get historyModelLabel => 'モデル';

  @override
  String get historyAllModels => 'すべてのモデル';

  @override
  String get historyTagLabel => 'タグ';

  @override
  String get historyAllTags => 'すべてのタグ';

  @override
  String get historyApply => '適用';

  @override
  String get historyChatOptions => 'チャットの操作';

  @override
  String get historyUnpinChat => 'ピン留めを解除';

  @override
  String get historyPinChat => 'ピン留め';

  @override
  String get historyChatUnpinned => 'ピン留めを解除しました';

  @override
  String get historyChatPinned => 'ピン留めしました';

  @override
  String get historyArchiveChat => 'チャットをアーカイブ';

  @override
  String get historyChatArchived => 'チャットをアーカイブしました';

  @override
  String get historyManageTags => 'タグを管理';

  @override
  String get historyRenameChat => 'チャット名を変更';

  @override
  String get historyDeleteChat => 'チャットを削除';

  @override
  String get historyChatTitleLabel => 'チャットタイトル';

  @override
  String get historySave => '保存';

  @override
  String get historyDeleteChatTitle => 'チャットを削除しますか？';

  @override
  String get historyDeleteChatBody => 'このチャットは完全に削除されます。';

  @override
  String get historyDelete => '削除';

  @override
  String get historyChatDeleted => 'チャットを削除しました';

  @override
  String get historyDeleteSelectedTitle => '選択したチャットを削除しますか？';

  @override
  String historyDeleteSelectedBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count件のチャットを削除しますか？この操作は取り消せません。',
      one: '$count件のチャットを削除しますか？この操作は取り消せません。',
    );
    return '$_temp0';
  }

  @override
  String get historyDeleteAll => 'すべて削除';

  @override
  String get historyChatsDeleted => 'チャットを削除しました';

  @override
  String get historySelectedChatsArchived => '選択したチャットをアーカイブしました';

  @override
  String get historyTagSelectedTitle => '選択したチャットにタグを付ける';

  @override
  String get historyTagNameLabel => 'タグ名';

  @override
  String get historySuggestions => '候補';

  @override
  String get historyRemoveTag => 'タグを削除';

  @override
  String get historyAddTag => 'タグを追加';

  @override
  String historyTagAdded(String tag) {
    return 'チャットにタグ「$tag」を追加しました';
  }

  @override
  String historyTagRemoved(String tag) {
    return 'チャットからタグ「$tag」を削除しました';
  }

  @override
  String get historyOpenChat => 'チャットを開く';

  @override
  String get onboardingWelcomeTitle => 'Blorple へようこそ';

  @override
  String get onboardingWelcomeBody =>
      'ネットワークを自分で管理できる、ローカル優先のアシスタントです。\n\nこの端末でモデルを動かすか、任意の Ollama または OpenAI 互換サーバーに接続できます。オンライン機能は必要に応じて有効化できます。';

  @override
  String get onboardingSetupTitle => 'セットアップとチャット';

  @override
  String get onboardingSetupBody =>
      '動作確認済みの端末内モデルを選ぶか、信頼できるコンピューター上の Ollama サーバーに接続してください。Android/Termux ビルドは実験的で、Ollama の公式サポート対象外です。\n\nモデル、システムプロンプト、テーマを変更して自分好みにカスタマイズできます。';

  @override
  String get onboardingPrivacyTitle => 'プライバシーと接続の管理';

  @override
  String get onboardingPrivacyBody =>
      'プライバシーの方針に合わせてネットワークの許可設定を構成してください。設定は後からいつでも変更できます。';

  @override
  String get onboardingAutoUpdateTitle => 'GitHub で自動的に更新を確認しますか？';

  @override
  String get onboardingAutoUpdateBody =>
      '新しいリリースを api.github.com に確認します。（既定: オフ）';

  @override
  String get onboardingOnlineModelsTitle => '任意のオンラインモデル検索を許可しますか？';

  @override
  String get onboardingOnlineModelsBody =>
      'Hugging Face でダウンロード可能な GGUF モデルを検索できるようになります。';

  @override
  String get onboardingStrictOfflineTitle => '厳格オフラインモードを有効にする';

  @override
  String get onboardingStrictOfflineBody =>
      'ループバック以外のすべてのネットワーク呼び出しをアプリ内でブロックします。';

  @override
  String get onboardingGetStarted => 'はじめる';

  @override
  String get onboardingNext => '次へ';

  @override
  String get setupTitle => '最初のモデルを入手';

  @override
  String get setupIntro =>
      'モデルとは AI 本体です。この端末で動かすか、自分で管理するサーバーに接続します。設定はいつでも変更できます。';

  @override
  String get setupNoFitMessage =>
      'この端末のメモリとストレージでは動作するカタログモデルがありません。自分のサーバーを使用するか、GGUF ファイルを読み込むことはできます。';

  @override
  String setupCatalogError(String error) {
    return 'モデルカタログを読み込めませんでした: $error';
  }

  @override
  String setupDownloadTitle(String name) {
    return '$name をダウンロードしますか？';
  }

  @override
  String setupDownloadBody(int sizeMb, String license) {
    return 'Hugging Face から $sizeMb MB をダウンロードし、公開されているサイズと SHA-256 で確認のうえ、この端末内にプライベートに保存します。従量制の回線では Wi-Fi をご利用ください。\n\nライセンス: $license。';
  }

  @override
  String get setupLicenseNotSupplied => 'カタログのメタデータに記載なし';

  @override
  String get setupDiscoveryOffTitle => 'モデルの検索はオフです';

  @override
  String get setupDiscoveryOffBody =>
      '厳格オフラインモードまたはオンラインモデル検索のスイッチがオンのため、カタログには接続しません。1 つ戻って設定を変更するか、GGUF ファイルを読み込むか、下記で自分のサーバーを使用してください。';

  @override
  String get setupFindTitle => 'この端末に合うモデルを探す';

  @override
  String get setupFindBody =>
      'Blorple が空きメモリとストレージを確認し、動作しそうなモデルを表示します。選択すると Hugging Face からダウンロードされます。個人情報は送信されません。';

  @override
  String get setupFindModels => 'モデルを探す';

  @override
  String get setupCheckingDevice => '端末とカタログを確認中…';

  @override
  String get setupCouldNotLoad => 'モデルを読み込めませんでした';

  @override
  String get setupUnknownError => '不明なエラーです。';

  @override
  String get setupTryAgain => '再試行';

  @override
  String get setupHeadsUp => 'ご注意';

  @override
  String setupDownloading(String name) {
    return '$name をダウンロード中';
  }

  @override
  String get setupModelGeneric => 'モデル';

  @override
  String get setupProgressStarting => '開始中…';

  @override
  String setupProgress(
    String phase,
    String percent,
    String downloaded,
    String total,
  ) {
    return '$phase · $percent% · $downloaded / $total MB';
  }

  @override
  String get setupCancelDownload => 'ダウンロードをキャンセル';

  @override
  String setupInstalled(String name) {
    return '$name の準備ができました';
  }

  @override
  String get setupModelFallbackTitle => 'モデル';

  @override
  String get setupInstalledBody =>
      'インストールされ、既定のモデルとして設定されました。「はじめる」をタップするとチャットが開きます。最初の返信ではモデルの読み込みに時間がかかる場合があります。';

  @override
  String get setupUnknown => '不明';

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
    return '$size · $license · $badge · この端末では読み込み確認前';
  }

  @override
  String setupDownloadModelTooltip(String name) {
    return '$name をダウンロード';
  }

  @override
  String get setupOtherWays => '他の開始方法';

  @override
  String get setupOwnServerTitle => '自分の Ollama または互換サーバーを使用';

  @override
  String get setupOwnServerSubtitle => 'プライバシーとネットワークでアドレスを設定';

  @override
  String get setupImportGguf => '手持ちの GGUF ファイルを読み込む';

  @override
  String get setupDecideLater => '後で決める';

  @override
  String get setupDecideLaterSubtitle => 'モデルが必要なときにチャットが案内します';

  @override
  String setupDownloadFailed(String error) {
    return 'ダウンロードが完了しませんでした: $error。インストールはされていません。再試行するか、別のモデルを選んでください。';
  }

  @override
  String get setupDownload => 'ダウンロード';

  @override
  String setupDeviceSummary(
    String totalRam,
    String freeRam,
    String freeStorage,
  ) {
    return 'この端末: RAM $totalRam（空き $freeRam）、ストレージ空き $freeStorage。';
  }

  @override
  String get setupPhaseDownloading => 'ダウンロード中';

  @override
  String get skillDetailsTitle => 'スキルの詳細';

  @override
  String get skillNotFound => 'スキルが見つかりません';

  @override
  String get skillDescription => '説明';

  @override
  String get skillSource => 'ソース';

  @override
  String get skillActive => '有効・実行中';

  @override
  String get skillDisabled => '無効／一時停止';

  @override
  String get skillInstructions => 'スキルの手順';

  @override
  String get cloudAgentEngineTitle => 'コーディングエンジン';

  @override
  String get cloudAgentLeavesPhone => '端末外へ送信';

  @override
  String get cloudAgentLocalTitle => 'ローカル（オンデバイス）';

  @override
  String get cloudAgentBridgeUpdateTitle => 'ブリッジを v1.1.0+ に更新';

  @override
  String get cloudAgentEgressFilterTitle => 'ベストエフォート送信フィルター';

  @override
  String get cloudAgentConsentConfirm => '同意して続行';

  @override
  String get cloudAgentKeepLocal => 'ローカルのみ';

  @override
  String get chatGptContinueButton => 'ChatGPT で続行';

  @override
  String get chatGptUsingPlanBadge => 'ChatGPT プランを使用中';

  @override
  String get chatGptManageUsage => '利用状況を管理';

  @override
  String get chatGptSignOut => 'サインアウト';

  @override
  String get backgroundTasksAgentCommands => 'エージェントコマンド';

  @override
  String get backgroundTasksStop => '停止';

  @override
  String get backgroundTasksStopTurn => 'ターンを停止';

  @override
  String get backgroundTasksStopTurnTitle => 'エージェントのターンを停止しますか？';

  @override
  String backgroundTasksStopTurnBody(String agent) {
    return 'このコマンドだけでなく、$agent の現在のターンが停止されます。';
  }

  @override
  String get backgroundTasksManagedByClaude => 'バックグラウンド（Claude が管理）';

  @override
  String get backgroundTasksInterrupted => '中断されました';

  @override
  String get backgroundTasksUnknown => '状態不明';

  @override
  String get backgroundTasksOpenInChat => 'チャットで開く';

  @override
  String get backgroundTasksOutputTruncated => '出力の末尾 512 KiB を表示しています。';

  @override
  String get bridgeStartButton => 'ブリッジを起動';

  @override
  String get bridgeStartCopied => '`blorple start` をコピーしました';

  @override
  String get bridgeUpdateRunCommand => 'ブリッジを更新：`blorple update` を実行';

  @override
  String get bridgeUpdateUseSetup =>
      'ブリッジを更新：セットアップコマンドを実行（1.3.0 未満には `blorple update` がありません）';

  @override
  String get bridgeUpdateCopyButton => '更新コマンドをコピー';

  @override
  String get bridgeUpdateCopied => '更新コマンドをコピーしました';

  @override
  String get bridgeCommandsDocTitle => 'ブリッジコマンド (blorple)';

  @override
  String get liteModeTitle => 'ライトモード';

  @override
  String get liteSuggestionTitle => 'ライトモードを試す';

  @override
  String get liteSuggestionTurnOn => 'オンにする';

  @override
  String get liteSuggestionDismiss => '今はしない';

  @override
  String liteOfferSmallestModel(String model) {
    return 'ローカルモデルがありません。$model を入手しますか？';
  }

  @override
  String get liteOfferDownloadAction => '入手';

  @override
  String get handoffSnapshotTitle => 'スナップショット';

  @override
  String get handoffGoal => '目標';

  @override
  String get handoffConstraints => '制約';

  @override
  String get handoffDecisions => '決定事項';

  @override
  String get handoffProgress => '進捗';

  @override
  String get handoffOpenQuestions => '未解決の質問';

  @override
  String get handoffSave => '保存';

  @override
  String get loadToolsWhenNeededTitle => '必要なときだけツールを読み込む';

  @override
  String get mcpToolPinnedBadge => '固定済み';

  @override
  String contextToolTokensSaved(String tokens) {
    return 'ツールトークンを $tokens 節約';
  }

  @override
  String get projectsTitle => 'プロジェクト';

  @override
  String get projectNew => '新規プロジェクト';

  @override
  String get projectEdit => 'プロジェクトを編集';

  @override
  String get projectDelete => 'プロジェクトを削除';

  @override
  String get projectDeleteTitle => 'プロジェクトを削除しますか？';

  @override
  String get projectDeleteChats => 'チャットを削除';

  @override
  String get projectDeleteFiles => 'ファイルを削除';

  @override
  String get projectTabChats => 'チャット';

  @override
  String get projectTabFiles => 'ファイル';

  @override
  String get projectTabMemory => 'メモリ';

  @override
  String get projectNewChat => 'プロジェクトで新規チャット';

  @override
  String get projectMoveChat => 'プロジェクトへ移動';

  @override
  String get projectNoneOption => 'プロジェクトなし';

  @override
  String get projectNameLabel => 'プロジェクト名';

  @override
  String get projectPersonaLabel => 'ペルソナ';

  @override
  String get projectModelLabel => 'デフォルトモデル';

  @override
  String get projectNoDefault => 'デフォルト';

  @override
  String get projectRerollAvatar => 'アバターを変更';

  @override
  String get projectAddFile => 'ファイルを追加';

  @override
  String get projectAssignExistingFile => 'ファイルをリンク';

  @override
  String get projectRemoveFromProject => 'プロジェクトから外す';

  @override
  String get projectNoChats => 'チャットはありません';

  @override
  String get projectNoFiles => 'ファイルはありません';

  @override
  String get projectMemoryHint => 'プロジェクトメモリ…';

  @override
  String get projectSave => '保存';

  @override
  String get projectCreate => '作成';

  @override
  String get automationsTitle => 'オートメーション';

  @override
  String get automationNew => '新規オートメーション';

  @override
  String get automationEdit => 'オートメーションを編集';

  @override
  String get automationDelete => 'オートメーションを削除';

  @override
  String get automationDeleteTitle => 'オートメーションを削除しますか？';

  @override
  String get automationEmpty => 'オートメーションはありません';

  @override
  String get automationNameLabel => '名前';

  @override
  String get automationSourceLabel => 'ソース';

  @override
  String get automationSourceUrl => 'URL';

  @override
  String get automationSourceRss => 'フィード';

  @override
  String get automationSourceProjectFiles => 'プロジェクトファイル';

  @override
  String get automationSourceNotes => 'メモ';

  @override
  String get automationUrlLabel => 'URL';

  @override
  String get automationAllNotes => 'すべてのメモ';

  @override
  String get automationNoteLabel => 'メモ';

  @override
  String get automationPromptLabel => '指示';

  @override
  String get automationScheduleLabel => 'スケジュール';

  @override
  String get automationScheduleHourly => '1時間';

  @override
  String get automationScheduleSixHours => '6時間';

  @override
  String get automationScheduleDaily => '毎日';

  @override
  String get automationWifiOnly => 'Wi-Fi のみ';

  @override
  String get automationAutoRun => '起動時に実行';

  @override
  String get automationCheckNow => '今すぐ確認';

  @override
  String get automationRunNow => '今すぐ実行';

  @override
  String get automationOpenChat => 'チャットを開く';

  @override
  String get automationHistory => '履歴';

  @override
  String get automationNoHistory => '確認履歴はありません';

  @override
  String automationStatusQueued(int count) {
    return '$count 件待機中';
  }

  @override
  String get automationStatusUnchanged => '変更なし';

  @override
  String get automationStatusBlocked => 'オフライン';

  @override
  String get automationStatusError => 'エラー';

  @override
  String get automationStatusDone => '完了';

  @override
  String get errorLogTitle => 'エラーログ';

  @override
  String get errorLogExport => 'ログをエクスポート';

  @override
  String get errorLogClearTooltip => 'ログを消去';

  @override
  String get errorLogClearTitle => 'エラーログを消去しますか？';

  @override
  String get errorLogClearDescription => '保存された診断記録がすべて削除されます。';

  @override
  String get errorLogClear => '消去';

  @override
  String get errorLogCleared => 'エラーログを消去しました';

  @override
  String get errorLogSeverity => '重大度';

  @override
  String get errorLogCategory => 'カテゴリ';

  @override
  String get errorLogAllSeverities => 'すべての重大度';

  @override
  String get errorLogAllCategories => 'すべてのカテゴリ';

  @override
  String get errorLogEmpty => 'エラーの記録はありません';

  @override
  String get errorLogEmptyHint => '対応が必要な場合は、ここに診断情報が表示されます。';

  @override
  String get errorLogAll => 'すべて';

  @override
  String get errorLogTime => '時刻';

  @override
  String get errorLogDetails => '詳細';

  @override
  String get errorLogSuggestedFix => '推奨される対処方法';

  @override
  String get errorLogStackTrace => 'スタックトレース';

  @override
  String get errorLogClose => '閉じる';

  @override
  String get errorLogInfo => '情報';

  @override
  String get errorLogWarning => '警告';

  @override
  String get errorLogError => 'エラー';

  @override
  String get errorLogCritical => '重大';

  @override
  String get errorLogConnection => '接続';

  @override
  String get errorLogModelLoading => 'モデルの読み込み';

  @override
  String get errorLogInference => '推論';

  @override
  String get errorLogStorage => 'ストレージ';

  @override
  String get errorLogNetwork => 'ネットワーク';

  @override
  String get errorLogPermission => '権限';

  @override
  String get reportBugTitle => 'バグを報告';

  @override
  String get reportBugPrompt => '何が起きましたか？';

  @override
  String get reportBugOpenGithub => 'GitHub で Issue を作成';

  @override
  String get reportBugShareLog => 'エラーログを付けて共有';

  @override
  String get cloudTitle => 'Supabase バックアップ';

  @override
  String get cloudQuestion => 'Supabase プロジェクトをお持ちですか？';

  @override
  String get cloudYesConnect => 'はい、接続する';

  @override
  String get cloudCreateProject => '無料プロジェクトを作成';

  @override
  String get cloudAutomatic => '自動';

  @override
  String get cloudByHand => '手動';

  @override
  String get cloudProjectUrl => 'プロジェクト URL';

  @override
  String get cloudPublishableKey => '公開可能キー';

  @override
  String get cloudCopySql => 'SQL をコピー';

  @override
  String get cloudSqlCopied => 'SQL をコピーしました';

  @override
  String get cloudOpenSqlEditor => 'SQL エディタを開く';

  @override
  String get cloudAccessToken => 'アクセストークン';

  @override
  String get cloudTokenNote => '設定時に一度だけ使用し、保存しません。';

  @override
  String get cloudCreateToken => 'トークンを作成';

  @override
  String get cloudSkipConfirmation => 'メール確認を省略';

  @override
  String get cloudConnect => '接続';

  @override
  String get cloudLogIn => 'ログイン';

  @override
  String get cloudSignUp => '新規登録';

  @override
  String get cloudEmail => 'メール';

  @override
  String get cloudPassword => 'パスワード';

  @override
  String get cloudOtherProject => '別のプロジェクトを使う';

  @override
  String get cloudChecking => '変更を確認中';

  @override
  String cloudRestoring(String what) {
    return '復元中：$what';
  }

  @override
  String cloudBackingUp(String what) {
    return 'バックアップ中：$what';
  }

  @override
  String get cloudNotYet => 'まだバックアップなし';

  @override
  String cloudBackedUp(String when) {
    return 'バックアップ済み $when';
  }

  @override
  String get cloudBringBack => '元に戻す';

  @override
  String get cloudDeleteToo => 'バックアップからも削除';

  @override
  String cloudFilesTooLarge(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 個のファイルは大きすぎてバックアップできません',
    );
    return '$_temp0';
  }

  @override
  String get cloudContinue => '続ける';

  @override
  String get cloudBackUpNow => '今すぐバックアップ';

  @override
  String get cloudAutomaticBackup => '自動バックアップ';

  @override
  String get cloudUnlockKeys => '保存した API キーのロック解除';

  @override
  String get cloudViewData => 'Supabase でデータを見る';

  @override
  String get cloudSignOut => 'ログアウト';

  @override
  String get cloudSignOutMessage =>
      'チャットはこの端末に残ります。Supabase プロジェクトも保存されるので、次回はパスワードだけでログインできます。';

  @override
  String get cloudDisconnect => 'プロジェクトの接続を解除';

  @override
  String get cloudDisconnectMessage =>
      'この端末からプロジェクトの情報を消します。バックアップと端末内のデータは残ります。';

  @override
  String get cloudCancel => 'キャンセル';

  @override
  String get cloudDelete => '削除';

  @override
  String cloudMassDeleteTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'バックアップから $count 件を削除しますか？',
    );
    return '$_temp0';
  }

  @override
  String get cloudMassDeleteMessage => 'この端末からはすでに消えています。削除すると元に戻せません。';

  @override
  String get cloudOtherAccountTitle => '別のアカウント';

  @override
  String get cloudOtherAccountMessage =>
      'この端末は別のアカウントにバックアップされていました。続けると、端末内のすべてを今ログインしたアカウントに追加します。';

  @override
  String get cloudUnlock => 'ロック解除';

  @override
  String get cloudOldPassword => '以前のパスワード';

  @override
  String get cloudReplaceKeys => '新しいキーでやり直す';

  @override
  String get cloudReplaceKeysMessage =>
      '以前のパスワードで保存した API キーは削除されます。この端末のキーは保存し直します。';

  @override
  String get cloudStepChats => 'チャット';

  @override
  String get cloudStepCode => 'Code セッション';

  @override
  String get cloudStepDocuments => 'ドキュメント';

  @override
  String get cloudStepFiles => 'ファイル';

  @override
  String get cloudStepSettings => '設定';

  @override
  String get cloudStepOther => 'その他';

  @override
  String get cloudErrorUrl => 'Supabase プロジェクトのアドレスではありません。';

  @override
  String get cloudErrorKey => 'このプロジェクトのキーではありません。公開可能キーを使ってください。';

  @override
  String get cloudErrorSecretKey =>
      'これはシークレットキーです。プロジェクト全体にアクセスできるため、Blorple では使えません。公開可能キーを使ってください。';

  @override
  String get cloudErrorUnreachable => 'Supabase プロジェクトから応答がありません。接続を確認してください。';

  @override
  String get cloudErrorBlocked =>
      '厳格オフラインモードがブロックしています。プライバシーとネットワークでオフにしてください。';

  @override
  String get cloudErrorPaused =>
      'Supabase プロジェクトは一時停止中です。Supabase のダッシュボードで再開してください。';

  @override
  String get cloudErrorSetup =>
      'Blorple のテーブルがありません。プロジェクトで SQL を実行してから、もう一度お試しください。';

  @override
  String get cloudErrorUpdate => 'このバックアップは新しいバージョンで作られました。Blorple を更新してください。';

  @override
  String get cloudErrorToken =>
      'Supabase がこのトークンを拒否しました。このプロジェクトのデータベース、認証設定、API キーへのアクセスが必要です。';

  @override
  String get cloudErrorPassword => 'メールまたはパスワードが違います。';

  @override
  String get cloudErrorEmailTaken => 'このメールは登録済みです。ログインしてください。';

  @override
  String get cloudErrorEmail => 'メールアドレスを確認してください。';

  @override
  String get cloudErrorConfirm =>
      '先にメールを確認してからログインしてください。省略するには、プロジェクトの認証設定で「Confirm email」をオフにします。';

  @override
  String get cloudErrorWeak => 'もっと長いパスワードにしてください。';

  @override
  String get cloudErrorSignups => 'プロジェクトの認証設定で新規登録がオフになっています。';

  @override
  String get cloudErrorSession => 'もう一度ログインしてください。';

  @override
  String get cloudErrorFull => 'Supabase プロジェクトの容量がいっぱいです。';

  @override
  String get cloudErrorRate => 'Supabase が混み合っています。まもなく再試行します。';

  @override
  String get cloudErrorVault => 'これらのキーは以前のパスワードでロックされています。';

  @override
  String get cloudErrorMassDelete =>
      'この端末から多くの項目が消えています。バックアップからはまだ何も削除していません。';

  @override
  String get cloudErrorServer =>
      'Supabase プロジェクトで問題が発生しました。詳細はエラーログと Supabase にあります。';

  @override
  String get showPassword => '表示';

  @override
  String get hidePassword => '非表示';

  @override
  String get connectorsSheetTitle => 'コネクタ';

  @override
  String get connectorsAdd => '追加';

  @override
  String get connectorsOffline => '完全オフラインがオンです。';

  @override
  String get connectorOther => '別の MCP サーバー';

  @override
  String get connectorSignIn => 'ログイン';

  @override
  String get connectorSignOut => 'ログアウト';

  @override
  String get connectorConnect => '接続';

  @override
  String get connectorDismiss => '閉じる';

  @override
  String get connectorGetToken => 'トークンを取得';

  @override
  String get connectorReads => '確認なしで読み取る';

  @override
  String connectorNeedsSignIn(String name) {
    return '$name へのログインが必要です';
  }

  @override
  String connectorNotConnected(String name) {
    return '$name は接続されていません';
  }

  @override
  String connectorToolCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ツール $count 個',
    );
    return '$_temp0';
  }

  @override
  String get connectorsConnectService => 'サービスを接続';

  @override
  String get connectorFolders => 'スマホのフォルダ';

  @override
  String get connectorFolderAdd => 'スマホのフォルダ';

  @override
  String get connectorFolderRemove => 'フォルダを外す';

  @override
  String get connectorFolderMissing => '見つかりません';

  @override
  String get mcpProgramTitle => 'デバイス上のプログラム';

  @override
  String get mcpProgramCommand => 'コマンドまたはJSON設定';

  @override
  String get mcpProgramName => '名前';

  @override
  String get mcpProgramVariables => '環境変数';

  @override
  String get mcpProgramDevice => 'デバイス';

  @override
  String get mcpProgramReview => '確認';

  @override
  String get mcpProgramRemove => '削除';

  @override
  String get mcpProgramBack => '戻る';

  @override
  String get mcpProgramRun => '許可して実行';

  @override
  String get mcpProgramStarting => '起動中…';

  @override
  String get mcpProgramDone => '完了';

  @override
  String get mcpProgramPair => 'デバイスを接続';

  @override
  String get mcpProgramNeedsDevice => 'CodeでTermuxまたはパソコンを接続してください。';

  @override
  String mcpProgramRunTitle(String device) {
    return '$deviceで実行しますか?';
  }

  @override
  String mcpProgramWarning(String device) {
    return '$device上であなたのユーザーとしてファイルを読み、通信できます。信頼できるプログラムだけを実行してください。';
  }

  @override
  String get usageTitle => '使用量';

  @override
  String get usageRefresh => '使用量を更新';

  @override
  String get usageLimitsTab => '上限';

  @override
  String get usageModelsTab => 'モデル別';

  @override
  String get usageNoDevice => 'デバイスが接続されていません';

  @override
  String get usageConnectDevice => 'デバイスを接続';

  @override
  String get usageNoAgents => 'このデバイスにコーディングエージェントはありません';

  @override
  String get usageNoTokens => 'この期間に使用したトークンはありません';

  @override
  String get usageToday => '今日';

  @override
  String usageDays(int count) {
    return '$count日間';
  }

  @override
  String usageHours(int count) {
    return '$count時間';
  }

  @override
  String get usageDaily => '1日';

  @override
  String get usageWeekly => '1週間';

  @override
  String get usageMonthly => '1か月';

  @override
  String get usageLimit => '上限';

  @override
  String usageLeft(int percent) {
    return '残り$percent%';
  }

  @override
  String usageResetsIn(String time) {
    return '$time後にリセット';
  }

  @override
  String get usageHasReset => 'リセット済みです。更新して確認してください。';

  @override
  String usageChecked(String time) {
    return '確認: $time';
  }

  @override
  String get usageJustNow => 'たった今';

  @override
  String usageAgo(String time) {
    return '$time前';
  }

  @override
  String usageSpanDaysHours(int days, int hours) {
    return '$days日$hours時間';
  }

  @override
  String usageSpanDays(int days) {
    return '$days日';
  }

  @override
  String usageSpanHoursMinutes(int hours, int minutes) {
    return '$hours時間$minutes分';
  }

  @override
  String usageSpanHours(int hours) {
    return '$hours時間';
  }

  @override
  String usageSpanMinutes(int minutes) {
    return '$minutes分';
  }

  @override
  String usageTokens(String count) {
    return '$countトークン';
  }

  @override
  String usageInput(String count) {
    return '入力 $count';
  }

  @override
  String usageOutput(String count) {
    return '出力 $count';
  }

  @override
  String usageCached(String count) {
    return 'キャッシュ $count';
  }

  @override
  String get usageNoPlan => 'このサインインにはプランの上限がありません';

  @override
  String get usageNotReported => '上限を報告しません';

  @override
  String get usageSignIn => '上限を見るにはこのエージェントにサインインしてください';

  @override
  String usageNoModelCounts(String name) {
    return '$nameはモデル別のトークンを報告しません';
  }

  @override
  String get usageStrictOffline => '厳格オフラインモードがオンのため、上限は確認していません';

  @override
  String usageUnreachable(String name) {
    return '$nameに接続できませんでした';
  }

  @override
  String get usageUpdateBridge => '使用量を見るにはブリッジを更新してください';

  @override
  String get serverAllowedDevices => '許可するデバイス';

  @override
  String get connectDeviceTitle => 'デバイスを接続';

  @override
  String get connectDeviceScanHint => 'スキャンすると別のデバイスのブラウザでチャットできます';

  @override
  String get connectDeviceNotEncrypted => 'ネットワーク内の通信は暗号化されません';

  @override
  String get connectDeviceQrLabel => 'アドレスとキーの QR コード';

  @override
  String get connectDeviceAddress => 'アドレス';

  @override
  String get connectDeviceKey => 'API キー';

  @override
  String get connectDeviceVariables => '環境変数';

  @override
  String get connectDeviceCopySettings => '設定をコピー';

  @override
  String get connectDeviceCopied => 'コピーしました';

  @override
  String get connectDeviceRecent => '最近のデバイス';

  @override
  String get connectDeviceBlocked => 'ブロック済み';

  @override
  String get connectDeviceNoNetwork => '先に Wi-Fi に接続してください';

  @override
  String get replySettingsTitle => '応答設定';

  @override
  String get replySettingsAdvanced => '詳細設定';

  @override
  String get replySettingsReset => 'リセット';

  @override
  String get replySettingsMinP => 'Min-P';

  @override
  String get replySettingsTopK => 'Top-K';

  @override
  String get replySettingsRepeatPenalty => '繰り返しペナルティ';

  @override
  String get replySettingsPresencePenalty => '出現ペナルティ';

  @override
  String get replySettingsFrequencyPenalty => '頻度ペナルティ';

  @override
  String get replySettingsSeed => 'シード';

  @override
  String get replySettingsMaxTokens => '最大トークン数';

  @override
  String get replySettingsUnsupported => 'サンプリング設定はこのモデル側で管理されています。';

  @override
  String get replySettingsApply => '適用';

  @override
  String get chatTemplateLabel => 'チャットテンプレート';

  @override
  String get chatTemplateFromFile => 'ファイルから';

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
  String get chatTemplatePlain => 'プレーン補完';

  @override
  String get chatTemplateOverrideWarning => 'テンプレートが合わないと応答品質が下がります。';

  @override
  String get lorebooksTitle => 'ロアブック';

  @override
  String get lorebooksEmpty => 'ロアブックはまだありません';

  @override
  String get lorebooksCreate => 'ロアブックを作成';

  @override
  String get lorebooksImport => 'ロアブックをインポート';

  @override
  String get lorebooksEdit => 'ロアブックを編集';

  @override
  String get lorebooksDelete => 'ロアブックを削除';

  @override
  String get lorebooksDeleteTitle => 'ロアブックを削除しますか？';

  @override
  String lorebooksDeleteMessage(String name) {
    return '「$name」とすべての項目を削除しますか？';
  }

  @override
  String get lorebooksNameLabel => '名前';

  @override
  String get lorebooksScanDepth => 'スキャン深度';

  @override
  String get lorebooksBudgetPercent => 'トークン上限';

  @override
  String get lorebooksRecursive => '再帰スキャン';

  @override
  String lorebooksEntryCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count件の項目',
      one: '1件の項目',
    );
    return '$_temp0';
  }

  @override
  String get lorebooksEntriesEmpty => '項目はまだありません';

  @override
  String get lorebooksAddEntry => '項目を追加';

  @override
  String get lorebooksEditEntry => '項目を編集';

  @override
  String get lorebooksDeleteEntryTitle => '項目を削除しますか？';

  @override
  String get lorebooksDeleteEntryMessage => 'このロアブック項目を削除しますか？';

  @override
  String get lorebooksEntryKeys => 'キー';

  @override
  String get lorebooksEntryContent => 'テキスト';

  @override
  String get lorebooksEntryConstant => '常に有効';

  @override
  String get lorebooksEntryOrder => '順序';

  @override
  String get lorebooksEntryTitle => 'タイトル';

  @override
  String get lorebooksEntrySecondaryKeys => '補助キー';

  @override
  String get lorebooksEntrySelectiveLogic => '補助条件';

  @override
  String get lorebooksEntryCaseSensitive => '大文字小文字を区別';

  @override
  String get lorebooksEntryMatchWholeWords => '単語単位で一致';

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
    return '「$name」をインポートしました';
  }

  @override
  String get lorebooksLinkedSection => 'リンク済みのロアブック';

  @override
  String get lorebooksManage => 'ロアブックを管理';

  @override
  String get lorebooksSave => '保存';

  @override
  String get lorebooksDeleteAction => '削除';

  @override
  String get ragSearchOptionsTitle => '検索オプション';

  @override
  String get ragSearchSourcesLabel => '検索対象';

  @override
  String get ragSourceDocuments => 'ドキュメント';

  @override
  String get ragSourceMemories => 'メモリ';

  @override
  String get ragSourceBoth => '両方';

  @override
  String get ragQueryRewriteTitle => 'クエリ書き換え';

  @override
  String get ragHydeTitle => '仮想回答 (HyDE)';

  @override
  String get ragListwiseRerankTitle => 'リストワイズ再ランキング';

  @override
  String get ragReindexDocuments => 'ドキュメントを再インデックス';

  @override
  String get ragReindexDocument => '再インデックス';

  @override
  String ragReindexDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件のドキュメントを再インデックスしました',
      zero: 'すべてのドキュメントは最新です',
    );
    return '$_temp0';
  }

  @override
  String get ragNeedsReview => '要確認';

  @override
  String get ragOcrConfidenceSection => 'ページごとの OCR 信頼度';

  @override
  String ragOcrPageConfidence(int page, int percent) {
    return '$page ページ: $percent%';
  }

  @override
  String get ragOcrConfidenceUnavailable => 'ページごとの OCR 信頼度は報告されませんでした。';

  @override
  String get ragIndexingCancelled => 'ドキュメントのインデックス作成をキャンセルしました。';

  @override
  String get ragCancelIndexing => 'キャンセル';

  @override
  String get ragEditMemoryTitle => 'メモリを編集';

  @override
  String get ragSaveChanges => '保存';

  @override
  String get replyVersionPrevious => '前のバージョン';

  @override
  String get replyVersionNext => '次のバージョン';

  @override
  String replyVersionCounter(int current, int total) {
    return 'バージョン $current / $total';
  }

  @override
  String get replyRegenerate => '再生成';

  @override
  String get replyDeleteVersion => 'このバージョンを削除';

  @override
  String get replyMoreActions => '返信のその他の操作';

  @override
  String get temporaryChat => '一時チャット';

  @override
  String get temporaryChatBadge => '一時';

  @override
  String get temporaryChatTurnOff => '一時チャットを終了';

  @override
  String get temporaryChatEmptyHint => '履歴にもメモリにも保存されません。';

  @override
  String get temporaryChatKeep => 'チャットを保存';

  @override
  String get temporaryChatLeaveTitle => '一時チャットを離れますか？';

  @override
  String get temporaryChatLeaveBody => 'このチャットは保存されていません。履歴に残すか削除するか選んでください。';

  @override
  String get temporaryChatDelete => '削除';

  @override
  String get modelFitFilterChip => 'この端末に合う';

  @override
  String get modelFitSortOption => 'この端末に合う順';

  @override
  String get modelFitBadgeFits => '適合（推定）';

  @override
  String get modelFitBadgeTight => 'ぎりぎり（推定）';

  @override
  String get modelFitBadgeTooLarge => '大きすぎ（推定）';

  @override
  String get modelFitBadgeUnknown => '不明';

  @override
  String get modelFitEstimateNote => 'ファイルサイズと端末のRAMに基づく推定です。';

  @override
  String get storageTitle => 'ストレージ';

  @override
  String get storageFreeSpace => '空き容量';

  @override
  String get storageFreeSpaceUnknown => '不明';

  @override
  String get storageModelsUsed => 'モデル';

  @override
  String get storageLeftoversSection => '残っている途中ダウンロード';

  @override
  String get storageInstalledSection => 'インストール済みモデル';

  @override
  String get storageNoModels => '保存されたモデルはありません';

  @override
  String get storageQuantUnknown => '量子化不明';

  @override
  String get storageVerified => '検証済み';

  @override
  String get storageHashAvailable => '未検証';

  @override
  String get storageNoHashKnown => 'ハッシュ不明';

  @override
  String get storageChecksumMismatch => 'チェックサム不一致';

  @override
  String get storageVerifyFile => 'ファイルを検証';

  @override
  String get storageVerifying => '検証中…';

  @override
  String get storageVerifyPassed => 'SHA-256を検証しました';

  @override
  String get storageVerifyFailed => 'SHA-256が一致しません — ファイルが不完全か破損している可能性があります';

  @override
  String get storageVerifyNoHash => 'このファイルの信頼できるSHA-256ハッシュは不明です';

  @override
  String storageVerifyError(String error) {
    return '検証に失敗しました: $error';
  }

  @override
  String storageDeleteModelTitle(String name) {
    return '$nameを削除しますか？';
  }

  @override
  String storageDeleteModelBody(String size) {
    return '端末ストレージから$sizeを削除します。';
  }

  @override
  String get storageDeleteLeftoverTitle => '途中ファイルを削除しますか？';

  @override
  String storageDeleteLeftoverBody(String name, String size) {
    return '残っているファイル $name（$size）を削除します。';
  }

  @override
  String get storageDeleteAllLeftovers => 'すべて整理';

  @override
  String get storageDeleteAllLeftoversTitle => '残っている途中ファイルをすべて削除しますか？';

  @override
  String storageDeleteAllLeftoversBody(int count, String size) {
    return '$count件の途中ファイル（$size）を削除します。';
  }

  @override
  String get storageDeleteAction => '削除';

  @override
  String storageDeletedMessage(String name) {
    return '$nameを削除しました';
  }

  @override
  String get abiUnsupportedTitle => '端末内モデルは利用できません';

  @override
  String abiUnsupportedBody(String abi) {
    return 'この端末（$abi）にはローカルモデル実行環境がありません。代わりにOllamaやOpenAI互換サーバーなどのリモートプロバイダーをご利用ください。';
  }

  @override
  String get abiCactusUnsupportedTitle => 'Cactus実行環境は利用できません';

  @override
  String abiCactusUnsupportedBody(String abi) {
    return 'この端末（$abi）にはCactus実行環境が含まれていません。GGUFモデルをダウンロードするか、リモートプロバイダーをご利用ください。';
  }

  @override
  String get abiOpenProvidersAction => 'プロバイダーを開く';

  @override
  String get ollamaTreatAsVisionTitle => 'ビジョンモデルとして扱う';

  @override
  String get ollamaVisionSetByYou => '手動設定';

  @override
  String get ollamaVisionSetByYouNotice => 'あなたがビジョンを有効にしました（Ollamaによる未検証）。';

  @override
  String get ollamaVisionBadge => 'ビジョン · 手動設定';

  @override
  String get ragIndexAgain => '再インデックス';

  @override
  String ragDocumentsNeedReindex(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count件のドキュメントを再インデックスする必要があります',
    );
    return '$_temp0';
  }

  @override
  String get ragEmbedderMissingNotice =>
      '埋め込みモデルがインストールされていません。ダウンロードされるまでキーワード検索を使用します。';

  @override
  String ragEmbedderBrokenNotice(String error) {
    return '埋め込みモデルを実行できませんでした（$error）。代わりにキーワード検索を使用します。';
  }

  @override
  String get ragConnectionsTitle => 'つながり';

  @override
  String ragConnectionsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count件のつながり',
    );
    return '$_temp0';
  }

  @override
  String ragConnectionsFull(int count) {
    return '$count件のつながり（上限に達しました）';
  }

  @override
  String get ragConnectionsNeedModel => 'この端末にあるチャットモデルが必要です';

  @override
  String get voiceTitle => '音声';

  @override
  String get voiceReadRepliesAloud => '返信を読み上げる';

  @override
  String get voicePickerLabel => '音声';

  @override
  String get voiceAutomatic => '自動';

  @override
  String get voiceNeedsInternet => 'インターネットが必要';

  @override
  String get voiceNeuralGroup => 'ニューラル音声';

  @override
  String get voiceSpeedLabel => '速度';

  @override
  String get voiceListen => '試聴';

  @override
  String get voiceStop => '停止';

  @override
  String get voiceReadAloudTooltip => '読み上げる';

  @override
  String get voiceStopReadingTooltip => '読み上げを停止';

  @override
  String get voiceSampleSentence => 'Blorpleはこのように返信を読み上げます。';

  @override
  String get providerInputPriceLabel => '入力100万トークンあたりの価格（USD・任意）';

  @override
  String get providerOutputPriceLabel => '出力100万トークンあたりの価格（USD・任意）';

  @override
  String get providerPriceInvalidError => '0以上の有効な価格を入力してください。';

  @override
  String get usageRemoteProviders => 'リモートプロバイダー';

  @override
  String get usageMonthLabel => '月';

  @override
  String usageTokensInOut(String input, String output) {
    return '入力 $input · 出力 $output';
  }

  @override
  String usageAboutCost(String amount) {
    return '約 $amount';
  }

  @override
  String usageRepliesWithoutCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'カウントなしの返信 $count件',
    );
    return '$_temp0';
  }

  @override
  String get usageClearAction => '消去';

  @override
  String get usageClearTitle => 'リモート使用量を消去しますか？';

  @override
  String get usageClearBody => 'この端末に記録されたリモートプロバイダーのトークン数とコストを削除します。';

  @override
  String get audioWorkspace => 'オーディオワークスペース';

  @override
  String get audioSource => '録音';

  @override
  String get audioRecord => '録音する';

  @override
  String get audioUpload => 'ファイルを選ぶ';

  @override
  String get audioResume => '再開';

  @override
  String get audioPause => '一時停止';

  @override
  String get audioPlay => '再生';

  @override
  String get audioStopSave => '停止して保存';

  @override
  String get audioDiscard => 'キャンセルして削除';

  @override
  String get audioRename => '名前を変更';

  @override
  String get audioReplace => '別のものを選ぶ';

  @override
  String get transcribe => '文字起こし';

  @override
  String get transcriptLanguage => '話されている言語';

  @override
  String get transcriptLanguageAuto => '自動検出';

  @override
  String get transcriptModel => '音声認識モデル';

  @override
  String get transcriptModelSetup => '音声認識モデルをダウンロード';

  @override
  String transcriptModelWhy(String model) {
    return '$model はこのスマートフォン上で音声を文字にします。録音がアップロードされることはありません。';
  }

  @override
  String get transcripts => '文字起こし一覧';

  @override
  String get transcriptGone => 'この文字起こしは削除されました。';

  @override
  String get transcriptReading => '録音を読み込み中';

  @override
  String transcriptProgress(String done, String total) {
    return '$done / $total';
  }

  @override
  String transcriptStoppedAt(String time) {
    return '$time で停止';
  }

  @override
  String get transcriptContinue => '続ける';

  @override
  String get transcriptBusy => '別の録音を文字起こし中です。';

  @override
  String get transcriptProblemMissing => '録音はこのスマートフォンにもうありません。文字は残っています。';

  @override
  String get transcriptProblemNoSound => 'このファイルには音声がありません。';

  @override
  String get transcriptProblemUnsupported => 'このスマートフォンではこの種類の音声ファイルを読めません。';

  @override
  String get transcriptProblemTooLong => '録音は最長 4 時間までです。';

  @override
  String get transcriptProblemBroken => 'この音声ファイルは壊れています。';

  @override
  String get transcriptProblemNoSpeech => 'この録音に話し声は見つかりませんでした。';

  @override
  String get transcriptProblemNoModel => '音声認識モデルがこのスマートフォンにありません。';

  @override
  String get transcriptProblemReplyRunning => 'チャットの返信が終わってから続けてください。';

  @override
  String get transcriptProblemLowMemory =>
      'この音声認識モデルに必要な空きメモリがありません。他のアプリを閉じるか、小さいモデルを選んでください。';

  @override
  String get transcriptProblemEngine => '音声認識モデルが失敗しました。ここまでの内容は残っています。';

  @override
  String get transcriptNotUnderstood => '聞き取れませんでした';

  @override
  String get transcriptSpeakerChange => '話者の交代（推測）';

  @override
  String get transcriptGuessSpeakers => '話者の交代を推測';

  @override
  String get transcriptHideSpeakers => '話者の交代を隠す';

  @override
  String get transcriptSearch => '本文を検索';

  @override
  String get transcriptEdit => 'テキストを編集';

  @override
  String get transcriptEditDone => '編集を終える';

  @override
  String get transcriptMore => 'その他';

  @override
  String get transcriptCopy => 'コピー';

  @override
  String get transcriptCopied => 'コピーしました';

  @override
  String get transcriptShare => '共有';

  @override
  String get transcriptSaveFile => 'ファイルとして保存';

  @override
  String get transcriptFormatText => 'テキスト';

  @override
  String get transcriptFormatSubtitles => '字幕 (SRT)';

  @override
  String get transcriptAgain => 'もう一度文字起こし';

  @override
  String get transcriptAgainMessage => 'テキストは書き直され、編集内容は失われます。';

  @override
  String get transcriptDelete => '削除';

  @override
  String get transcriptDeleteMessage => '文字と録音がこのスマートフォンから削除されます。';

  @override
  String get transcriptDeleteKnowledge => 'ナレッジベースからも削除しますか？';

  @override
  String get transcriptKeep => '残す';

  @override
  String get transcriptNotes => 'メモ';

  @override
  String get transcriptNotesCreate => 'メモを作成';

  @override
  String get transcriptNotesAgain => 'メモを書き直す';

  @override
  String get transcriptNotesActions => 'やること';

  @override
  String transcriptNotesPart(int part, int parts) {
    return 'メモを作成中（$part/$parts）';
  }

  @override
  String get transcriptNotesFailed => 'メモを作成できませんでした。';

  @override
  String get transcriptNotesNoModel => '先にチャットモデルを選んでください。';

  @override
  String transcriptNotesRemote(String model) {
    return 'テキストを $model に送信しますか？';
  }

  @override
  String get transcriptNotesRemoteMessage =>
      'このモデルはこのスマートフォンでは動作しません。文字起こし全体が外部に送られます。';

  @override
  String get transcriptNotesSend => '送信';

  @override
  String get transcriptKnowledgeAdd => 'ナレッジに追加';

  @override
  String get transcriptKnowledgeUpdate => 'ナレッジを更新';

  @override
  String get transcriptKnowledgeAdded => 'ナレッジベースに追加しました';

  @override
  String get transcriptBack10 => '10 秒戻る';

  @override
  String get transcriptForward10 => '10 秒進む';

  @override
  String transcriptOpenAt(String time) {
    return '$time から録音を開く';
  }

  @override
  String get transcriptSave => '保存';

  @override
  String get computersTitle => 'コンピューター';

  @override
  String get computersEmpty => 'コンピューターはまだありません';

  @override
  String get computersEmptyHint =>
      'コンピューターで「blorple share-models」を実行し、表示されたコードをスキャンしてください';

  @override
  String get computersScan => 'コードをスキャン';

  @override
  String get computersPaste => 'リンクを貼り付け';

  @override
  String get computersFind => 'このネットワークで探す';

  @override
  String get computersStop => '停止';

  @override
  String get computersFound => 'このネットワーク上';

  @override
  String get computersNoneFound => 'モデルサーバーは見つかりませんでした';

  @override
  String get computersConnected => '接続済み';

  @override
  String get computersUnreachable => '応答なし';

  @override
  String get computersPairAgain => '再ペアリングが必要';

  @override
  String get computersPair => 'ペアリング';

  @override
  String get computersPaired => 'ペアリング済み';

  @override
  String get computersNoCode => 'この写真に QR コードがありません';

  @override
  String get computersWrongCode => 'コンピューター用のコードではありません';

  @override
  String get computersOtherCode => '別のコンピューターのコードです';

  @override
  String get computersLink => 'リンク';

  @override
  String computersEncrypted(String fingerprint) {
    return '暗号化 · $fingerprint';
  }

  @override
  String get computersNotEncrypted =>
      '暗号化されません。このネットワークの他の人にメッセージを読まれる可能性があります';

  @override
  String computersModelCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'モデル $count 個',
      zero: 'モデルなし',
    );
    return '$_temp0';
  }

  @override
  String get computersName => '名前';

  @override
  String get computersFallback => '応答がないとき';

  @override
  String get computersFallbackNone => 'メッセージを表示';

  @override
  String get computersVision => '画像入力に対応';

  @override
  String get computersTools => 'ツールに対応';

  @override
  String get computersRemove => '削除';

  @override
  String computersRemoveTitle(String name) {
    return '$name を削除しますか？';
  }

  @override
  String get computersRemoveBody =>
      'このスマートフォンからキーを削除します。もう一度使うには、再びペアリングしてください。';

  @override
  String computersAnsweredHere(String computer, String model) {
    return '$computer を利用できなかったため、このスマートフォンの $model が回答しました。';
  }

  @override
  String get computersConnect => '接続';

  @override
  String get computersRefused => '拒否されました。このコンピューターで新しいコードを表示してください。';

  @override
  String get computersRetry => '再試行';

  @override
  String get templateManagementTitle => 'メッセージテンプレート';

  @override
  String get templateManagementCopied => 'クリップボードにコピーしました';

  @override
  String get networkAuditTitle => 'ネットワーク監査ログ';

  @override
  String get networkAuditRefresh => '更新';

  @override
  String get networkAuditEmpty => 'このセッションでは外部接続は記録されていません。';

  @override
  String get networkAuditPurposePairedHost => 'ペア設定済みのコンピューター';

  @override
  String get networkAuditPurposeHostDiscovery => 'コンピューターを検索中';

  @override
  String get promptLibraryTitle => 'システムプロンプトライブラリ';

  @override
  String get promptLibraryAdd => '新しいプロンプトを追加';

  @override
  String get promptLibraryEmptyTitle => '保存済みのプロンプトはまだありません';

  @override
  String get promptLibraryEmptyBody => 'カスタムシステムプロンプトを作成して\nチャットで再利用できます。';

  @override
  String get promptLibraryCreate => 'プロンプトを作成';

  @override
  String get promptDetailsCreated => 'プロンプトを作成しました';

  @override
  String get promptDetailsUpdated => 'プロンプトを更新しました';

  @override
  String get promptDetailsDeleteTitle => 'プロンプトを削除しますか？';

  @override
  String promptDetailsDeleteBody(String title) {
    return '「$title」を削除してもよろしいですか？';
  }

  @override
  String get promptDetailsNewTitle => '新しいシステムプロンプト';

  @override
  String get promptDetailsEditTitle => 'プロンプトを編集';

  @override
  String get promptDetailsDeleteTooltip => 'プロンプトを削除';

  @override
  String get promptDetailsDelete => '削除';

  @override
  String get promptDetailsSave => '保存';

  @override
  String get promptDetailsSection => 'プロンプトの詳細';

  @override
  String get promptDetailsTitleLabel => 'タイトル';

  @override
  String get promptDetailsTitleHint => '例：Python エキスパート、クリエイティブライター';

  @override
  String get promptDetailsTitleRequired => 'タイトルを入力してください';

  @override
  String get promptDetailsInstructions => '指示';

  @override
  String get promptDetailsInstructionsHelp => 'AI モデルのペルソナとルールを定義します。';

  @override
  String get promptDetailsContentHint => 'あなたは親切なアシスタントで、…';

  @override
  String get promptDetailsContentRequired => 'プロンプトの内容を入力してください';

  @override
  String get notesDeleteTitle => 'ノートを削除しますか？';

  @override
  String notesDeleteBody(String title) {
    return '「$title」はこのデバイスから削除されます。';
  }

  @override
  String get notesDelete => '削除';

  @override
  String get notesTitle => 'ノート';

  @override
  String get notesEmpty => 'ノートはまだありません';

  @override
  String get notesActions => 'ノートの操作';

  @override
  String get notesCopied => 'ノートをコピーしました。';

  @override
  String get notesCopyText => 'テキストをコピー';

  @override
  String get notesEditTitle => 'ノートを編集';

  @override
  String get notesSave => '保存';

  @override
  String get notesTitleLabel => 'タイトル';

  @override
  String get notesContentLabel => 'ノート';

  @override
  String get notesValidationError => 'ノートにはタイトルと本文の両方が必要です。';

  @override
  String get docsTitle => 'ドキュメント';

  @override
  String get promptLabTitle => 'プロンプトラボ';

  @override
  String get promptLabDefaultSystemPrompt =>
      'あなたは熟練したソフトウェアエンジニアです。概念をわかりやすく説明してください。';

  @override
  String promptLabDefaultUserPrompt(String placeholder) {
    return '$placeholder を簡潔な例で説明してください。';
  }

  @override
  String get promptLabDefaultVariable => 'Dart の再帰';

  @override
  String promptLabOutputTokensMeasured(int count) {
    return '測定済み出力トークン $count';
  }

  @override
  String promptLabOutputTokensEstimated(int count) {
    return '推定出力トークン $count';
  }

  @override
  String get promptLabOutputTokensUnavailable => '出力トークン数を取得できません';

  @override
  String promptLabTokenRate(String rate) {
    return '$rate トークン/秒';
  }

  @override
  String promptLabTokenRateEstimated(String rate) {
    return '$rate トークン/秒（推定トークン数）';
  }

  @override
  String get promptLabTokenRateUnavailable => 'トークン速度を取得できません';

  @override
  String promptLabResultModel(String model) {
    return 'モデル: $model';
  }

  @override
  String promptLabResultLatency(int ms) {
    return 'レイテンシ: $ms ms';
  }

  @override
  String promptLabResultMetrics(String tokens, String rate) {
    return '指標: $tokens · $rate';
  }

  @override
  String promptLabResultParameters(
    String temperature,
    String topP,
    String topK,
    String maxTokens,
  ) {
    return '適用パラメータ: temperature $temperature、top_p $topP、top_k $topK、max_tokens $maxTokens';
  }

  @override
  String promptLabExperimentFailed(String error) {
    return '実験に失敗しました: $error';
  }

  @override
  String promptLabModelsLoadError(String error) {
    return 'モデルを読み込めませんでした: $error';
  }

  @override
  String get promptLabNoModel => '実行可能なモデルがありません';

  @override
  String get promptLabModelSection => 'モデル';

  @override
  String get promptLabSelectModel => 'モデルを選択';

  @override
  String get promptLabSystemPrompt => 'システムプロンプト';

  @override
  String get promptLabUserPromptTemplate => 'ユーザープロンプトテンプレート';

  @override
  String promptLabUserPromptHelper(String placeholder) {
    return '$placeholder を使って下の変数を挿入します。';
  }

  @override
  String get promptLabVariableValue => '変数の値';

  @override
  String get promptLabTemperatureHint => '値を大きくすると創造性と多様性が増します。';

  @override
  String get promptLabTopPHint => '核サンプリングで多様性を制御します。';

  @override
  String get promptLabTopK => 'Top K';

  @override
  String get promptLabTopKHint => 'トークンの選択を上位 K 個の候補に制限します。';

  @override
  String get promptLabMaxTokens => '最大トークン数';

  @override
  String get promptLabReset => 'リセット';

  @override
  String get promptLabRunning => '実行中…';

  @override
  String get promptLabRun => '実験を実行';

  @override
  String get promptLabOutput => '実験の出力';

  @override
  String get diagnosticsTitle => '診断';

  @override
  String get diagnosticsCopyTooltip => 'コピー';

  @override
  String get diagnosticsShareTooltip => '共有';

  @override
  String get diagnosticsClearTooltip => 'クリア';

  @override
  String get diagnosticsCopied => '診断情報をコピーしました';

  @override
  String get diagnosticsShareSubject => 'Blorple の診断';

  @override
  String get diagnosticsClearTitle => '診断情報をクリアしますか？';

  @override
  String get diagnosticsClearBody => 'このデバイスから保存済みのターン診断をすべて削除します。';

  @override
  String get diagnosticsClearAction => 'クリア';

  @override
  String get diagnosticsCleared => '診断情報をクリアしました';

  @override
  String get diagnosticsEmpty => '診断情報はまだありません';

  @override
  String get diagnosticsOutcomeCompleted => '完了';

  @override
  String get diagnosticsOutcomeCancelled => 'キャンセル済み';

  @override
  String get diagnosticsOutcomeThermalStop => '熱による停止';

  @override
  String get diagnosticsOutcomeBudgetStop => '応答上限';

  @override
  String get diagnosticsOutcomeError => 'エラー';

  @override
  String diagnosticsContextWindow(int tokens) {
    return '$tokens ctx';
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
    return '$seconds 秒';
  }

  @override
  String diagnosticsTokensInOut(String prompt, String completion) {
    return '入力 $prompt / 出力 $completion';
  }

  @override
  String diagnosticsMessages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件のメッセージ',
    );
    return '$_temp0';
  }

  @override
  String diagnosticsTools(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 個のツール',
    );
    return '$_temp0';
  }

  @override
  String diagnosticsTemplate(String name) {
    return 'テンプレート $name';
  }

  @override
  String diagnosticsThermal(String state) {
    return '熱状態 $state';
  }

  @override
  String get diagnosticsCompacted => '圧縮済み';

  @override
  String get diagnosticsDropped => '破棄済み';

  @override
  String diagnosticsCompactedCount(int count) {
    return '$count 件を圧縮';
  }

  @override
  String diagnosticsDroppedCount(int count) {
    return '$count 件を破棄';
  }

  @override
  String diagnosticsCompactionDuration(String label, int ms) {
    return '$label · $ms ms';
  }

  @override
  String get privacyNetworkTitle => 'プライバシーとネットワーク';

  @override
  String get privacyNetworkStrictActive => '厳格オフラインモード有効';

  @override
  String get privacyNetworkLocalFirst => 'ローカル優先推論が有効';

  @override
  String get privacyNetworkStrictMode => '厳格オフラインモード';

  @override
  String get privacyNetworkExternalSection => '外部接続とサービス';

  @override
  String get privacyNetworkAutoUpdate => 'GitHub の自動更新確認';

  @override
  String get privacyNetworkAutoUpdateOffTitle => '自動更新をオフにしますか？';

  @override
  String get privacyNetworkAutoUpdateOffBody =>
      'Blorple は GitHub の新しいリリースを自動検出しなくなります。更新は手動で確認する必要があります。';

  @override
  String get privacyNetworkTurnOff => 'オフにする';

  @override
  String get privacyNetworkKeepOn => 'オンのままにする';

  @override
  String get privacyNetworkHuggingFace => 'Hugging Face モデル検索';

  @override
  String get privacyNetworkWebSearch => 'ウェブ検索';

  @override
  String get privacyNetworkGitHubSkills => 'GitHub スキルのインストール';

  @override
  String get privacyNetworkMlKit => 'Google ML Kit';

  @override
  String get privacyNetworkBundledFonts => '同梱のローカルフォント';

  @override
  String get privacyNetworkOfflineOnly => 'オフライン専用';

  @override
  String get activityLogTitle => 'アクティビティ監査履歴';

  @override
  String get activityLogExportTooltip => 'ログをエクスポート';

  @override
  String get activityLogClearTooltip => 'ログをクリア';

  @override
  String get activityLogExportTitle => 'アクティビティログをエクスポート';

  @override
  String get activityLogExportCsv => 'CSV（Excel/スプレッドシート）';

  @override
  String get activityLogExportJson => 'JSON（生データ）';

  @override
  String get activityLogExportCsvSubject => 'アクティビティログ (CSV)';

  @override
  String get activityLogExportJsonSubject => 'アクティビティログ (JSON)';

  @override
  String get activityLogExportText => 'Blorple のアクティビティログ';

  @override
  String activityLogExportFailed(String error) {
    return 'エクスポートに失敗しました: $error';
  }

  @override
  String get activityLogSearchHint => 'ログを検索...';

  @override
  String get activityLogFilterAll => 'すべて';

  @override
  String get activityLogFilterChats => 'チャット';

  @override
  String get activityLogFilterPrompts => 'プロンプト';

  @override
  String get activityLogFilterSystem => 'システム';

  @override
  String get activityLogEmpty => 'アクティビティログはまだありません';

  @override
  String get activityLogNoMatches => '一致するログが見つかりません';

  @override
  String get activityLogUnknownAction => '不明';

  @override
  String get activityLogCopied => 'ログの詳細をクリップボードにコピーしました';

  @override
  String get activityLogToday => '今日';

  @override
  String get activityLogYesterday => '昨日';

  @override
  String get activityLogClearTitle => '監査履歴をクリアしますか？';

  @override
  String get activityLogClearBody => 'これによりアクティビティ履歴全体が完全に削除されます。この操作は元に戻せません。';

  @override
  String get activityLogClear => 'クリア';

  @override
  String get toolPermissionsTitle => 'コネクター';

  @override
  String get toolPermissionsToolsTab => 'ツール';

  @override
  String get toolPermissionsAppPermissionsTab => 'アプリの権限';

  @override
  String get toolPermissionsContextSection => 'コンテキストとデバイス';

  @override
  String get toolPermissionsProductivitySection => '生産性と知識';

  @override
  String get toolPermissionsAgentsSection => 'エージェントと自動化';

  @override
  String get toolPermissionsLinksSection => 'リンクとローカルネットワーク';

  @override
  String get toolPermissionsLocalFolder => 'ローカルフォルダー / ナレッジ保管庫';

  @override
  String get toolPermissionsLocalApi => 'ローカル API / LAN エンドポイント';

  @override
  String get toolPermissionsLoopbackOnly => 'ループバックのみ · 厳格オフラインによりブロック';

  @override
  String get toolPermissionsLanBadge => 'LAN';

  @override
  String get toolPermissionsRuntimeTitle => '常時オンの日付・時刻・テレメトリ';

  @override
  String toolPermissionsRuntimePreview(
    String date,
    String time,
    String battery,
    String thermal,
  ) {
    return '$date · $time · バッテリー $battery% · $thermal';
  }

  @override
  String get toolPermissionsBadgeBlocked => 'ブロック中';

  @override
  String get toolPermissionsBadgeOffline => 'オフライン';

  @override
  String get toolPermissionsBadgeLan => 'LAN';

  @override
  String get toolPermissionsBadgeApp => 'アプリ';

  @override
  String get toolPermissionsBadgeInternet => 'インターネット';

  @override
  String toolPermissionsPersonasCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 個のペルソナ',
    );
    return '$_temp0';
  }

  @override
  String get toolPermissionsAppBanner =>
      'Blorple はお使いのスマートフォンの実際の既定アプリを検出します。アプリをタップして読み取り/書き込み機能を設定し、OS の権限を付与するか、Android の制限付き設定を解除します。';

  @override
  String get toolPermissionsDefaultApp => '既定のアプリ';

  @override
  String toolPermissionsNoAppFound(String app) {
    return '$app のアプリが見つかりません';
  }

  @override
  String get appearanceThemesTitle => '外観とテーマ';

  @override
  String get appearancePreviewUser => 'やあ！新しいデザインはどうですか？';

  @override
  String get appearancePreviewAssistant => 'すっきりした Liquid Glass と即時ライブプレビュー。';

  @override
  String get appearanceThemeSection => 'テーマ';

  @override
  String get appearanceUserBubbleColor => 'ユーザーバブルの色';

  @override
  String get appearanceReset => 'リセット';

  @override
  String get appearanceTypographyLayout => 'タイポグラフィとレイアウト';

  @override
  String get appearanceBehavior => '動作';

  @override
  String get appearanceFontSize => 'フォントサイズ';

  @override
  String get appearanceBubbleRadius => 'バブルの角丸';

  @override
  String get appearancePadding => 'パディング';

  @override
  String get appearanceHapticFeedback => '触覚フィードバック';

  @override
  String get appearanceShowAvatars => 'アバターを表示';

  @override
  String get appearanceAnimatedIcons => 'アニメーションアイコン';

  @override
  String get appearanceAsciiAnimations => 'ASCII アニメーション';

  @override
  String get appearanceThemeLight => 'ライト';

  @override
  String get appearanceThemeDark => 'ダーク';

  @override
  String get appearanceThemeSystem => 'システム';

  @override
  String appearanceThemeSemantics(String theme) {
    return '$themeテーマ';
  }

  @override
  String appearancePresetSemantics(String name) {
    return '$name プリセット';
  }

  @override
  String get benchmarkTitle => 'パフォーマンスベンチマーク';

  @override
  String get benchmarkShareTooltip => 'ベンチマーク結果を共有';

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
    return 'Blorple オンデバイスベンチマーク\nモデル: $model\nバックエンド: $backend\nデコード速度: $tps tok/s\n最初のトークンまでの時間: $ttft ms\nトークン数: $tokens / $seconds 秒\nアーキテクチャ: $arch$thermal';
  }

  @override
  String benchmarkShareThermalSuffix(String state) {
    return ' · 熱状態: $state';
  }

  @override
  String benchmarkShareSubject(String model) {
    return 'Blorple ベンチマーク · $model';
  }

  @override
  String get benchmarkClearHistoryTooltip => '履歴をクリア';

  @override
  String get benchmarkClearHistoryTitle => 'ベンチマーク履歴をクリアしますか？';

  @override
  String get benchmarkClearHistoryBody => 'これにより過去のローカルパフォーマンスログがすべて削除されます。';

  @override
  String get benchmarkClearAction => 'クリア';

  @override
  String get benchmarkTargetModel => 'ベンチマーク対象モデル';

  @override
  String get benchmarkNoModels =>
      'ダウンロード済みまたは接続済みのモデルがありません。カタログでモデルをダウンロードするか、Ollama を起動してベンチマークを実行してください。';

  @override
  String benchmarkRuntimeNote(String backend) {
    return 'ランタイム: $backend。ネットワーク動作は設定済みのエンドポイントと厳格オフラインポリシーに従います。';
  }

  @override
  String benchmarkModelsLoadError(String error) {
    return 'モデルの読み込みエラー: $error';
  }

  @override
  String get benchmarkScenario => 'ベンチマークシナリオ';

  @override
  String get benchmarkQuickTest => 'クイックテスト';

  @override
  String get benchmarkComplexReasoning => '複雑な推論';

  @override
  String get benchmarkCustomPrompt => 'カスタムプロンプト';

  @override
  String get benchmarkCustomPromptHint => 'カスタムテストプロンプトを入力...';

  @override
  String get benchmarkDefaultCustomPrompt => 'AI プログラムの3語のモットーを簡潔に書いてください。';

  @override
  String get benchmarkStart => 'パフォーマンステストを開始';

  @override
  String get benchmarkSelectModelFirst => '先にモデルを選択するかダウンロードしてください。';

  @override
  String get benchmarkStatusConnecting => 'モデルに接続中...';

  @override
  String get benchmarkStatusRunningPrompt => 'テストプロンプトを実行中（TTFT を測定）...';

  @override
  String get benchmarkStatusGenerating => 'トークンを生成中...';

  @override
  String get benchmarkStatusCompleted => '完了しました！';

  @override
  String benchmarkStatusError(String error) {
    return 'エラー: $error';
  }

  @override
  String get benchmarkLiveSpeed => 'ライブ速度';

  @override
  String get benchmarkApproxLiveTokens => 'ライブトークン数（概算）';

  @override
  String get benchmarkElapsedTime => '経過時間';

  @override
  String benchmarkTpsValue(String rate) {
    return '$rate t/s';
  }

  @override
  String benchmarkApproxTokens(int count) {
    return '約 $count トークン';
  }

  @override
  String benchmarkElapsedSeconds(String seconds) {
    return '$seconds 秒';
  }

  @override
  String get benchmarkLatestResults => '最新の結果';

  @override
  String get benchmarkGenerationSpeed => '生成速度';

  @override
  String get benchmarkTimeToFirstToken => '最初のトークンまでの時間';

  @override
  String get benchmarkEstimatedOutput => '推定出力サイズ';

  @override
  String get benchmarkMeasuredOutput => '実測出力サイズ';

  @override
  String get benchmarkTotalDuration => '合計時間';

  @override
  String benchmarkTokenCount(int count) {
    return '$count トークン';
  }

  @override
  String get benchmarkCopyReport => '互換性レポートをコピー';

  @override
  String get benchmarkCopyReportNote =>
      'ハードウェア情報とこの速度データをクリップボードにコピーします。プロンプトや出力は含まれず、何もアップロードされません。必要なら GitHub のレポートに貼り付けてください。';

  @override
  String get benchmarkReportCopied =>
      'レポートをコピーしました。何もアップロードされていません。共有したい場合は GitHub の互換性レポートに貼り付けてください。';

  @override
  String benchmarkReportFailed(String error) {
    return 'レポートを作成できませんでした: $error';
  }

  @override
  String get benchmarkHistoryTitle => 'ベンチマーク履歴';

  @override
  String get benchmarkNoPastRuns => '過去の実行はありません';

  @override
  String benchmarkHistorySummary(String tps, int ttft) {
    return '$tps t/s • ${ttft}ms TTFT';
  }

  @override
  String benchmarkHistoryModel(String model, String promptType) {
    return 'モデル: $model（$promptType）';
  }

  @override
  String benchmarkHistoryDate(String date) {
    return '日付: $date';
  }

  @override
  String benchmarkHistoryBackendDevice(
    String backend,
    String device,
    String thermal,
  ) {
    return 'バックエンド: $backend · デバイス: $device$thermal';
  }

  @override
  String benchmarkHistoryThermalSuffix(String state) {
    return ' · 熱状態: $state';
  }

  @override
  String get benchmarkTokenCountEstimated => 'トークン数は推定値です。';
}
