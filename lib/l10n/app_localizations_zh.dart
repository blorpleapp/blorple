// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get appTitle => 'Blorple';

  @override
  String get chatSettings => '对话设置';

  @override
  String get enableTools => '原生智能代理工具';

  @override
  String get enableRag => '离线知识库 (RAG)';

  @override
  String get temperature => '温度';

  @override
  String get topP => '核采样 (Top P)';

  @override
  String get systemPrompt => '系统提示词';

  @override
  String get applyChanges => '保存并应用';

  @override
  String get cancel => '取消';

  @override
  String get deleteMessage => '删除消息';

  @override
  String get clearChat => '清空对话记录';

  @override
  String get settings => '设置';

  @override
  String get benchmarks => '性能测试';

  @override
  String get history => '历史记录';

  @override
  String get chat => '对话';

  @override
  String get language => '语言';

  @override
  String get languageSystemDefault => '设备语言';

  @override
  String get languageUnreviewed => '翻译尚未审核';

  @override
  String get languageCoverageNote => '目前只有部分界面已完成翻译，未翻译的内容会以英文显示。';

  @override
  String get modelSetupTitle => '获取你的第一个模型';

  @override
  String get chatInputAttachImageTitle => '附加图片';

  @override
  String get chatInputCamera => '相机';

  @override
  String get chatInputGallery => '相册';

  @override
  String get chatInputFileTooLarge => '文件过大，请限制在 200KB 以内。';

  @override
  String chatInputMessageTooLong(int maxLength) {
    return '消息过长，请限制在 $maxLength 个字符以内。';
  }

  @override
  String get chatInputNoImageCapability => '所选模型没有已验证的图片输入能力。';

  @override
  String get chatInputOllamaNotConnectedTitle => 'Ollama 未连接';

  @override
  String get chatInputOllamaNotConnectedBody => '请确保 Ollama 正在运行并已连接。检查设置后重试。';

  @override
  String get chatInputSetupGuide => '设置指南';

  @override
  String get chatInputCannotEnhance => '无法优化提示词：Ollama 未连接';

  @override
  String get chatInputSelectEnhancer => '请先在设置中选择提示词优化模型。';

  @override
  String get chatInputPromptEnhanced => '提示词已优化！';

  @override
  String get chatInputEnhancementFailed => '优化失败，请检查所选模型和运行环境。';

  @override
  String get chatInputTavilyKeyTitle => '需要 Tavily API 密钥';

  @override
  String get chatInputTavilyKeyBody => '网页搜索需要 Tavily API 密钥，请前往设置进行配置。';

  @override
  String get chatInputWebSearchUnavailableTitle => '网页搜索不可用';

  @override
  String get chatInputWebSearchUnavailableBody =>
      '所有网页搜索服务都已关闭。请前往 设置 › 网页搜索 开启免费服务或添加密钥。';

  @override
  String get chatInputAddImage => '添加图片';

  @override
  String get chatInputChooseImageSource => '选择相机或相册中的图片';

  @override
  String get chatInputNoVisionSupport => '不可用：所选模型没有已验证的视觉支持';

  @override
  String get chatInputAttachTextFile => '附加文本文件';

  @override
  String get chatInputUsePromptTemplate => '使用提示词模板';

  @override
  String get chatInputEnhancePrompt => '优化提示词';

  @override
  String get chatInputSelectEnhancerHint => '请先在设置中选择优化模型';

  @override
  String get chatInputEditingMessage => '正在编辑消息';

  @override
  String chatInputAttachedFile(String name) {
    return '已附加文件 $name';
  }

  @override
  String get chatInputHintEnhancing => '正在优化提示词...';

  @override
  String get chatInputHintMessage => '给 Blorple 发送消息...';

  @override
  String get chatInputSelectPersona => '选择角色';

  @override
  String chatInputActivePersona(String name) {
    return '当前角色：$name';
  }

  @override
  String get chatInputMoreActions => '更多消息操作';

  @override
  String get chatInputAddImageTitle => '添加图片';

  @override
  String get chatInputImageNotVerified => '此模型未验证支持图片输入';

  @override
  String get chatInputAttachFile => '附加文件';

  @override
  String get chatInputTemplates => '模板';

  @override
  String get chatInputListening => '正在聆听...';

  @override
  String get chatInputVoiceInput => '语音输入';

  @override
  String get chatInputWebSearchEnabled => '网页搜索已开启';

  @override
  String get chatInputWebSearchDisabled => '网页搜索已关闭';

  @override
  String get chatInputStopGenerating => '停止生成';

  @override
  String get chatInputSendShortcut => '发送 (Ctrl/⌘ + Enter)';

  @override
  String get chatInputAiLimitationsLabel => '关于 AI 的局限性';

  @override
  String get chatInputAiLimitationsTitle => 'AI 的局限性';

  @override
  String get chatInputAiLimitationsBody =>
      'Blorple 可以在你的设备上运行兼容模型，或使用你配置的端点。模型可能会出错或编造事实，重要内容请自行核实。';

  @override
  String get chatInputGotIt => '知道了';

  @override
  String get chatInputAiDisclaimer => 'AI 可能会出错，重要信息请核实。';

  @override
  String get chatInputSelectAiPersona => '选择 AI 角色';

  @override
  String get chatInputManage => '管理';

  @override
  String get chatMenuMoreOptions => '更多选项';

  @override
  String get chatMenuVoice => '语音对话';

  @override
  String get chatMenuChatSettings => '对话设置';

  @override
  String get chatMenuMedia => '此对话中的媒体';

  @override
  String get chatMenuAppSettings => '应用设置';

  @override
  String get chatMenuUnload => '从内存中卸载模型';

  @override
  String get chatBodyScrollToBottom => '滚动到底部';

  @override
  String get chatBodyNoModelReady => '暂无可用模型';

  @override
  String get chatBodyDisconnectedBody => '下载设备端模型，或连接 Ollama 或兼容 OpenAI 的服务器。';

  @override
  String get chatBodyGetModel => '获取模型';

  @override
  String get chatBodyConnectServer => '连接服务器';

  @override
  String get chatBodySetupGuide => '设置指南';

  @override
  String get chatBodyRemoteModel => '远程模型';

  @override
  String chatBodyGreetingNamed(String name) {
    return '你好，$name，想聊点什么？';
  }

  @override
  String get chatBodyGreeting => '你好，想聊点什么？';

  @override
  String get chatBodyOnThisPhone => '在此手机上';

  @override
  String get chatBodyYourServer => '你的服务器';

  @override
  String get chatBodyLoadingModel => '*正在加载模型，请稍候...*';

  @override
  String get historySearchHint => '搜索对话...';

  @override
  String historySelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已选择 $count 项',
      one: '已选择 $count 项',
    );
    return '$_temp0';
  }

  @override
  String get historyTitle => '对话历史';

  @override
  String get historyCancelSelection => '取消选择';

  @override
  String get historyTagSelected => '为所选对话添加标签';

  @override
  String get historyArchiveSelected => '归档所选对话';

  @override
  String get historyExportSelected => '导出所选对话';

  @override
  String get historyDeleteSelected => '删除所选对话';

  @override
  String get historySearchChats => '搜索对话';

  @override
  String get historyFilterChats => '筛选对话';

  @override
  String get historyArchivedChats => '已归档的对话';

  @override
  String get historyManageChats => '管理对话';

  @override
  String get historyDeselectAll => '取消全选';

  @override
  String get historySelectAll => '全选';

  @override
  String historyModelFilter(String model) {
    return '模型：$model';
  }

  @override
  String historyTagFilter(String tag) {
    return '标签：$tag';
  }

  @override
  String historyAfterFilter(String date) {
    return '之后：$date';
  }

  @override
  String get historyNoResultsTitle => '未找到结果';

  @override
  String get historyNoResultsSubtitle => '请尝试调整搜索关键词或筛选条件';

  @override
  String get historyNoChatTitle => '暂无对话记录';

  @override
  String get historyNoChatSubtitle => '开始新对话吧';

  @override
  String get historyStartNewChat => '开始新对话';

  @override
  String get historyNoActiveTitle => '暂无活跃对话';

  @override
  String get historyNoActiveSubtitle => '所有对话都已归档';

  @override
  String get historyViewArchived => '查看已归档';

  @override
  String get historyPinned => '已置顶';

  @override
  String get historyRecent => '最近';

  @override
  String get historyNewChat => '新建对话';

  @override
  String get historyFilterTitle => '筛选对话';

  @override
  String get historyDateRange => '日期范围';

  @override
  String get historyAnytime => '不限时间';

  @override
  String get historyLast7Days => '最近 7 天';

  @override
  String get historyLast30Days => '最近 30 天';

  @override
  String get historyModelLabel => '模型';

  @override
  String get historyAllModels => '所有模型';

  @override
  String get historyTagLabel => '标签';

  @override
  String get historyAllTags => '所有标签';

  @override
  String get historyApply => '应用';

  @override
  String get historyChatOptions => '对话选项';

  @override
  String get historyUnpinChat => '取消置顶';

  @override
  String get historyPinChat => '置顶对话';

  @override
  String get historyChatUnpinned => '已取消置顶';

  @override
  String get historyChatPinned => '已置顶';

  @override
  String get historyArchiveChat => '归档对话';

  @override
  String get historyChatArchived => '已归档';

  @override
  String get historyManageTags => '管理标签';

  @override
  String get historyRenameChat => '重命名对话';

  @override
  String get historyDeleteChat => '删除对话';

  @override
  String get historyChatTitleLabel => '对话标题';

  @override
  String get historySave => '保存';

  @override
  String get historyDeleteChatTitle => '删除对话？';

  @override
  String get historyDeleteChatBody => '此对话将被永久删除。';

  @override
  String get historyDelete => '删除';

  @override
  String get historyChatDeleted => '对话已删除！';

  @override
  String get historyDeleteSelectedTitle => '删除所选对话？';

  @override
  String historyDeleteSelectedBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '删除 $count 个对话？此操作无法撤销。',
      one: '删除 $count 个对话？此操作无法撤销。',
    );
    return '$_temp0';
  }

  @override
  String get historyDeleteAll => '全部删除';

  @override
  String get historyChatsDeleted => '对话已成功删除！';

  @override
  String get historySelectedChatsArchived => '所选对话已归档';

  @override
  String get historyTagSelectedTitle => '为所选对话添加标签';

  @override
  String get historyTagNameLabel => '标签名称';

  @override
  String get historySuggestions => '建议';

  @override
  String get historyRemoveTag => '移除标签';

  @override
  String get historyAddTag => '添加标签';

  @override
  String historyTagAdded(String tag) {
    return '已将标签“$tag”添加到对话';
  }

  @override
  String historyTagRemoved(String tag) {
    return '已从对话移除标签“$tag”';
  }

  @override
  String get historyOpenChat => '打开对话';

  @override
  String get onboardingWelcomeTitle => '欢迎使用 Blorple';

  @override
  String get onboardingWelcomeBody =>
      '一款本地优先的助手，网络连接由你掌控。\n\n可在此手机上运行模型，或连接你选择的 Ollama 或兼容 OpenAI 的服务器。可选的在线功能始终由你决定。';

  @override
  String get onboardingSetupTitle => '设置与对话';

  @override
  String get onboardingSetupBody =>
      '选择经过验证的设备端模型，或连接到受信任电脑上的 Ollama 服务器。Android/Termux 版本属于实验性功能，Ollama 不提供官方支持。\n\n你可以通过不同的模型、系统提示词和主题来定制体验。';

  @override
  String get onboardingPrivacyTitle => '隐私与连接控制';

  @override
  String get onboardingPrivacyBody => '根据你的隐私标准配置网络权限，所有设置都可以稍后调整。';

  @override
  String get onboardingAutoUpdateTitle => '自动检查 GitHub 更新？';

  @override
  String get onboardingAutoUpdateBody => '连接 api.github.com 检查新版本。（默认关闭）';

  @override
  String get onboardingOnlineModelsTitle => '允许可选的在线模型浏览？';

  @override
  String get onboardingOnlineModelsBody => '支持在 Hugging Face 上搜索可下载的 GGUF 模型。';

  @override
  String get onboardingStrictOfflineTitle => '启用严格离线模式';

  @override
  String get onboardingStrictOfflineBody => '在应用层面阻止所有非本地回环的网络请求。';

  @override
  String get onboardingGetStarted => '开始使用';

  @override
  String get onboardingNext => '下一步';

  @override
  String get setupTitle => '获取你的第一个模型';

  @override
  String get setupIntro => '模型就是 AI 本身。可在此手机上运行，或连接你控制的服务器，随时都可以切换。';

  @override
  String get setupNoFitMessage => '目录中没有适配本机内存和存储空间的模型。你仍可使用自己的服务器或导入 GGUF 文件。';

  @override
  String setupCatalogError(String error) {
    return '无法加载模型目录：$error';
  }

  @override
  String setupDownloadTitle(String name) {
    return '下载 $name？';
  }

  @override
  String setupDownloadBody(int sizeMb, String license) {
    return '从 Hugging Face 下载 $sizeMb MB，核对其公布的大小和 SHA-256，然后私密存储在此手机上。若使用计费流量，建议连接 Wi-Fi。\n\n许可证：$license。';
  }

  @override
  String get setupLicenseNotSupplied => '目录元数据未提供';

  @override
  String get setupDiscoveryOffTitle => '模型发现已关闭';

  @override
  String get setupDiscoveryOffBody =>
      '严格离线模式或在线模型浏览开关已开启，因此不会访问模型目录。返回上一步修改，或在下方导入 GGUF 文件、使用你自己的服务器。';

  @override
  String get setupFindTitle => '查找适合此手机的模型';

  @override
  String get setupFindBody =>
      'Blorple 会检查可用内存和存储空间，列出可能适合的模型。选择后会从 Hugging Face 下载，不会发送任何个人数据。';

  @override
  String get setupFindModels => '查找模型';

  @override
  String get setupCheckingDevice => '正在检查设备和模型目录…';

  @override
  String get setupCouldNotLoad => '无法加载模型';

  @override
  String get setupUnknownError => '未知错误。';

  @override
  String get setupTryAgain => '重试';

  @override
  String get setupHeadsUp => '请注意';

  @override
  String setupDownloading(String name) {
    return '正在下载 $name';
  }

  @override
  String get setupModelGeneric => '模型';

  @override
  String get setupProgressStarting => '正在开始…';

  @override
  String setupProgress(
    String phase,
    String percent,
    String downloaded,
    String total,
  ) {
    return '$phase · $percent% · 已下载 $downloaded / $total MB';
  }

  @override
  String get setupCancelDownload => '取消下载';

  @override
  String setupInstalled(String name) {
    return '$name 已就绪';
  }

  @override
  String get setupModelFallbackTitle => '模型';

  @override
  String get setupInstalledBody =>
      '已安装并设为默认模型。点击“开始使用”打开对话，首次回复会加载模型，可能需要一点时间。';

  @override
  String get setupUnknown => '未知';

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
    return '$size · $license · $badge，尚未在此设备上完成加载测试';
  }

  @override
  String setupDownloadModelTooltip(String name) {
    return '下载 $name';
  }

  @override
  String get setupOtherWays => '其他启动方式';

  @override
  String get setupOwnServerTitle => '使用我自己的 Ollama 或兼容服务器';

  @override
  String get setupOwnServerSubtitle => '在隐私与网络设置中填写地址';

  @override
  String get setupImportGguf => '导入我已有的 GGUF 文件';

  @override
  String get setupDecideLater => '稍后再决定';

  @override
  String get setupDecideLaterSubtitle => '需要模型时，对话会引导你';

  @override
  String setupDownloadFailed(String error) {
    return '下载未完成：$error。未安装任何内容，你可以重试或选择其他模型。';
  }

  @override
  String get setupDownload => '下载';

  @override
  String setupDeviceSummary(
    String totalRam,
    String freeRam,
    String freeStorage,
  ) {
    return '此设备：$totalRam 内存（可用 $freeRam），$freeStorage 可用存储。';
  }

  @override
  String get setupPhaseDownloading => '下载中';

  @override
  String get skillDetailsTitle => '技能详情';

  @override
  String get skillNotFound => '未找到技能';

  @override
  String get skillDescription => '描述';

  @override
  String get skillSource => '来源';

  @override
  String get skillActive => '已启用并运行';

  @override
  String get skillDisabled => '已禁用／已暂停';

  @override
  String get skillInstructions => '技能说明';

  @override
  String get cloudAgentEngineTitle => '编程引擎';

  @override
  String get cloudAgentLeavesPhone => '数据会离开本机';

  @override
  String get cloudAgentLocalTitle => '本地（端侧）';

  @override
  String get cloudAgentBridgeUpdateTitle => '将桥接更新至 v1.1.0+';

  @override
  String get cloudAgentEgressFilterTitle => '尽力而为的出站过滤';

  @override
  String get cloudAgentConsentConfirm => '我已了解';

  @override
  String get cloudAgentKeepLocal => '仅保留本地';

  @override
  String get chatGptContinueButton => '使用 ChatGPT 继续';

  @override
  String get chatGptUsingPlanBadge => '正在使用 ChatGPT 套餐';

  @override
  String get chatGptManageUsage => '管理用量';

  @override
  String get chatGptSignOut => '退出登录';

  @override
  String get backgroundTasksAgentCommands => '代理命令';

  @override
  String get backgroundTasksStop => '停止';

  @override
  String get backgroundTasksStopTurn => '停止本轮';

  @override
  String get backgroundTasksStopTurnTitle => '停止代理本轮运行？';

  @override
  String backgroundTasksStopTurnBody(String agent) {
    return '这将停止 $agent 的当前回合，而不仅是此命令。';
  }

  @override
  String get backgroundTasksManagedByClaude => '后台运行（由 Claude 管理）';

  @override
  String get backgroundTasksInterrupted => '已中断';

  @override
  String get backgroundTasksUnknown => '状态未知';

  @override
  String get backgroundTasksOpenInChat => '在对话中打开';

  @override
  String get backgroundTasksOutputTruncated => '仅显示最后 512 KiB 输出。';

  @override
  String get bridgeStartButton => '启动桥接';

  @override
  String get bridgeStartCopied => '已复制 `blorple start`';

  @override
  String get bridgeUpdateRunCommand => '更新桥接：运行 `blorple update`';

  @override
  String get bridgeUpdateUseSetup =>
      '更新桥接：运行安装命令（1.3.0 之前的桥接没有 `blorple update`）';

  @override
  String get bridgeUpdateCopyButton => '复制更新命令';

  @override
  String get bridgeUpdateCopied => '已复制更新命令';

  @override
  String get bridgeCommandsDocTitle => '桥接命令 (blorple)';

  @override
  String get liteModeTitle => '轻量模式';

  @override
  String get liteSuggestionTitle => '尝试轻量模式';

  @override
  String get liteSuggestionTurnOn => '开启';

  @override
  String get liteSuggestionDismiss => '暂不';

  @override
  String liteOfferSmallestModel(String model) {
    return '尚未安装本地模型。要获取 $model 吗？';
  }

  @override
  String get liteOfferDownloadAction => '获取';

  @override
  String get handoffSnapshotTitle => '快照';

  @override
  String get handoffGoal => '目标';

  @override
  String get handoffConstraints => '约束';

  @override
  String get handoffDecisions => '决策';

  @override
  String get handoffProgress => '进度';

  @override
  String get handoffOpenQuestions => '未决问题';

  @override
  String get handoffSave => '保存';

  @override
  String get loadToolsWhenNeededTitle => '按需加载工具';

  @override
  String get mcpToolPinnedBadge => '已固定';

  @override
  String contextToolTokensSaved(String tokens) {
    return '节省了 $tokens 个工具令牌';
  }

  @override
  String get projectsTitle => '项目';

  @override
  String get projectNew => '新建项目';

  @override
  String get projectEdit => '编辑项目';

  @override
  String get projectDelete => '删除项目';

  @override
  String get projectDeleteTitle => '删除项目？';

  @override
  String get projectDeleteChats => '删除对话';

  @override
  String get projectDeleteFiles => '删除文件';

  @override
  String get projectTabChats => '对话';

  @override
  String get projectTabFiles => '文件';

  @override
  String get projectTabMemory => '记忆';

  @override
  String get projectNewChat => '在项目中新建对话';

  @override
  String get projectMoveChat => '移至项目';

  @override
  String get projectNoneOption => '无项目';

  @override
  String get projectNameLabel => '项目名称';

  @override
  String get projectPersonaLabel => '角色';

  @override
  String get projectModelLabel => '默认模型';

  @override
  String get projectNoDefault => '默认';

  @override
  String get projectRerollAvatar => '随机头像';

  @override
  String get projectAddFile => '添加文件';

  @override
  String get projectAssignExistingFile => '关联文件';

  @override
  String get projectRemoveFromProject => '移出项目';

  @override
  String get projectNoChats => '暂无对话';

  @override
  String get projectNoFiles => '暂无文件';

  @override
  String get projectMemoryHint => '项目记忆…';

  @override
  String get projectSave => '保存';

  @override
  String get projectCreate => '创建';

  @override
  String get automationsTitle => '自动化';

  @override
  String get automationNew => '新建自动化';

  @override
  String get automationEdit => '编辑自动化';

  @override
  String get automationDelete => '删除自动化';

  @override
  String get automationDeleteTitle => '删除自动化？';

  @override
  String get automationEmpty => '暂无自动化';

  @override
  String get automationNameLabel => '名称';

  @override
  String get automationSourceLabel => '来源';

  @override
  String get automationSourceUrl => '网址';

  @override
  String get automationSourceRss => '订阅源';

  @override
  String get automationSourceProjectFiles => '项目文件';

  @override
  String get automationSourceNotes => '笔记';

  @override
  String get automationUrlLabel => '网址';

  @override
  String get automationAllNotes => '所有笔记';

  @override
  String get automationNoteLabel => '笔记';

  @override
  String get automationPromptLabel => '指令';

  @override
  String get automationScheduleLabel => '计划';

  @override
  String get automationScheduleHourly => '1小时';

  @override
  String get automationScheduleSixHours => '6小时';

  @override
  String get automationScheduleDaily => '每天';

  @override
  String get automationWifiOnly => '仅限 Wi-Fi';

  @override
  String get automationAutoRun => '打开应用时运行';

  @override
  String get automationCheckNow => '立即检查';

  @override
  String get automationRunNow => '立即运行';

  @override
  String get automationOpenChat => '打开对话';

  @override
  String get automationHistory => '历史记录';

  @override
  String get automationNoHistory => '暂无检查记录';

  @override
  String automationStatusQueued(int count) {
    return '$count 项待处理';
  }

  @override
  String get automationStatusUnchanged => '无变化';

  @override
  String get automationStatusBlocked => '离线已阻止';

  @override
  String get automationStatusError => '错误';

  @override
  String get automationStatusDone => '已完成';

  @override
  String get errorLogTitle => '错误日志';

  @override
  String get errorLogExport => '导出日志';

  @override
  String get errorLogClearTooltip => '清空日志';

  @override
  String get errorLogClearTitle => '要清空错误日志吗？';

  @override
  String get errorLogClearDescription => '所有已保存的诊断记录都将被删除。';

  @override
  String get errorLogClear => '清空';

  @override
  String get errorLogCleared => '错误日志已清空';

  @override
  String get errorLogSeverity => '严重程度';

  @override
  String get errorLogCategory => '类别';

  @override
  String get errorLogAllSeverities => '所有严重程度';

  @override
  String get errorLogAllCategories => '所有类别';

  @override
  String get errorLogEmpty => '暂无错误记录';

  @override
  String get errorLogEmptyHint => '如有需要注意的问题，诊断信息会显示在这里。';

  @override
  String get errorLogAll => '全部';

  @override
  String get errorLogTime => '时间';

  @override
  String get errorLogDetails => '详情';

  @override
  String get errorLogSuggestedFix => '建议的解决方法';

  @override
  String get errorLogStackTrace => '堆栈跟踪';

  @override
  String get errorLogClose => '关闭';

  @override
  String get errorLogInfo => '信息';

  @override
  String get errorLogWarning => '警告';

  @override
  String get errorLogError => '错误';

  @override
  String get errorLogCritical => '严重';

  @override
  String get errorLogConnection => '连接';

  @override
  String get errorLogModelLoading => '模型加载';

  @override
  String get errorLogInference => '推理';

  @override
  String get errorLogStorage => '存储';

  @override
  String get errorLogNetwork => '网络';

  @override
  String get errorLogPermission => '权限';

  @override
  String get reportBugTitle => '报告问题';

  @override
  String get reportBugPrompt => '发生了什么？';

  @override
  String get reportBugOpenGithub => '在 GitHub 上提交问题';

  @override
  String get reportBugShareLog => '附带错误日志分享';

  @override
  String get cloudTitle => 'Supabase 备份';

  @override
  String get cloudQuestion => '你有 Supabase 项目吗？';

  @override
  String get cloudYesConnect => '有，连接它';

  @override
  String get cloudCreateProject => '创建免费项目';

  @override
  String get cloudAutomatic => '自动';

  @override
  String get cloudByHand => '手动';

  @override
  String get cloudProjectUrl => '项目网址';

  @override
  String get cloudPublishableKey => '可发布密钥';

  @override
  String get cloudCopySql => '复制 SQL';

  @override
  String get cloudSqlCopied => 'SQL 已复制';

  @override
  String get cloudOpenSqlEditor => '打开 SQL 编辑器';

  @override
  String get cloudAccessToken => '访问令牌';

  @override
  String get cloudTokenNote => '仅在设置时使用一次，绝不保存。';

  @override
  String get cloudCreateToken => '创建令牌';

  @override
  String get cloudSkipConfirmation => '跳过邮箱确认';

  @override
  String get cloudConnect => '连接';

  @override
  String get cloudLogIn => '登录';

  @override
  String get cloudSignUp => '注册';

  @override
  String get cloudEmail => '邮箱';

  @override
  String get cloudPassword => '密码';

  @override
  String get cloudOtherProject => '使用其他项目';

  @override
  String get cloudChecking => '正在检查更改';

  @override
  String cloudRestoring(String what) {
    return '正在恢复：$what';
  }

  @override
  String cloudBackingUp(String what) {
    return '正在备份：$what';
  }

  @override
  String get cloudNotYet => '尚未备份';

  @override
  String cloudBackedUp(String when) {
    return '已备份 $when';
  }

  @override
  String get cloudBringBack => '恢复它们';

  @override
  String get cloudDeleteToo => '同时从备份中删除';

  @override
  String cloudFilesTooLarge(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个文件太大，无法备份',
    );
    return '$_temp0';
  }

  @override
  String get cloudContinue => '继续';

  @override
  String get cloudBackUpNow => '立即备份';

  @override
  String get cloudAutomaticBackup => '自动备份';

  @override
  String get cloudUnlockKeys => '解锁已保存的 API 密钥';

  @override
  String get cloudViewData => '在 Supabase 中查看数据';

  @override
  String get cloudSignOut => '退出登录';

  @override
  String get cloudSignOutMessage => '聊天会保留在本机。Supabase 项目也会保留，再次登录只需输入密码。';

  @override
  String get cloudDisconnect => '断开项目';

  @override
  String get cloudDisconnectMessage => '本机将忘记该项目。备份和本机上的所有内容都会保留。';

  @override
  String get cloudCancel => '取消';

  @override
  String get cloudDelete => '删除';

  @override
  String cloudMassDeleteTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '从备份中删除 $count 项？',
    );
    return '$_temp0';
  }

  @override
  String get cloudMassDeleteMessage => '它们已不在本机上。删除后将无法恢复。';

  @override
  String get cloudOtherAccountTitle => '不同的账号';

  @override
  String get cloudOtherAccountMessage => '本机之前备份到另一个账号。继续将把本机的所有内容添加到刚才使用的账号。';

  @override
  String get cloudUnlock => '解锁';

  @override
  String get cloudOldPassword => '之前的密码';

  @override
  String get cloudReplaceKeys => '使用新密钥重新开始';

  @override
  String get cloudReplaceKeysMessage => '用之前密码保存在备份中的 API 密钥会被删除，本机上的密钥会重新保存。';

  @override
  String get cloudStepChats => '聊天';

  @override
  String get cloudStepCode => '代码会话';

  @override
  String get cloudStepDocuments => '文档';

  @override
  String get cloudStepFiles => '文件';

  @override
  String get cloudStepSettings => '设置';

  @override
  String get cloudStepOther => '其他内容';

  @override
  String get cloudErrorUrl => '这不是 Supabase 项目网址。';

  @override
  String get cloudErrorKey => '该密钥不属于此项目。请使用可发布密钥。';

  @override
  String get cloudErrorSecretKey => '这是私密密钥，可完全访问你的项目，因此 Blorple 不接受。请使用可发布密钥。';

  @override
  String get cloudErrorUnreachable => '你的 Supabase 项目没有响应。请检查网络连接。';

  @override
  String get cloudErrorBlocked => '严格离线模式阻止了此操作。请在“隐私与网络中心”关闭它。';

  @override
  String get cloudErrorPaused => '你的 Supabase 项目已暂停。请在 Supabase 控制台中重新启动。';

  @override
  String get cloudErrorSetup => '缺少 Blorple 数据表。请在项目中运行 SQL，然后重试。';

  @override
  String get cloudErrorUpdate => '此备份由更新的版本创建。请更新 Blorple。';

  @override
  String get cloudErrorToken => 'Supabase 拒绝了该令牌。它需要访问此项目的数据库、身份验证设置和 API 密钥。';

  @override
  String get cloudErrorPassword => '邮箱或密码错误。';

  @override
  String get cloudErrorEmailTaken => '该邮箱已有账号，请直接登录。';

  @override
  String get cloudErrorEmail => '请检查邮箱地址。';

  @override
  String get cloudErrorConfirm =>
      '请先确认邮箱再登录。如需跳过，请在项目的身份验证设置中关闭“Confirm email”。';

  @override
  String get cloudErrorWeak => '请选择更长的密码。';

  @override
  String get cloudErrorSignups => '项目的身份验证设置已关闭注册。';

  @override
  String get cloudErrorSession => '请重新登录。';

  @override
  String get cloudErrorFull => '你的 Supabase 项目空间已满。';

  @override
  String get cloudErrorRate => 'Supabase 正忙，Blorple 稍后会重试。';

  @override
  String get cloudErrorVault => '这些密钥是用之前的密码锁定的。';

  @override
  String get cloudErrorMassDelete => '本机上的许多内容已消失。备份中尚未删除任何内容。';

  @override
  String get cloudErrorServer => '你的 Supabase 项目出现问题。详情见错误日志和 Supabase。';

  @override
  String get showPassword => '显示';

  @override
  String get hidePassword => '隐藏';

  @override
  String get connectorsSheetTitle => '连接器';

  @override
  String get connectorsAdd => '添加';

  @override
  String get connectorsOffline => '严格离线模式已开启。';

  @override
  String get connectorOther => '其他 MCP 服务器';

  @override
  String get connectorSignIn => '登录';

  @override
  String get connectorSignOut => '退出登录';

  @override
  String get connectorConnect => '连接';

  @override
  String get connectorDismiss => '忽略';

  @override
  String get connectorGetToken => '获取令牌';

  @override
  String get connectorReads => '读取时不询问';

  @override
  String connectorNeedsSignIn(String name) {
    return '$name 需要你登录';
  }

  @override
  String connectorNotConnected(String name) {
    return '$name 未连接';
  }

  @override
  String connectorToolCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个工具',
    );
    return '$_temp0';
  }

  @override
  String get connectorsConnectService => '连接服务';

  @override
  String get connectorFolders => '手机文件夹';

  @override
  String get connectorFolderAdd => '手机文件夹';

  @override
  String get connectorFolderRemove => '移除文件夹';

  @override
  String get connectorFolderMissing => '未找到';

  @override
  String get mcpProgramTitle => '设备上的程序';

  @override
  String get mcpProgramCommand => '命令或 JSON 配置';

  @override
  String get mcpProgramName => '名称';

  @override
  String get mcpProgramVariables => '环境变量';

  @override
  String get mcpProgramDevice => '设备';

  @override
  String get mcpProgramReview => '检查';

  @override
  String get mcpProgramRemove => '移除';

  @override
  String get mcpProgramBack => '返回';

  @override
  String get mcpProgramRun => '批准并运行';

  @override
  String get mcpProgramStarting => '正在启动…';

  @override
  String get mcpProgramDone => '完成';

  @override
  String get mcpProgramPair => '连接设备';

  @override
  String get mcpProgramNeedsDevice => '需要先在 Code 中连接 Termux 或电脑。';

  @override
  String mcpProgramRunTitle(String device) {
    return '在 $device 上运行？';
  }

  @override
  String mcpProgramWarning(String device) {
    return '它能以你在 $device 上的用户身份读取文件并联网。只运行你信任的程序。';
  }

  @override
  String get usageTitle => '用量';

  @override
  String get usageRefresh => '刷新用量';

  @override
  String get usageLimitsTab => '限额';

  @override
  String get usageModelsTab => '按模型';

  @override
  String get usageNoDevice => '未连接设备';

  @override
  String get usageConnectDevice => '连接设备';

  @override
  String get usageNoAgents => '此设备上没有编程代理';

  @override
  String get usageNoTokens => '此时段没有使用 token';

  @override
  String get usageToday => '今天';

  @override
  String usageDays(int count) {
    return '$count 天';
  }

  @override
  String usageHours(int count) {
    return '$count 小时';
  }

  @override
  String get usageDaily => '每日';

  @override
  String get usageWeekly => '每周';

  @override
  String get usageMonthly => '每月';

  @override
  String get usageLimit => '限额';

  @override
  String usageLeft(int percent) {
    return '剩余 $percent%';
  }

  @override
  String usageResetsIn(String time) {
    return '$time后重置';
  }

  @override
  String get usageHasReset => '已重置，请刷新查看。';

  @override
  String usageChecked(String time) {
    return '检查于$time';
  }

  @override
  String get usageJustNow => '刚刚';

  @override
  String usageAgo(String time) {
    return '$time前';
  }

  @override
  String usageSpanDaysHours(int days, int hours) {
    return '$days 天 $hours 小时';
  }

  @override
  String usageSpanDays(int days) {
    return '$days 天';
  }

  @override
  String usageSpanHoursMinutes(int hours, int minutes) {
    return '$hours 小时 $minutes 分钟';
  }

  @override
  String usageSpanHours(int hours) {
    return '$hours 小时';
  }

  @override
  String usageSpanMinutes(int minutes) {
    return '$minutes 分钟';
  }

  @override
  String usageTokens(String count) {
    return '$count token';
  }

  @override
  String usageInput(String count) {
    return '输入 $count';
  }

  @override
  String usageOutput(String count) {
    return '输出 $count';
  }

  @override
  String usageCached(String count) {
    return '缓存 $count';
  }

  @override
  String get usageNoPlan => '此登录没有套餐限额';

  @override
  String get usageNotReported => '不提供限额信息';

  @override
  String get usageSignIn => '登录此代理以查看限额';

  @override
  String usageNoModelCounts(String name) {
    return '$name 不提供按模型统计的 token';
  }

  @override
  String get usageStrictOffline => '严格离线模式已开启，未检查限额';

  @override
  String usageUnreachable(String name) {
    return '无法连接 $name';
  }

  @override
  String get usageUpdateBridge => '更新桥接程序以查看用量';

  @override
  String get serverAllowedDevices => '允许的设备';

  @override
  String get connectDeviceTitle => '连接设备';

  @override
  String get connectDeviceScanHint => '扫码即可在其他设备的浏览器中聊天';

  @override
  String get connectDeviceNotEncrypted => '局域网内的流量未加密';

  @override
  String get connectDeviceQrLabel => '包含地址和密钥的二维码';

  @override
  String get connectDeviceAddress => '地址';

  @override
  String get connectDeviceKey => 'API 密钥';

  @override
  String get connectDeviceVariables => '环境变量';

  @override
  String get connectDeviceCopySettings => '复制设置';

  @override
  String get connectDeviceCopied => '已复制';

  @override
  String get connectDeviceRecent => '最近的设备';

  @override
  String get connectDeviceBlocked => '已阻止';

  @override
  String get connectDeviceNoNetwork => '请先连接 Wi-Fi';

  @override
  String get replySettingsTitle => '回复设置';

  @override
  String get replySettingsAdvanced => '高级';

  @override
  String get replySettingsReset => '重置';

  @override
  String get replySettingsMinP => 'Min-P';

  @override
  String get replySettingsTopK => 'Top-K';

  @override
  String get replySettingsRepeatPenalty => '重复惩罚';

  @override
  String get replySettingsPresencePenalty => '存在惩罚';

  @override
  String get replySettingsFrequencyPenalty => '频率惩罚';

  @override
  String get replySettingsSeed => '随机种子';

  @override
  String get replySettingsMaxTokens => '最大 token 数';

  @override
  String get replySettingsUnsupported => '此模型会自动管理采样参数。';

  @override
  String get replySettingsApply => '应用';

  @override
  String get chatTemplateLabel => '对话模板';

  @override
  String get chatTemplateFromFile => '使用文件自带';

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
  String get chatTemplatePlain => '纯文本续写';

  @override
  String get chatTemplateOverrideWarning => '模板不匹配会降低回复质量。';

  @override
  String get lorebooksTitle => '设定集';

  @override
  String get lorebooksEmpty => '还没有设定集';

  @override
  String get lorebooksCreate => '新建设定集';

  @override
  String get lorebooksImport => '导入设定集';

  @override
  String get lorebooksEdit => '编辑设定集';

  @override
  String get lorebooksDelete => '删除设定集';

  @override
  String get lorebooksDeleteTitle => '删除设定集？';

  @override
  String lorebooksDeleteMessage(String name) {
    return '删除“$name”及其所有条目？';
  }

  @override
  String get lorebooksNameLabel => '名称';

  @override
  String get lorebooksScanDepth => '扫描深度';

  @override
  String get lorebooksBudgetPercent => 'Token 预算';

  @override
  String get lorebooksRecursive => '递归扫描';

  @override
  String lorebooksEntryCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个条目',
      one: '1 个条目',
    );
    return '$_temp0';
  }

  @override
  String get lorebooksEntriesEmpty => '还没有条目';

  @override
  String get lorebooksAddEntry => '添加条目';

  @override
  String get lorebooksEditEntry => '编辑条目';

  @override
  String get lorebooksDeleteEntryTitle => '删除条目？';

  @override
  String get lorebooksDeleteEntryMessage => '移除此设定集条目？';

  @override
  String get lorebooksEntryKeys => '关键词';

  @override
  String get lorebooksEntryContent => '正文';

  @override
  String get lorebooksEntryConstant => '始终启用';

  @override
  String get lorebooksEntryOrder => '顺序';

  @override
  String get lorebooksEntryTitle => '标题';

  @override
  String get lorebooksEntrySecondaryKeys => '次要关键词';

  @override
  String get lorebooksEntrySelectiveLogic => '次要条件';

  @override
  String get lorebooksEntryCaseSensitive => '区分大小写';

  @override
  String get lorebooksEntryMatchWholeWords => '全词匹配';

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
    return '已导入“$name”';
  }

  @override
  String get lorebooksLinkedSection => '关联设定集';

  @override
  String get lorebooksManage => '管理设定集';

  @override
  String get lorebooksSave => '保存';

  @override
  String get lorebooksDeleteAction => '删除';

  @override
  String get ragSearchOptionsTitle => '搜索选项';

  @override
  String get ragSearchSourcesLabel => '搜索来源';

  @override
  String get ragSourceDocuments => '文档';

  @override
  String get ragSourceMemories => '记忆';

  @override
  String get ragSourceBoth => '全部';

  @override
  String get ragQueryRewriteTitle => '查询改写';

  @override
  String get ragHydeTitle => '假设回答 (HyDE)';

  @override
  String get ragListwiseRerankTitle => '列表重排';

  @override
  String get ragReindexDocuments => '重新索引文档';

  @override
  String get ragReindexDocument => '重新索引';

  @override
  String ragReindexDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已重新索引 $count 份文档',
      zero: '所有文档均为最新',
    );
    return '$_temp0';
  }

  @override
  String get ragNeedsReview => '需要复核';

  @override
  String get ragOcrConfidenceSection => '每页 OCR 置信度';

  @override
  String ragOcrPageConfidence(int page, int percent) {
    return '第 $page 页：$percent%';
  }

  @override
  String get ragOcrConfidenceUnavailable => '未报告每页 OCR 置信度。';

  @override
  String get ragIndexingCancelled => '已取消文档索引。';

  @override
  String get ragCancelIndexing => '取消';

  @override
  String get ragEditMemoryTitle => '编辑记忆条目';

  @override
  String get ragSaveChanges => '保存';

  @override
  String get replyVersionPrevious => '上一版本';

  @override
  String get replyVersionNext => '下一版本';

  @override
  String replyVersionCounter(int current, int total) {
    return '第 $current / $total 个版本';
  }

  @override
  String get replyRegenerate => '重新生成';

  @override
  String get replyDeleteVersion => '删除此版本';

  @override
  String get replyMoreActions => '更多回复操作';

  @override
  String get temporaryChat => '临时聊天';

  @override
  String get temporaryChatBadge => '临时';

  @override
  String get temporaryChatTurnOff => '退出临时聊天';

  @override
  String get temporaryChatEmptyHint => '不会保存到历史记录或记忆中。';

  @override
  String get temporaryChatKeep => '保留聊天';

  @override
  String get temporaryChatLeaveTitle => '离开临时聊天？';

  @override
  String get temporaryChatLeaveBody => '此聊天尚未保存。要保留到历史记录还是删除？';

  @override
  String get temporaryChatDelete => '删除';

  @override
  String get modelFitFilterChip => '适合此手机';

  @override
  String get modelFitSortOption => '适合此手机';

  @override
  String get modelFitBadgeFits => '适合（估算）';

  @override
  String get modelFitBadgeTight => '偏紧（估算）';

  @override
  String get modelFitBadgeTooLarge => '过大（估算）';

  @override
  String get modelFitBadgeUnknown => '未知';

  @override
  String get modelFitEstimateNote => '根据文件大小和手机内存估算。';

  @override
  String get storageTitle => '存储空间';

  @override
  String get storageFreeSpace => '可用空间';

  @override
  String get storageFreeSpaceUnknown => '未知';

  @override
  String get storageModelsUsed => '模型';

  @override
  String get storageLeftoversSection => '残留的未完成下载';

  @override
  String get storageInstalledSection => '已安装模型';

  @override
  String get storageNoModels => '未存储模型';

  @override
  String get storageQuantUnknown => '未知量化';

  @override
  String get storageVerified => '已校验';

  @override
  String get storageHashAvailable => '未校验';

  @override
  String get storageNoHashKnown => '无已知哈希';

  @override
  String get storageChecksumMismatch => '校验和不匹配';

  @override
  String get storageVerifyFile => '校验文件';

  @override
  String get storageVerifying => '校验中…';

  @override
  String get storageVerifyPassed => 'SHA-256 校验通过';

  @override
  String get storageVerifyFailed => 'SHA-256 不匹配 — 文件可能不完整或已损坏';

  @override
  String get storageVerifyNoHash => '此文件没有已知的可信 SHA-256 哈希';

  @override
  String storageVerifyError(String error) {
    return '校验失败：$error';
  }

  @override
  String storageDeleteModelTitle(String name) {
    return '删除 $name？';
  }

  @override
  String storageDeleteModelBody(String size) {
    return '将从设备存储中移除 $size。';
  }

  @override
  String get storageDeleteLeftoverTitle => '删除残留文件？';

  @override
  String storageDeleteLeftoverBody(String name, String size) {
    return '将移除残留文件 $name（$size）。';
  }

  @override
  String get storageDeleteAllLeftovers => '全部清理';

  @override
  String get storageDeleteAllLeftoversTitle => '删除所有残留的未完成文件？';

  @override
  String storageDeleteAllLeftoversBody(int count, String size) {
    return '将移除 $count 个残留文件（$size）。';
  }

  @override
  String get storageDeleteAction => '删除';

  @override
  String storageDeletedMessage(String name) {
    return '已删除 $name';
  }

  @override
  String get abiUnsupportedTitle => '不支持本地模型';

  @override
  String abiUnsupportedBody(String abi) {
    return '此手机（$abi）不包含本地模型运行时。请改用 Ollama 或 OpenAI 兼容服务器等远程提供商。';
  }

  @override
  String get abiCactusUnsupportedTitle => 'Cactus 运行时不可用';

  @override
  String abiCactusUnsupportedBody(String abi) {
    return '此设备（$abi）不包含 Cactus 运行时。请改用 GGUF 模型或远程提供商。';
  }

  @override
  String get abiOpenProvidersAction => '打开提供商';

  @override
  String get ollamaTreatAsVisionTitle => '视为视觉模型';

  @override
  String get ollamaVisionSetByYou => '由你设置';

  @override
  String get ollamaVisionSetByYouNotice => '视觉功能由你开启（未经 Ollama 验证）。';

  @override
  String get ollamaVisionBadge => '视觉 · 由你设置';

  @override
  String get ragIndexAgain => '重新索引';

  @override
  String ragDocumentsNeedReindex(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '有 $count 篇文档需要重新索引',
    );
    return '$_temp0';
  }

  @override
  String get ragEmbedderMissingNotice => '尚未安装嵌入模型。下载完成前将使用关键词搜索。';

  @override
  String ragEmbedderBrokenNotice(String error) {
    return '嵌入模型无法运行（$error）。已改用关键词搜索。';
  }

  @override
  String get ragConnectionsTitle => '关联';

  @override
  String ragConnectionsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 条关联',
    );
    return '$_temp0';
  }

  @override
  String ragConnectionsFull(int count) {
    return '$count 条关联（已达上限）';
  }

  @override
  String get ragConnectionsNeedModel => '需要此设备上的聊天模型';

  @override
  String get voiceTitle => '语音';

  @override
  String get voiceReadRepliesAloud => '朗读回复';

  @override
  String get voicePickerLabel => '语音';

  @override
  String get voiceAutomatic => '自动';

  @override
  String get voiceNeedsInternet => '需要联网';

  @override
  String get voiceNeuralGroup => '神经语音';

  @override
  String get voiceSpeedLabel => '语速';

  @override
  String get voiceListen => '试听';

  @override
  String get voiceStop => '停止';

  @override
  String get voiceReadAloudTooltip => '朗读';

  @override
  String get voiceStopReadingTooltip => '停止朗读';

  @override
  String get voiceSampleSentence => 'Blorple 将以这样的声音朗读回复。';

  @override
  String get providerInputPriceLabel => '每百万输入令牌价格（美元，可选）';

  @override
  String get providerOutputPriceLabel => '每百万输出令牌价格（美元，可选）';

  @override
  String get providerPriceInvalidError => '请输入有效的非负价格。';

  @override
  String get usageRemoteProviders => '远程提供商';

  @override
  String get usageMonthLabel => '月份';

  @override
  String usageTokensInOut(String input, String output) {
    return '输入 $input · 输出 $output';
  }

  @override
  String usageAboutCost(String amount) {
    return '约 $amount';
  }

  @override
  String usageRepliesWithoutCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 条回复无计数',
    );
    return '$_temp0';
  }

  @override
  String get usageClearAction => '清除';

  @override
  String get usageClearTitle => '清除远程使用记录？';

  @override
  String get usageClearBody => '将从此手机中删除已记录的远程提供商令牌数和费用。';

  @override
  String get audioWorkspace => '音频工作区';

  @override
  String get audioSource => '录音';

  @override
  String get audioRecord => '录制';

  @override
  String get audioUpload => '选择文件';

  @override
  String get audioResume => '继续';

  @override
  String get audioPause => '暂停';

  @override
  String get audioPlay => '播放';

  @override
  String get audioStopSave => '停止并保存';

  @override
  String get audioDiscard => '取消并删除';

  @override
  String get audioRename => '重命名';

  @override
  String get audioReplace => '另选一个';

  @override
  String get transcribe => '转写';

  @override
  String get transcriptLanguage => '口语语言';

  @override
  String get transcriptLanguageAuto => '自动检测';

  @override
  String get transcriptModel => '语音模型';

  @override
  String get transcriptModelSetup => '下载语音模型';

  @override
  String transcriptModelWhy(String model) {
    return '$model 在本机将语音转成文字。录音绝不会上传。';
  }

  @override
  String get transcripts => '转写文本';

  @override
  String get transcriptGone => '此转写文本已删除。';

  @override
  String get transcriptReading => '正在读取录音';

  @override
  String transcriptProgress(String done, String total) {
    return '$done / $total';
  }

  @override
  String transcriptStoppedAt(String time) {
    return '停在 $time';
  }

  @override
  String get transcriptContinue => '继续';

  @override
  String get transcriptBusy => '正在转写另一段录音。';

  @override
  String get transcriptProblemMissing => '录音已不在本机，文字仍保留。';

  @override
  String get transcriptProblemNoSound => '此文件没有声音。';

  @override
  String get transcriptProblemUnsupported => '本机无法读取此类音频文件。';

  @override
  String get transcriptProblemTooLong => '录音最长 4 小时。';

  @override
  String get transcriptProblemBroken => '此音频文件已损坏。';

  @override
  String get transcriptProblemNoSpeech => '此录音中未发现语音。';

  @override
  String get transcriptProblemNoModel => '本机没有该语音模型。';

  @override
  String get transcriptProblemReplyRunning => '请等聊天回复结束后再继续。';

  @override
  String get transcriptProblemLowMemory => '可用内存不足以运行此语音模型。请关闭其他应用或选择更小的模型。';

  @override
  String get transcriptProblemEngine => '语音模型出错。已读取的内容会保留。';

  @override
  String get transcriptNotUnderstood => '未能识别';

  @override
  String get transcriptSpeakerChange => '说话人变化（推测）';

  @override
  String get transcriptGuessSpeakers => '推测说话人变化';

  @override
  String get transcriptHideSpeakers => '隐藏说话人变化';

  @override
  String get transcriptSearch => '在文本中搜索';

  @override
  String get transcriptEdit => '编辑文本';

  @override
  String get transcriptEditDone => '结束编辑';

  @override
  String get transcriptMore => '更多';

  @override
  String get transcriptCopy => '复制';

  @override
  String get transcriptCopied => '已复制';

  @override
  String get transcriptShare => '分享';

  @override
  String get transcriptSaveFile => '另存为文件';

  @override
  String get transcriptFormatText => '纯文本';

  @override
  String get transcriptFormatSubtitles => '字幕 (SRT)';

  @override
  String get transcriptAgain => '重新转写';

  @override
  String get transcriptAgainMessage => '文本将重新生成，你的修改会丢失。';

  @override
  String get transcriptDelete => '删除';

  @override
  String get transcriptDeleteMessage => '文本和录音将从本机删除。';

  @override
  String get transcriptDeleteKnowledge => '同时从知识库中删除？';

  @override
  String get transcriptKeep => '保留';

  @override
  String get transcriptNotes => '笔记';

  @override
  String get transcriptNotesCreate => '生成笔记';

  @override
  String get transcriptNotesAgain => '重新生成笔记';

  @override
  String get transcriptNotesActions => '待办事项';

  @override
  String transcriptNotesPart(int part, int parts) {
    return '正在写笔记，第 $part/$parts 部分';
  }

  @override
  String get transcriptNotesFailed => '无法生成笔记。';

  @override
  String get transcriptNotesNoModel => '请先选择聊天模型。';

  @override
  String transcriptNotesRemote(String model) {
    return '将文本发送给 $model？';
  }

  @override
  String get transcriptNotesRemoteMessage => '此模型不在本机运行，整份转写文本会离开本机。';

  @override
  String get transcriptNotesSend => '发送';

  @override
  String get transcriptKnowledgeAdd => '添加到知识库';

  @override
  String get transcriptKnowledgeUpdate => '更新知识库中的内容';

  @override
  String get transcriptKnowledgeAdded => '已添加到知识库';

  @override
  String get transcriptBack10 => '后退 10 秒';

  @override
  String get transcriptForward10 => '前进 10 秒';

  @override
  String transcriptOpenAt(String time) {
    return '在 $time 处打开录音';
  }

  @override
  String get transcriptSave => '保存';

  @override
  String get computersTitle => '电脑';

  @override
  String get computersEmpty => '还没有电脑';

  @override
  String get computersEmptyHint => '在电脑上运行“blorple share-models”，然后扫描它的二维码';

  @override
  String get computersScan => '扫描二维码';

  @override
  String get computersPaste => '粘贴链接';

  @override
  String get computersFind => '在此网络中查找';

  @override
  String get computersStop => '停止';

  @override
  String get computersFound => '此网络中';

  @override
  String get computersNoneFound => '未找到模型服务器';

  @override
  String get computersConnected => '已连接';

  @override
  String get computersUnreachable => '无法连接';

  @override
  String get computersPairAgain => '需重新配对';

  @override
  String get computersPair => '配对';

  @override
  String get computersPaired => '已配对';

  @override
  String get computersNoCode => '这张照片中没有二维码';

  @override
  String get computersWrongCode => '这不是电脑的配对码';

  @override
  String get computersOtherCode => '这是另一台电脑的配对码';

  @override
  String get computersLink => '链接';

  @override
  String computersEncrypted(String fingerprint) {
    return '已加密 · $fingerprint';
  }

  @override
  String get computersNotEncrypted => '未加密：此网络中的其他人可能会读到你的消息';

  @override
  String computersModelCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个模型',
      zero: '没有模型',
    );
    return '$_temp0';
  }

  @override
  String get computersName => '名称';

  @override
  String get computersFallback => '无响应时';

  @override
  String get computersFallbackNone => '显示提示';

  @override
  String get computersVision => '支持图片';

  @override
  String get computersTools => '支持工具';

  @override
  String get computersRemove => '移除';

  @override
  String computersRemoveTitle(String name) {
    return '移除 $name？';
  }

  @override
  String get computersRemoveBody => '这会从手机中删除它的密钥。如需再次使用，请重新配对。';

  @override
  String computersAnsweredHere(String computer, String model) {
    return '$computer 不可用，由本机的 $model 回答。';
  }

  @override
  String get computersConnect => '连接';

  @override
  String get computersRefused => '已被拒绝。请在该电脑上获取新的二维码。';

  @override
  String get computersRetry => '重试';

  @override
  String get templateManagementTitle => '消息模板';

  @override
  String get templateManagementCopied => '已复制到剪贴板';

  @override
  String get networkAuditTitle => '网络审计日志';

  @override
  String get networkAuditRefresh => '刷新';

  @override
  String get networkAuditEmpty => '本次会话未记录任何外部连接。';

  @override
  String get networkAuditPurposePairedHost => '已配对电脑';

  @override
  String get networkAuditPurposeHostDiscovery => '正在查找电脑';

  @override
  String get promptLibraryTitle => '系统提示词库';

  @override
  String get promptLibraryAdd => '添加新提示词';

  @override
  String get promptLibraryEmptyTitle => '还没有已保存的提示词';

  @override
  String get promptLibraryEmptyBody => '创建自定义系统提示词，\n在聊天中重复使用。';

  @override
  String get promptLibraryCreate => '创建提示词';

  @override
  String get promptDetailsCreated => '提示词已创建';

  @override
  String get promptDetailsUpdated => '提示词已更新';

  @override
  String get promptDetailsDeleteTitle => '删除提示词？';

  @override
  String promptDetailsDeleteBody(String title) {
    return '确定要删除“$title”吗？';
  }

  @override
  String get promptDetailsNewTitle => '新建系统提示词';

  @override
  String get promptDetailsEditTitle => '编辑提示词';

  @override
  String get promptDetailsDeleteTooltip => '删除提示词';

  @override
  String get promptDetailsDelete => '删除';

  @override
  String get promptDetailsSave => '保存';

  @override
  String get promptDetailsSection => '提示词详情';

  @override
  String get promptDetailsTitleLabel => '标题';

  @override
  String get promptDetailsTitleHint => '例如：Python 专家、创意写作者';

  @override
  String get promptDetailsTitleRequired => '请输入标题';

  @override
  String get promptDetailsInstructions => '指令';

  @override
  String get promptDetailsInstructionsHelp => '为 AI 模型定义角色和规则。';

  @override
  String get promptDetailsContentHint => '你是一位乐于助人的助手，……';

  @override
  String get promptDetailsContentRequired => '请输入提示词内容';

  @override
  String get notesDeleteTitle => '删除笔记？';

  @override
  String notesDeleteBody(String title) {
    return '“$title”将从此设备中移除。';
  }

  @override
  String get notesDelete => '删除';

  @override
  String get notesTitle => '笔记';

  @override
  String get notesEmpty => '还没有笔记';

  @override
  String get notesActions => '笔记操作';

  @override
  String get notesCopied => '笔记已复制。';

  @override
  String get notesCopyText => '复制文本';

  @override
  String get notesEditTitle => '编辑笔记';

  @override
  String get notesSave => '保存';

  @override
  String get notesTitleLabel => '标题';

  @override
  String get notesContentLabel => '笔记';

  @override
  String get notesValidationError => '笔记需要标题和内容。';

  @override
  String get docsTitle => '文档';

  @override
  String get promptLabTitle => '提示词实验室';

  @override
  String get promptLabDefaultSystemPrompt => '你是一位资深软件工程师。请清晰地解释概念。';

  @override
  String promptLabDefaultUserPrompt(String placeholder) {
    return '用简洁的示例解释 $placeholder。';
  }

  @override
  String get promptLabDefaultVariable => 'Dart 中的递归';

  @override
  String promptLabOutputTokensMeasured(int count) {
    return '实测 $count 个输出词元';
  }

  @override
  String promptLabOutputTokensEstimated(int count) {
    return '估算 $count 个输出词元';
  }

  @override
  String get promptLabOutputTokensUnavailable => '无法获取输出词元数';

  @override
  String promptLabTokenRate(String rate) {
    return '$rate 词元/秒';
  }

  @override
  String promptLabTokenRateEstimated(String rate) {
    return '$rate 词元/秒（估算词元数）';
  }

  @override
  String get promptLabTokenRateUnavailable => '无法获取词元速度';

  @override
  String promptLabResultModel(String model) {
    return '模型：$model';
  }

  @override
  String promptLabResultLatency(int ms) {
    return '延迟：$ms 毫秒';
  }

  @override
  String promptLabResultMetrics(String tokens, String rate) {
    return '指标：$tokens · $rate';
  }

  @override
  String promptLabResultParameters(
    String temperature,
    String topP,
    String topK,
    String maxTokens,
  ) {
    return '已应用参数：temperature $temperature、top_p $topP、top_k $topK、max_tokens $maxTokens';
  }

  @override
  String promptLabExperimentFailed(String error) {
    return '实验失败：$error';
  }

  @override
  String promptLabModelsLoadError(String error) {
    return '无法加载模型：$error';
  }

  @override
  String get promptLabNoModel => '没有可运行的模型';

  @override
  String get promptLabModelSection => '模型';

  @override
  String get promptLabSelectModel => '选择模型';

  @override
  String get promptLabSystemPrompt => '系统提示词';

  @override
  String get promptLabUserPromptTemplate => '用户提示词模板';

  @override
  String promptLabUserPromptHelper(String placeholder) {
    return '使用 $placeholder 插入下方的变量。';
  }

  @override
  String get promptLabVariableValue => '变量值';

  @override
  String get promptLabTemperatureHint => '数值越高，创造性和多样性越强。';

  @override
  String get promptLabTopPHint => '通过核采样控制多样性。';

  @override
  String get promptLabTopK => 'Top K';

  @override
  String get promptLabTopKHint => '将词元选择限制在前 K 个候选中。';

  @override
  String get promptLabMaxTokens => '最大词元数';

  @override
  String get promptLabReset => '重置';

  @override
  String get promptLabRunning => '运行中…';

  @override
  String get promptLabRun => '运行实验';

  @override
  String get promptLabOutput => '实验结果';

  @override
  String get diagnosticsTitle => '诊断';

  @override
  String get diagnosticsCopyTooltip => '复制';

  @override
  String get diagnosticsShareTooltip => '分享';

  @override
  String get diagnosticsClearTooltip => '清除';

  @override
  String get diagnosticsCopied => '诊断信息已复制';

  @override
  String get diagnosticsShareSubject => 'Blorple 诊断';

  @override
  String get diagnosticsClearTitle => '清除诊断信息？';

  @override
  String get diagnosticsClearBody => '从此设备中移除所有已保存的轮次诊断信息。';

  @override
  String get diagnosticsClearAction => '清除';

  @override
  String get diagnosticsCleared => '诊断信息已清除';

  @override
  String get diagnosticsEmpty => '还没有诊断信息';

  @override
  String get diagnosticsOutcomeCompleted => '已完成';

  @override
  String get diagnosticsOutcomeCancelled => '已取消';

  @override
  String get diagnosticsOutcomeThermalStop => '温度保护停止';

  @override
  String get diagnosticsOutcomeBudgetStop => '回复上限';

  @override
  String get diagnosticsOutcomeError => '错误';

  @override
  String diagnosticsContextWindow(int tokens) {
    return '$tokens 上下文';
  }

  @override
  String diagnosticsTtft(int ms) {
    return 'TTFT $ms 毫秒';
  }

  @override
  String diagnosticsTokensPerSecond(String rate) {
    return '$rate 词元/秒';
  }

  @override
  String diagnosticsDurationSeconds(String seconds) {
    return '$seconds 秒';
  }

  @override
  String diagnosticsTokensInOut(String prompt, String completion) {
    return '$prompt 输入 / $completion 输出';
  }

  @override
  String diagnosticsMessages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 条消息',
    );
    return '$_temp0';
  }

  @override
  String diagnosticsTools(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个工具',
    );
    return '$_temp0';
  }

  @override
  String diagnosticsTemplate(String name) {
    return '模板 $name';
  }

  @override
  String diagnosticsThermal(String state) {
    return '温度 $state';
  }

  @override
  String get diagnosticsCompacted => '已压缩';

  @override
  String get diagnosticsDropped => '已丢弃';

  @override
  String diagnosticsCompactedCount(int count) {
    return '已压缩 $count';
  }

  @override
  String diagnosticsDroppedCount(int count) {
    return '已丢弃 $count';
  }

  @override
  String diagnosticsCompactionDuration(String label, int ms) {
    return '$label · $ms 毫秒';
  }

  @override
  String get privacyNetworkTitle => '隐私与网络中心';

  @override
  String get privacyNetworkStrictActive => '严格离线模式已启用';

  @override
  String get privacyNetworkLocalFirst => '本地优先推理已启用';

  @override
  String get privacyNetworkStrictMode => '严格离线模式';

  @override
  String get privacyNetworkExternalSection => '外部连接与服务';

  @override
  String get privacyNetworkAutoUpdate => '自动检查 GitHub 更新';

  @override
  String get privacyNetworkAutoUpdateOffTitle => '关闭自动更新？';

  @override
  String get privacyNetworkAutoUpdateOffBody =>
      'Blorple 将停止自动检测新的 GitHub 版本。你需要手动检查更新。';

  @override
  String get privacyNetworkTurnOff => '关闭';

  @override
  String get privacyNetworkKeepOn => '保持开启';

  @override
  String get privacyNetworkHuggingFace => 'Hugging Face 模型发现';

  @override
  String get privacyNetworkWebSearch => '网页搜索';

  @override
  String get privacyNetworkGitHubSkills => 'GitHub 技能安装';

  @override
  String get privacyNetworkMlKit => 'Google ML Kit';

  @override
  String get privacyNetworkBundledFonts => '内置本地字体';

  @override
  String get privacyNetworkOfflineOnly => '仅离线';

  @override
  String get activityLogTitle => '活动审计记录';

  @override
  String get activityLogExportTooltip => '导出日志';

  @override
  String get activityLogClearTooltip => '清除日志';

  @override
  String get activityLogExportTitle => '导出活动日志';

  @override
  String get activityLogExportCsv => 'CSV（Excel/表格）';

  @override
  String get activityLogExportJson => 'JSON（原始数据）';

  @override
  String get activityLogExportCsvSubject => '活动日志（CSV）';

  @override
  String get activityLogExportJsonSubject => '活动日志（JSON）';

  @override
  String get activityLogExportText => 'Blorple 活动日志';

  @override
  String activityLogExportFailed(String error) {
    return '导出失败：$error';
  }

  @override
  String get activityLogSearchHint => '搜索日志…';

  @override
  String get activityLogFilterAll => '全部';

  @override
  String get activityLogFilterChats => '聊天';

  @override
  String get activityLogFilterPrompts => '提示词';

  @override
  String get activityLogFilterSystem => '系统';

  @override
  String get activityLogEmpty => '还没有活动日志';

  @override
  String get activityLogNoMatches => '未找到匹配的日志';

  @override
  String get activityLogUnknownAction => '未知';

  @override
  String get activityLogCopied => '日志详情已复制到剪贴板';

  @override
  String get activityLogToday => '今天';

  @override
  String get activityLogYesterday => '昨天';

  @override
  String get activityLogClearTitle => '清除审计记录？';

  @override
  String get activityLogClearBody => '这将永久删除你的全部活动历史记录。此操作无法撤销。';

  @override
  String get activityLogClear => '清除';

  @override
  String get toolPermissionsTitle => '连接器';

  @override
  String get toolPermissionsToolsTab => '工具';

  @override
  String get toolPermissionsAppPermissionsTab => '应用权限';

  @override
  String get toolPermissionsContextSection => '上下文与设备';

  @override
  String get toolPermissionsProductivitySection => '生产力与知识';

  @override
  String get toolPermissionsAgentsSection => '智能体与自动化';

  @override
  String get toolPermissionsLinksSection => '链接与本地网络';

  @override
  String get toolPermissionsLocalFolder => '本地文件夹 / 知识库';

  @override
  String get toolPermissionsLocalApi => '本地 API / 局域网端点';

  @override
  String get toolPermissionsLoopbackOnly => '仅回环 · 被严格离线模式阻止';

  @override
  String get toolPermissionsLanBadge => 'LAN';

  @override
  String get toolPermissionsRuntimeTitle => '常驻日期、时间与遥测';

  @override
  String toolPermissionsRuntimePreview(
    String date,
    String time,
    String battery,
    String thermal,
  ) {
    return '$date · $time · 电量 $battery% · $thermal';
  }

  @override
  String get toolPermissionsBadgeBlocked => '已阻止';

  @override
  String get toolPermissionsBadgeOffline => '离线';

  @override
  String get toolPermissionsBadgeLan => 'LAN';

  @override
  String get toolPermissionsBadgeApp => '应用';

  @override
  String get toolPermissionsBadgeInternet => '互联网';

  @override
  String toolPermissionsPersonasCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个角色',
    );
    return '$_temp0';
  }

  @override
  String get toolPermissionsAppBanner =>
      'Blorple 会检测你手机的真实默认应用。点击任意应用以配置读写能力、授予系统权限或解锁 Android 受限设置。';

  @override
  String get toolPermissionsDefaultApp => '默认应用';

  @override
  String toolPermissionsNoAppFound(String app) {
    return '未找到 $app 的应用';
  }

  @override
  String get appearanceThemesTitle => '外观与主题';

  @override
  String get appearancePreviewUser => '嗨！新设计看起来怎么样？';

  @override
  String get appearancePreviewAssistant => '简洁的液态玻璃效果，实时即时预览。';

  @override
  String get appearanceThemeSection => '主题';

  @override
  String get appearanceUserBubbleColor => '用户气泡颜色';

  @override
  String get appearanceReset => '重置';

  @override
  String get appearanceTypographyLayout => '排版与布局';

  @override
  String get appearanceBehavior => '行为';

  @override
  String get appearanceFontSize => '字体大小';

  @override
  String get appearanceBubbleRadius => '气泡圆角';

  @override
  String get appearancePadding => '内边距';

  @override
  String get appearanceHapticFeedback => '触觉反馈';

  @override
  String get appearanceShowAvatars => '显示头像';

  @override
  String get appearanceAnimatedIcons => '动态图标';

  @override
  String get appearanceAsciiAnimations => 'ASCII 动画';

  @override
  String get appearanceThemeLight => '浅色';

  @override
  String get appearanceThemeDark => '深色';

  @override
  String get appearanceThemeSystem => '跟随系统';

  @override
  String appearanceThemeSemantics(String theme) {
    return '$theme主题';
  }

  @override
  String appearancePresetSemantics(String name) {
    return '$name预设';
  }

  @override
  String get benchmarkTitle => '性能基准测试';

  @override
  String get benchmarkShareTooltip => '分享基准测试结果';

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
    return 'Blorple 设备端基准测试\n模型：$model\n后端：$backend\n解码速度：$tps tok/s\n首词元耗时：$ttft 毫秒\n词元数：$tokens，用时 $seconds 秒\n架构：$arch$thermal';
  }

  @override
  String benchmarkShareThermalSuffix(String state) {
    return ' · 温度：$state';
  }

  @override
  String benchmarkShareSubject(String model) {
    return 'Blorple 基准测试 · $model';
  }

  @override
  String get benchmarkClearHistoryTooltip => '清除历史记录';

  @override
  String get benchmarkClearHistoryTitle => '清除基准测试历史？';

  @override
  String get benchmarkClearHistoryBody => '这将删除所有过去的本地性能日志。';

  @override
  String get benchmarkClearAction => '清除';

  @override
  String get benchmarkTargetModel => '基准测试目标模型';

  @override
  String get benchmarkNoModels => '没有已下载或已连接的模型。前往模型目录下载模型，或启动 Ollama 以进行基准测试。';

  @override
  String benchmarkRuntimeNote(String backend) {
    return '运行时：$backend。网络行为遵循已配置的端点和严格离线策略。';
  }

  @override
  String benchmarkModelsLoadError(String error) {
    return '加载模型出错：$error';
  }

  @override
  String get benchmarkScenario => '基准测试场景';

  @override
  String get benchmarkQuickTest => '快速测试';

  @override
  String get benchmarkComplexReasoning => '复杂推理';

  @override
  String get benchmarkCustomPrompt => '自定义提示词';

  @override
  String get benchmarkCustomPromptHint => '输入自定义测试提示词…';

  @override
  String get benchmarkDefaultCustomPrompt => '为一个 AI 程序简短地写一句三词格言。';

  @override
  String get benchmarkStart => '开始性能测试';

  @override
  String get benchmarkSelectModelFirst => '请先选择或下载一个模型。';

  @override
  String get benchmarkStatusConnecting => '正在连接模型…';

  @override
  String get benchmarkStatusRunningPrompt => '正在运行测试提示词（测量 TTFT）…';

  @override
  String get benchmarkStatusGenerating => '正在生成词元…';

  @override
  String get benchmarkStatusCompleted => '已完成！';

  @override
  String benchmarkStatusError(String error) {
    return '错误：$error';
  }

  @override
  String get benchmarkLiveSpeed => '实时速度';

  @override
  String get benchmarkApproxLiveTokens => '约实时词元数';

  @override
  String get benchmarkElapsedTime => '已用时间';

  @override
  String benchmarkTpsValue(String rate) {
    return '$rate t/s';
  }

  @override
  String benchmarkApproxTokens(int count) {
    return '约 $count 个词元';
  }

  @override
  String benchmarkElapsedSeconds(String seconds) {
    return '$seconds 秒';
  }

  @override
  String get benchmarkLatestResults => '最新结果';

  @override
  String get benchmarkGenerationSpeed => '生成速度';

  @override
  String get benchmarkTimeToFirstToken => '首词元耗时';

  @override
  String get benchmarkEstimatedOutput => '估算输出大小';

  @override
  String get benchmarkMeasuredOutput => '实测输出大小';

  @override
  String get benchmarkTotalDuration => '总时长';

  @override
  String benchmarkTokenCount(int count) {
    return '$count 个词元';
  }

  @override
  String get benchmarkCopyReport => '复制兼容性报告';

  @override
  String get benchmarkCopyReportNote =>
      '将硬件信息和这些速度数据复制到剪贴板。不包含提示词或输出，也不会上传任何内容；你可以按需粘贴到 GitHub 报告中。';

  @override
  String get benchmarkReportCopied =>
      '报告已复制。未上传任何内容；如需分享，请将其粘贴到 GitHub 兼容性报告中。';

  @override
  String benchmarkReportFailed(String error) {
    return '无法生成报告：$error';
  }

  @override
  String get benchmarkHistoryTitle => '基准测试历史';

  @override
  String get benchmarkNoPastRuns => '没有过往运行记录';

  @override
  String benchmarkHistorySummary(String tps, int ttft) {
    return '$tps t/s • TTFT $ttft 毫秒';
  }

  @override
  String benchmarkHistoryModel(String model, String promptType) {
    return '模型：$model（$promptType）';
  }

  @override
  String benchmarkHistoryDate(String date) {
    return '日期：$date';
  }

  @override
  String benchmarkHistoryBackendDevice(
    String backend,
    String device,
    String thermal,
  ) {
    return '后端：$backend · 设备：$device$thermal';
  }

  @override
  String benchmarkHistoryThermalSuffix(String state) {
    return ' · 温度：$state';
  }

  @override
  String get benchmarkTokenCountEstimated => '词元数为估算值。';
}
