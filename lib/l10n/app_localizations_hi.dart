// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hindi (`hi`).
class AppLocalizationsHi extends AppLocalizations {
  AppLocalizationsHi([String locale = 'hi']) : super(locale);

  @override
  String get appTitle => 'पॉकेट एलएलएम लाइट';

  @override
  String get chatSettings => 'चैट सेटिंग्स';

  @override
  String get enableTools => 'मूल एजेंट उपकरण';

  @override
  String get enableRag => 'ज्ञान का आधार (RAG)';

  @override
  String get temperature => 'तापमान';

  @override
  String get topP => 'टॉप पी';

  @override
  String get systemPrompt => 'सिस्टम प्रॉम्प्ट';

  @override
  String get applyChanges => 'बदलाव लागू करें';

  @override
  String get cancel => 'रद्द करें';

  @override
  String get deleteMessage => 'संदेश हटाएं';

  @override
  String get clearChat => 'चैट इतिहास मिटाएं';

  @override
  String get settings => 'सेटिंग्स';

  @override
  String get benchmarks => 'प्रदर्शन परीक्षण';

  @override
  String get history => 'इतिहास';

  @override
  String get chat => 'चैट';

  @override
  String get language => 'भाषा';

  @override
  String get languageSystemDefault => 'डिवाइस की भाषा';

  @override
  String get languageUnreviewed => 'अनुवाद अभी समीक्षित नहीं है';

  @override
  String get languageCoverageNote =>
      'फ़िलहाल ऐप का केवल कुछ हिस्सा ही अनुवादित है। जिस हिस्से का अनुवाद नहीं है, वह अंग्रेज़ी में दिखता है।';

  @override
  String get modelSetupTitle => 'अपना पहला मॉडल पाएं';

  @override
  String get chatInputAttachImageTitle => 'चित्र संलग्न करें';

  @override
  String get chatInputCamera => 'कैमरा';

  @override
  String get chatInputGallery => 'गैलरी';

  @override
  String get chatInputFileTooLarge => 'फ़ाइल बहुत बड़ी है। 200KB की सीमा है।';

  @override
  String chatInputMessageTooLong(int maxLength) {
    return 'संदेश बहुत लंबा है। कृपया $maxLength अक्षरों तक सीमित करें।';
  }

  @override
  String get chatInputNoImageCapability =>
      'चुने गए मॉडल में चित्र इनपुट की पुष्टि नहीं हुई है।';

  @override
  String get chatInputOllamaNotConnectedTitle => 'Ollama से कनेक्ट नहीं है';

  @override
  String get chatInputOllamaNotConnectedBody =>
      'कृपया सुनिश्चित करें कि Ollama चल रहा है और कनेक्टेड है। अपनी सेटअप जाँचें और फिर प्रयास करें।';

  @override
  String get chatInputSetupGuide => 'सेटअप गाइड';

  @override
  String get chatInputCannotEnhance =>
      'प्रॉम्प्ट बेहतर नहीं किया जा सकता: Ollama कनेक्ट नहीं है';

  @override
  String get chatInputSelectEnhancer =>
      'पहले सेटिंग्स में प्रॉम्प्ट एन्हांसर मॉडल चुनें।';

  @override
  String get chatInputPromptEnhanced => 'प्रॉम्प्ट बेहतर हो गया!';

  @override
  String get chatInputEnhancementFailed =>
      'सुधार विफल रहा—चुना गया मॉडल और रनटाइम जाँचें।';

  @override
  String get chatInputTavilyKeyTitle => 'Tavily API कुंजी आवश्यक है';

  @override
  String get chatInputTavilyKeyBody =>
      'वेब खोज के लिए Tavily API कुंजी आवश्यक है। इसे कॉन्फ़िगर करने के लिए सेटिंग्स पर जाएँ।';

  @override
  String get chatInputWebSearchUnavailableTitle => 'वेब खोज उपलब्ध नहीं है';

  @override
  String get chatInputWebSearchUnavailableBody =>
      'सभी वेब खोज प्रदाता बंद हैं। मुफ़्त प्रदाता चालू करने या कुंजी जोड़ने के लिए सेटिंग्स › वेब खोज खोलें।';

  @override
  String get chatInputAddImage => 'चित्र जोड़ें';

  @override
  String get chatInputChooseImageSource => 'कैमरा या गैलरी से चित्र चुनें';

  @override
  String get chatInputNoVisionSupport =>
      'उपलब्ध नहीं: चुने गए मॉडल में दृष्टि समर्थन की पुष्टि नहीं हुई है';

  @override
  String get chatInputAttachTextFile => 'टेक्स्ट फ़ाइल संलग्न करें';

  @override
  String get chatInputUsePromptTemplate => 'प्रॉम्प्ट टेम्पलेट इस्तेमाल करें';

  @override
  String get chatInputEnhancePrompt => 'प्रॉम्प्ट बेहतर करें';

  @override
  String get chatInputSelectEnhancerHint =>
      'पहले सेटिंग्स में एन्हांसर मॉडल चुनें';

  @override
  String get chatInputEditingMessage => 'संदेश संपादित हो रहा है';

  @override
  String chatInputAttachedFile(String name) {
    return 'संलग्न फ़ाइल $name';
  }

  @override
  String get chatInputHintEnhancing => 'आपका प्रॉम्प्ट बेहतर किया जा रहा है...';

  @override
  String get chatInputHintMessage => 'Blorple को संदेश लिखें...';

  @override
  String get chatInputSelectPersona => 'पर्सोना चुनें';

  @override
  String chatInputActivePersona(String name) {
    return 'सक्रिय पर्सोना: $name';
  }

  @override
  String get chatInputMoreActions => 'अधिक संदेश विकल्प';

  @override
  String get chatInputAddImageTitle => 'चित्र जोड़ें';

  @override
  String get chatInputImageNotVerified =>
      'इस मॉडल के लिए चित्र इनपुट की पुष्टि नहीं हुई है';

  @override
  String get chatInputAttachFile => 'फ़ाइल संलग्न करें';

  @override
  String get chatInputTemplates => 'टेम्पलेट';

  @override
  String get chatInputListening => 'सुन रहा हूँ...';

  @override
  String get chatInputVoiceInput => 'आवाज़ इनपुट';

  @override
  String get chatInputWebSearchEnabled => 'वेब खोज सक्षम है';

  @override
  String get chatInputWebSearchDisabled => 'वेब खोज अक्षम है';

  @override
  String get chatInputStopGenerating => 'जनरेशन रोकें';

  @override
  String get chatInputSendShortcut => 'भेजें (Ctrl/⌘ + Enter)';

  @override
  String get chatInputAiLimitationsLabel => 'AI की सीमाओं के बारे में';

  @override
  String get chatInputAiLimitationsTitle => 'AI की सीमाएँ';

  @override
  String get chatInputAiLimitationsBody =>
      'Blorple आपके डिवाइस पर समर्थित मॉडल चला सकता है या आपके द्वारा कॉन्फ़िगर किए गए एंडपॉइंट इस्तेमाल कर सकता है। मॉडल गलती कर सकते हैं या तथ्य गढ़ सकते हैं। महत्वपूर्ण जानकारी की जाँच करें।';

  @override
  String get chatInputGotIt => 'समझ गया';

  @override
  String get chatInputAiDisclaimer =>
      'AI गलती कर सकता है। महत्वपूर्ण जानकारी जाँचें।';

  @override
  String get chatInputSelectAiPersona => 'AI पर्सोना चुनें';

  @override
  String get chatInputManage => 'प्रबंधित करें';

  @override
  String get chatMenuMoreOptions => 'अधिक विकल्प';

  @override
  String get chatMenuVoice => 'आवाज़ बातचीत';

  @override
  String get chatMenuChatSettings => 'चैट सेटिंग्स';

  @override
  String get chatMenuMedia => 'इस चैट के मीडिया';

  @override
  String get chatMenuAppSettings => 'ऐप सेटिंग्स';

  @override
  String get chatMenuUnload => 'मॉडल को मेमोरी से हटाएँ';

  @override
  String get chatBodyScrollToBottom => 'नीचे तक स्क्रॉल करें';

  @override
  String get chatBodyNoModelReady => 'कोई मॉडल तैयार नहीं है';

  @override
  String get chatBodyDisconnectedBody =>
      'डिवाइस पर मॉडल डाउनलोड करें, या Ollama या OpenAI-संगत सर्वर कनेक्ट करें।';

  @override
  String get chatBodyGetModel => 'मॉडल प्राप्त करें';

  @override
  String get chatBodyConnectServer => 'सर्वर कनेक्ट करें';

  @override
  String get chatBodySetupGuide => 'सेटअप गाइड';

  @override
  String get chatBodyRemoteModel => 'रिमोट मॉडल';

  @override
  String chatBodyGreetingNamed(String name) {
    return 'नमस्ते $name, आपके मन में क्या है?';
  }

  @override
  String get chatBodyGreeting => 'नमस्ते, आपके मन में क्या है?';

  @override
  String get chatBodyOnThisPhone => 'इस फ़ोन पर';

  @override
  String get chatBodyYourServer => 'आपका सर्वर';

  @override
  String get chatBodyLoadingModel =>
      '*मॉडल लोड हो रहा है, कृपया प्रतीक्षा करें...*';

  @override
  String get historySearchHint => 'चैट खोजें...';

  @override
  String historySelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count चयनित',
      one: '$count चयनित',
    );
    return '$_temp0';
  }

  @override
  String get historyTitle => 'चैट इतिहास';

  @override
  String get historyCancelSelection => 'चयन रद्द करें';

  @override
  String get historyTagSelected => 'चुनी हुई चैट को टैग करें';

  @override
  String get historyArchiveSelected => 'चुनी हुई चैट आर्काइव करें';

  @override
  String get historyExportSelected => 'चुनी हुई चैट निर्यात करें';

  @override
  String get historyDeleteSelected => 'चुनी हुई चैट हटाएँ';

  @override
  String get historySearchChats => 'चैट खोजें';

  @override
  String get historyFilterChats => 'चैट फ़िल्टर करें';

  @override
  String get historyArchivedChats => 'आर्काइव की गई चैट';

  @override
  String get historyManageChats => 'चैट प्रबंधित करें';

  @override
  String get historyDeselectAll => 'सभी का चयन हटाएँ';

  @override
  String get historySelectAll => 'सभी चुनें';

  @override
  String historyModelFilter(String model) {
    return 'मॉडल: $model';
  }

  @override
  String historyTagFilter(String tag) {
    return 'टैग: $tag';
  }

  @override
  String historyAfterFilter(String date) {
    return 'इसके बाद: $date';
  }

  @override
  String get historyNoResultsTitle => 'कोई परिणाम नहीं मिला';

  @override
  String get historyNoResultsSubtitle => 'खोज या फ़िल्टर बदलकर देखें';

  @override
  String get historyNoChatTitle => 'कोई चैट इतिहास नहीं है';

  @override
  String get historyNoChatSubtitle => 'शुरू करने के लिए नई चैट शुरू करें';

  @override
  String get historyStartNewChat => 'नई चैट शुरू करें';

  @override
  String get historyNoActiveTitle => 'कोई सक्रिय चैट नहीं है';

  @override
  String get historyNoActiveSubtitle => 'आपकी सभी चैट आर्काइव हैं';

  @override
  String get historyViewArchived => 'आर्काइव देखें';

  @override
  String get historyPinned => 'पिन किया हुआ';

  @override
  String get historyRecent => 'हाल की';

  @override
  String get historyNewChat => 'नई चैट';

  @override
  String get historyFilterTitle => 'चैट फ़िल्टर करें';

  @override
  String get historyDateRange => 'तारीख सीमा';

  @override
  String get historyAnytime => 'कभी भी';

  @override
  String get historyLast7Days => 'पिछले 7 दिन';

  @override
  String get historyLast30Days => 'पिछले 30 दिन';

  @override
  String get historyModelLabel => 'मॉडल';

  @override
  String get historyAllModels => 'सभी मॉडल';

  @override
  String get historyTagLabel => 'टैग';

  @override
  String get historyAllTags => 'सभी टैग';

  @override
  String get historyApply => 'लागू करें';

  @override
  String get historyChatOptions => 'चैट विकल्प';

  @override
  String get historyUnpinChat => 'चैट अनपिन करें';

  @override
  String get historyPinChat => 'चैट पिन करें';

  @override
  String get historyChatUnpinned => 'चैट अनपिन हो गई';

  @override
  String get historyChatPinned => 'चैट पिन हो गई';

  @override
  String get historyArchiveChat => 'चैट आर्काइव करें';

  @override
  String get historyChatArchived => 'चैट आर्काइव हो गई';

  @override
  String get historyManageTags => 'टैग प्रबंधित करें';

  @override
  String get historyRenameChat => 'चैट का नाम बदलें';

  @override
  String get historyDeleteChat => 'चैट हटाएँ';

  @override
  String get historyChatTitleLabel => 'चैट शीर्षक';

  @override
  String get historySave => 'सहेजें';

  @override
  String get historyDeleteChatTitle => 'चैट हटाएँ?';

  @override
  String get historyDeleteChatBody => 'यह चैट हमेशा के लिए हटा दी जाएगी।';

  @override
  String get historyDelete => 'हटाएँ';

  @override
  String get historyChatDeleted => 'चैट हटा दी गई!';

  @override
  String get historyDeleteSelectedTitle => 'चुनी हुई चैट हटाएँ?';

  @override
  String historyDeleteSelectedBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count चैटें हटाएँ? यह वापस नहीं हो सकता।',
      one: '$count चैट हटाएँ? यह वापस नहीं हो सकता।',
    );
    return '$_temp0';
  }

  @override
  String get historyDeleteAll => 'सभी हटाएँ';

  @override
  String get historyChatsDeleted => 'चैटें सफलतापूर्वक हटा दी गईं!';

  @override
  String get historySelectedChatsArchived => 'चुनी हुई चैटें आर्काइव हो गईं';

  @override
  String get historyTagSelectedTitle => 'चुनी हुई चैट को टैग करें';

  @override
  String get historyTagNameLabel => 'टैग का नाम';

  @override
  String get historySuggestions => 'सुझाव';

  @override
  String get historyRemoveTag => 'टैग हटाएँ';

  @override
  String get historyAddTag => 'टैग जोड़ें';

  @override
  String historyTagAdded(String tag) {
    return 'टैग \"$tag\" चैट में जोड़ा गया';
  }

  @override
  String historyTagRemoved(String tag) {
    return 'टैग \"$tag\" चैट से हटाया गया';
  }

  @override
  String get historyOpenChat => 'चैट खोलें';

  @override
  String get onboardingWelcomeTitle => 'Blorple में आपका स्वागत है';

  @override
  String get onboardingWelcomeBody =>
      'स्थानीय-प्रथम सहायक, जिसमें नेटवर्क नियंत्रण स्पष्ट है।\n\nइस फ़ोन पर मॉडल चलाएँ, या अपनी पसंद के Ollama या OpenAI-संगत सर्वर से जुड़ें। वैकल्पिक ऑनलाइन सुविधाएँ आपके नियंत्रण में रहती हैं।';

  @override
  String get onboardingSetupTitle => 'सेटअप और चैट';

  @override
  String get onboardingSetupBody =>
      'विश्वसनीय डिवाइस-आधारित मॉडल चुनें, या विश्वसनीय कंप्यूटर पर Ollama सर्वर से जुड़ें। Android/Termux बिल्ड प्रयोगात्मक हैं और Ollama द्वारा आधिकारिक रूप से समर्थित नहीं हैं।\n\nअलग-अलग मॉडल, सिस्टम प्रॉम्प्ट और थीम से अपने अनुभव को निजीकृत करें।';

  @override
  String get onboardingPrivacyTitle => 'गोपनीयता और कनेक्शन नियंत्रण';

  @override
  String get onboardingPrivacyBody =>
      'अपनी गोपनीयता मानकों के अनुसार नेटवर्क अनुमतियाँ कॉन्फ़िगर करें। सभी सेटिंग्स बाद में बदली जा सकती हैं।';

  @override
  String get onboardingAutoUpdateTitle => 'GitHub पर अपडेट स्वतः जाँचें?';

  @override
  String get onboardingAutoUpdateBody =>
      'नए रिलीज़ के लिए api.github.com से जुड़ता है। (डिफ़ॉल्ट: बंद)';

  @override
  String get onboardingOnlineModelsTitle =>
      'वैकल्पिक ऑनलाइन मॉडल ब्राउज़िंग की अनुमति दें?';

  @override
  String get onboardingOnlineModelsBody =>
      'डाउनलोड करने योग्य GGUF मॉडल के लिए Hugging Face पर खोज सक्षम करता है।';

  @override
  String get onboardingStrictOfflineTitle => 'सख़्त ऑफ़लाइन मोड सक्षम करें';

  @override
  String get onboardingStrictOfflineBody =>
      'ऐप स्तर पर सभी गैर-लूपबैक नेटवर्क कॉल ब्लॉक करता है।';

  @override
  String get onboardingGetStarted => 'शुरू करें';

  @override
  String get onboardingNext => 'आगे';

  @override
  String get setupTitle => 'अपना पहला मॉडल प्राप्त करें';

  @override
  String get setupIntro =>
      'मॉडल ही AI है। इस फ़ोन पर एक चलाएँ, या अपने नियंत्रण वाला सर्वर जोड़ें। आप इसे कभी भी बदल सकते हैं।';

  @override
  String get setupNoFitMessage =>
      'इस डिवाइस की मेमोरी और स्टोरेज में कोई कैटलॉग मॉडल फ़िट नहीं होता। आप अपना सर्वर इस्तेमाल कर सकते हैं या GGUF फ़ाइल आयात कर सकते हैं।';

  @override
  String setupCatalogError(String error) {
    return 'मॉडल कैटलॉग लोड नहीं हो सका: $error';
  }

  @override
  String setupDownloadTitle(String name) {
    return 'डाउनलोड करें: $name?';
  }

  @override
  String setupDownloadBody(int sizeMb, String license) {
    return '$sizeMb MB Hugging Face से, इसके प्रकाशित आकार और SHA-256 से जाँचकर, फिर इस फ़ोन पर निजी रूप से संग्रहीत किया जाएगा। मीटर वाले कनेक्शन पर Wi-Fi इस्तेमाल करें।\n\nलाइसेंस: $license।';
  }

  @override
  String get setupLicenseNotSupplied => 'कैटलॉग मेटाडेटा में उपलब्ध नहीं';

  @override
  String get setupDiscoveryOffTitle => 'मॉडल खोज बंद है';

  @override
  String get setupDiscoveryOffBody =>
      'सख़्त ऑफ़लाइन मोड या ऑनलाइन मॉडल ब्राउज़िंग चालू है, इसलिए कैटलॉग से संपर्क नहीं होगा। इसे बदलने के लिए एक कदम पीछे जाएँ, या GGUF फ़ाइल आयात करें या नीचे अपना सर्वर इस्तेमाल करें।';

  @override
  String get setupFindTitle => 'इस फ़ोन के लिए मॉडल खोजें';

  @override
  String get setupFindBody =>
      'Blorple आपकी खाली मेमोरी और स्टोरेज जाँचता है, फिर फ़िट होने वाले मॉडल दिखाता है। चुनने पर वह Hugging Face से डाउनलोड होता है; कोई व्यक्तिगत डेटा नहीं भेजा जाता।';

  @override
  String get setupFindModels => 'मॉडल खोजें';

  @override
  String get setupCheckingDevice => 'आपका डिवाइस और कैटलॉग जाँचा जा रहा है…';

  @override
  String get setupCouldNotLoad => 'मॉडल लोड नहीं हो सके';

  @override
  String get setupUnknownError => 'अज्ञात त्रुटि।';

  @override
  String get setupTryAgain => 'फिर प्रयास करें';

  @override
  String get setupHeadsUp => 'ध्यान दें';

  @override
  String setupDownloading(String name) {
    return 'डाउनलोड हो रहा है: $name';
  }

  @override
  String get setupModelGeneric => 'मॉडल';

  @override
  String get setupProgressStarting => 'शुरू हो रहा है…';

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
  String get setupCancelDownload => 'डाउनलोड रद्द करें';

  @override
  String setupInstalled(String name) {
    return '$name तैयार है';
  }

  @override
  String get setupModelFallbackTitle => 'मॉडल';

  @override
  String get setupInstalledBody =>
      'यह इंस्टॉल है और डिफ़ॉल्ट सेट है। चैट खोलने के लिए शुरू करें दबाएँ। पहला उत्तर मॉडल लोड करता है और कुछ समय ले सकता है।';

  @override
  String get setupUnknown => 'अज्ञात';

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
    return '$size · $license · $badge, इस डिवाइस पर अभी लोड-टेस्ट नहीं हुआ';
  }

  @override
  String setupDownloadModelTooltip(String name) {
    return 'डाउनलोड करें: $name';
  }

  @override
  String get setupOtherWays => 'शुरू करने के अन्य तरीके';

  @override
  String get setupOwnServerTitle => 'अपना Ollama या संगत सर्वर इस्तेमाल करें';

  @override
  String get setupOwnServerSubtitle => 'गोपनीयता और नेटवर्क में पता सेट करें';

  @override
  String get setupImportGguf => 'पहले से मौजूद GGUF फ़ाइल आयात करें';

  @override
  String get setupDecideLater => 'बाद में तय करें';

  @override
  String get setupDecideLaterSubtitle =>
      'जब मॉडल की ज़रूरत होगी, चैट आपका मार्गदर्शन करेगी';

  @override
  String setupDownloadFailed(String error) {
    return 'डाउनलोड पूरा नहीं हुआ: $error। कुछ भी इंस्टॉल नहीं हुआ; आप फिर प्रयास कर सकते हैं या दूसरा मॉडल चुन सकते हैं।';
  }

  @override
  String get setupDownload => 'डाउनलोड';

  @override
  String setupDeviceSummary(
    String totalRam,
    String freeRam,
    String freeStorage,
  ) {
    return 'यह डिवाइस: $totalRam RAM ($freeRam खाली), $freeStorage स्टोरेज खाली।';
  }

  @override
  String get setupPhaseDownloading => 'डाउनलोड हो रहा है';

  @override
  String get skillDetailsTitle => 'स्किल विवरण';

  @override
  String get skillNotFound => 'स्किल नहीं मिला';

  @override
  String get skillDescription => 'विवरण';

  @override
  String get skillSource => 'स्रोत';

  @override
  String get skillActive => 'सक्रिय और चल रहा है';

  @override
  String get skillDisabled => 'अक्षम / रुका हुआ';

  @override
  String get skillInstructions => 'स्किल निर्देश';

  @override
  String get cloudAgentEngineTitle => 'कोडिंग इंजन';

  @override
  String get cloudAgentLeavesPhone => 'इस फ़ोन से बाहर जाता है';

  @override
  String get cloudAgentLocalTitle => 'लोकल (ऑन-डिवाइस)';

  @override
  String get cloudAgentBridgeUpdateTitle => 'ब्रिज को v1.1.0+ पर अपडेट करें';

  @override
  String get cloudAgentEgressFilterTitle => 'बेस्ट-एफ़र्ट इग्रेस फ़िल्टर';

  @override
  String get cloudAgentConsentConfirm => 'मैं समझता हूँ';

  @override
  String get cloudAgentKeepLocal => 'केवल लोकल रखें';

  @override
  String get chatGptContinueButton => 'ChatGPT के साथ जारी रखें';

  @override
  String get chatGptUsingPlanBadge => 'ChatGPT प्लान उपयोग में';

  @override
  String get chatGptManageUsage => 'उपयोग प्रबंधित करें';

  @override
  String get chatGptSignOut => 'साइन आउट';

  @override
  String get backgroundTasksAgentCommands => 'एजेंट कमांड';

  @override
  String get backgroundTasksStop => 'रोकें';

  @override
  String get backgroundTasksStopTurn => 'टर्न रोकें';

  @override
  String get backgroundTasksStopTurnTitle => 'एजेंट टर्न रोकें?';

  @override
  String backgroundTasksStopTurnBody(String agent) {
    return 'इससे केवल यह कमांड ही नहीं, बल्कि $agent का मौजूदा टर्न रुक जाएगा।';
  }

  @override
  String get backgroundTasksManagedByClaude =>
      'बैकग्राउंड (Claude द्वारा प्रबंधित)';

  @override
  String get backgroundTasksInterrupted => 'बाधित';

  @override
  String get backgroundTasksUnknown => 'स्थिति अज्ञात';

  @override
  String get backgroundTasksOpenInChat => 'चैट में खोलें';

  @override
  String get backgroundTasksOutputTruncated =>
      'आउटपुट का अंतिम 512 KiB दिखाया जा रहा है।';

  @override
  String get bridgeStartButton => 'ब्रिज शुरू करें';

  @override
  String get bridgeStartCopied => '`blorple start` कॉपी किया गया';

  @override
  String get bridgeUpdateRunCommand =>
      'ब्रिज अपडेट करें: `blorple update` चलाएं';

  @override
  String get bridgeUpdateUseSetup =>
      'ब्रिज अपडेट करें: सेटअप कमांड चलाएं (1.3.0 से पहले `blorple update` नहीं है)';

  @override
  String get bridgeUpdateCopyButton => 'अपडेट कॉपी करें';

  @override
  String get bridgeUpdateCopied => 'अपडेट कमांड कॉपी किया गया';

  @override
  String get bridgeCommandsDocTitle => 'ब्रिज कमांड (blorple)';

  @override
  String get liteModeTitle => 'लाइट मोड';

  @override
  String get liteSuggestionTitle => 'लाइट मोड आज़माएं';

  @override
  String get liteSuggestionTurnOn => 'चालू करें';

  @override
  String get liteSuggestionDismiss => 'अभी नहीं';

  @override
  String liteOfferSmallestModel(String model) {
    return 'कोई स्थानीय मॉडल इंस्टॉल नहीं है। $model प्राप्त करें?';
  }

  @override
  String get liteOfferDownloadAction => 'प्राप्त करें';

  @override
  String get handoffSnapshotTitle => 'स्नैपशॉट';

  @override
  String get handoffGoal => 'लक्ष्य';

  @override
  String get handoffConstraints => 'प्रतिबंध';

  @override
  String get handoffDecisions => 'निर्णय';

  @override
  String get handoffProgress => 'प्रगति';

  @override
  String get handoffOpenQuestions => 'खुले प्रश्न';

  @override
  String get handoffSave => 'सहेजें';

  @override
  String get loadToolsWhenNeededTitle => 'जरूरत पड़ने पर टूल लोड करें';

  @override
  String get mcpToolPinnedBadge => 'पिन किया गया';

  @override
  String contextToolTokensSaved(String tokens) {
    return '$tokens टूल टोकन बचाए गए';
  }

  @override
  String get projectsTitle => 'प्रोजेक्ट्स';

  @override
  String get projectNew => 'नया प्रोजेक्ट';

  @override
  String get projectEdit => 'प्रोजेक्ट संपादित करें';

  @override
  String get projectDelete => 'प्रोजेक्ट हटाएं';

  @override
  String get projectDeleteTitle => 'प्रोजेक्ट हटाएं?';

  @override
  String get projectDeleteChats => 'चैट हटाएं';

  @override
  String get projectDeleteFiles => 'फ़ाइलें हटाएं';

  @override
  String get projectTabChats => 'चैट';

  @override
  String get projectTabFiles => 'फ़ाइलें';

  @override
  String get projectTabMemory => 'मेमोरी';

  @override
  String get projectNewChat => 'प्रोजेक्ट में नई चैट';

  @override
  String get projectMoveChat => 'प्रोजेक्ट में ले जाएं';

  @override
  String get projectNoneOption => 'कोई प्रोजेक्ट नहीं';

  @override
  String get projectNameLabel => 'प्रोजेक्ट का नाम';

  @override
  String get projectPersonaLabel => 'पर्सोना';

  @override
  String get projectModelLabel => 'डिफ़ॉल्ट मॉडल';

  @override
  String get projectNoDefault => 'डिफ़ॉल्ट';

  @override
  String get projectRerollAvatar => 'अवतार बदलें';

  @override
  String get projectAddFile => 'फ़ाइल जोड़ें';

  @override
  String get projectAssignExistingFile => 'फ़ाइल लिंक करें';

  @override
  String get projectRemoveFromProject => 'प्रोजेक्ट से हटाएं';

  @override
  String get projectNoChats => 'अभी कोई चैट नहीं';

  @override
  String get projectNoFiles => 'अभी कोई फ़ाइल नहीं';

  @override
  String get projectMemoryHint => 'प्रोजेक्ट मेमोरी…';

  @override
  String get projectSave => 'सहेजें';

  @override
  String get projectCreate => 'बनाएं';

  @override
  String get automationsTitle => 'ऑटोमेशन';

  @override
  String get automationNew => 'नया ऑटोमेशन';

  @override
  String get automationEdit => 'ऑटोमेशन संपादित करें';

  @override
  String get automationDelete => 'ऑटोमेशन हटाएं';

  @override
  String get automationDeleteTitle => 'ऑटोमेशन हटाएं?';

  @override
  String get automationEmpty => 'अभी कोई ऑटोमेशन नहीं';

  @override
  String get automationNameLabel => 'नाम';

  @override
  String get automationSourceLabel => 'स्रोत';

  @override
  String get automationSourceUrl => 'URL';

  @override
  String get automationSourceRss => 'फ़ीड';

  @override
  String get automationSourceProjectFiles => 'प्रोजेक्ट फ़ाइलें';

  @override
  String get automationSourceNotes => 'नोट्स';

  @override
  String get automationUrlLabel => 'URL';

  @override
  String get automationAllNotes => 'सभी नोट्स';

  @override
  String get automationNoteLabel => 'नोट';

  @override
  String get automationPromptLabel => 'निर्देश';

  @override
  String get automationScheduleLabel => 'शेड्यूल';

  @override
  String get automationScheduleHourly => '1 घंटा';

  @override
  String get automationScheduleSixHours => '6 घंटे';

  @override
  String get automationScheduleDaily => 'दैनिक';

  @override
  String get automationWifiOnly => 'केवल Wi-Fi पर';

  @override
  String get automationAutoRun => 'ऐप खुलने पर चलाएं';

  @override
  String get automationCheckNow => 'अभी जांचें';

  @override
  String get automationRunNow => 'अभी चलाएं';

  @override
  String get automationOpenChat => 'चैट खोलें';

  @override
  String get automationHistory => 'इतिहास';

  @override
  String get automationNoHistory => 'अभी कोई जांच नहीं';

  @override
  String automationStatusQueued(int count) {
    return '$count कतार में';
  }

  @override
  String get automationStatusUnchanged => 'कोई बदलाव नहीं';

  @override
  String get automationStatusBlocked => 'ऑफ़लाइन';

  @override
  String get automationStatusError => 'त्रुटि';

  @override
  String get automationStatusDone => 'पूर्ण';

  @override
  String get errorLogTitle => 'गड़बड़ी का लॉग';

  @override
  String get errorLogExport => 'लॉग एक्सपोर्ट करें';

  @override
  String get errorLogClearTooltip => 'लॉग साफ़ करें';

  @override
  String get errorLogClearTitle => 'गड़बड़ी का लॉग साफ़ करें?';

  @override
  String get errorLogClearDescription =>
      'इससे सेव की गई सभी जाँच प्रविष्टियाँ हट जाएँगी।';

  @override
  String get errorLogClear => 'साफ़ करें';

  @override
  String get errorLogCleared => 'गड़बड़ी का लॉग साफ़ कर दिया गया';

  @override
  String get errorLogSeverity => 'गंभीरता';

  @override
  String get errorLogCategory => 'श्रेणी';

  @override
  String get errorLogAllSeverities => 'सभी स्तर';

  @override
  String get errorLogAllCategories => 'सभी श्रेणियाँ';

  @override
  String get errorLogEmpty => 'कोई गड़बड़ी दर्ज नहीं हुई';

  @override
  String get errorLogEmptyHint =>
      'अगर किसी समस्या पर ध्यान देने की ज़रूरत होगी, तो यहाँ जाँच की जानकारी दिखेगी।';

  @override
  String get errorLogAll => 'सभी';

  @override
  String get errorLogTime => 'समय';

  @override
  String get errorLogDetails => 'विवरण';

  @override
  String get errorLogSuggestedFix => 'सुझाया गया समाधान';

  @override
  String get errorLogStackTrace => 'स्टैक ट्रेस';

  @override
  String get errorLogClose => 'बंद करें';

  @override
  String get errorLogInfo => 'जानकारी';

  @override
  String get errorLogWarning => 'चेतावनी';

  @override
  String get errorLogError => 'गड़बड़ी';

  @override
  String get errorLogCritical => 'गंभीर';

  @override
  String get errorLogConnection => 'कनेक्शन';

  @override
  String get errorLogModelLoading => 'मॉडल लोड करना';

  @override
  String get errorLogInference => 'इन्फ़रेंस';

  @override
  String get errorLogStorage => 'स्टोरेज';

  @override
  String get errorLogNetwork => 'नेटवर्क';

  @override
  String get errorLogPermission => 'अनुमति';

  @override
  String get reportBugTitle => 'बग की रिपोर्ट करें';

  @override
  String get reportBugPrompt => 'क्या हुआ?';

  @override
  String get reportBugOpenGithub => 'GitHub पर इश्यू खोलें';

  @override
  String get reportBugShareLog => 'गड़बड़ी के लॉग के साथ शेयर करें';

  @override
  String get cloudTitle => 'Supabase बैकअप';

  @override
  String get cloudQuestion => 'क्या आपका Supabase प्रोजेक्ट है?';

  @override
  String get cloudYesConnect => 'हाँ, इसे जोड़ें';

  @override
  String get cloudCreateProject => 'मुफ़्त प्रोजेक्ट बनाएँ';

  @override
  String get cloudAutomatic => 'अपने आप';

  @override
  String get cloudByHand => 'ख़ुद से';

  @override
  String get cloudProjectUrl => 'प्रोजेक्ट URL';

  @override
  String get cloudPublishableKey => 'पब्लिशेबल की';

  @override
  String get cloudCopySql => 'SQL कॉपी करें';

  @override
  String get cloudSqlCopied => 'SQL कॉपी हो गया';

  @override
  String get cloudOpenSqlEditor => 'SQL एडिटर खोलें';

  @override
  String get cloudAccessToken => 'एक्सेस टोकन';

  @override
  String get cloudTokenNote =>
      'सेटअप में एक बार इस्तेमाल होता है। कभी सेव नहीं होता।';

  @override
  String get cloudCreateToken => 'टोकन बनाएँ';

  @override
  String get cloudSkipConfirmation => 'ईमेल पुष्टि छोड़ें';

  @override
  String get cloudConnect => 'जोड़ें';

  @override
  String get cloudLogIn => 'लॉग इन';

  @override
  String get cloudSignUp => 'साइन अप';

  @override
  String get cloudEmail => 'ईमेल';

  @override
  String get cloudPassword => 'पासवर्ड';

  @override
  String get cloudOtherProject => 'दूसरा प्रोजेक्ट इस्तेमाल करें';

  @override
  String get cloudChecking => 'बदलाव देखे जा रहे हैं';

  @override
  String cloudRestoring(String what) {
    return 'वापस ला रहे हैं: $what';
  }

  @override
  String cloudBackingUp(String what) {
    return 'बैकअप हो रहा है: $what';
  }

  @override
  String get cloudNotYet => 'अभी तक बैकअप नहीं हुआ';

  @override
  String cloudBackedUp(String when) {
    return 'बैकअप हुआ $when';
  }

  @override
  String get cloudBringBack => 'इन्हें वापस लाएँ';

  @override
  String get cloudDeleteToo => 'बैकअप से भी हटाएँ';

  @override
  String cloudFilesTooLarge(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count फ़ाइलें बैकअप के लिए बहुत बड़ी हैं',
      one: '1 फ़ाइल बैकअप के लिए बहुत बड़ी है',
    );
    return '$_temp0';
  }

  @override
  String get cloudContinue => 'जारी रखें';

  @override
  String get cloudBackUpNow => 'अभी बैकअप लें';

  @override
  String get cloudAutomaticBackup => 'अपने आप बैकअप';

  @override
  String get cloudUnlockKeys => 'सेव की गई API कुंजियाँ खोलें';

  @override
  String get cloudViewData => 'Supabase में अपना डेटा देखें';

  @override
  String get cloudSignOut => 'साइन आउट';

  @override
  String get cloudSignOutMessage =>
      'आपकी चैट इस फ़ोन पर रहेंगी। Supabase प्रोजेक्ट भी सेव रहेगा, इसलिए दोबारा लॉग इन के लिए सिर्फ़ पासवर्ड चाहिए।';

  @override
  String get cloudDisconnect => 'प्रोजेक्ट हटाएँ';

  @override
  String get cloudDisconnectMessage =>
      'यह फ़ोन प्रोजेक्ट को भूल जाएगा। आपका बैकअप और फ़ोन की हर चीज़ बनी रहेगी।';

  @override
  String get cloudCancel => 'रद्द करें';

  @override
  String get cloudDelete => 'हटाएँ';

  @override
  String cloudMassDeleteTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'बैकअप से $count आइटम हटाएँ?',
      one: 'बैकअप से 1 आइटम हटाएँ?',
    );
    return '$_temp0';
  }

  @override
  String get cloudMassDeleteMessage =>
      'ये इस फ़ोन से पहले ही हट चुके हैं। इसके बाद इन्हें वापस नहीं लाया जा सकता।';

  @override
  String get cloudOtherAccountTitle => 'दूसरा खाता';

  @override
  String get cloudOtherAccountMessage =>
      'इस फ़ोन का बैकअप किसी और खाते में था। जारी रखने पर इस फ़ोन की हर चीज़ अभी इस्तेमाल किए खाते में जुड़ जाएगी।';

  @override
  String get cloudUnlock => 'खोलें';

  @override
  String get cloudOldPassword => 'पुराना पासवर्ड';

  @override
  String get cloudReplaceKeys => 'नई कुंजियों से शुरू करें';

  @override
  String get cloudReplaceKeysMessage =>
      'पुराने पासवर्ड से बैकअप में सेव API कुंजियाँ हट जाएँगी। इस फ़ोन की कुंजियाँ फिर से सेव होंगी।';

  @override
  String get cloudStepChats => 'चैट';

  @override
  String get cloudStepCode => 'Code सेशन';

  @override
  String get cloudStepDocuments => 'दस्तावेज़';

  @override
  String get cloudStepFiles => 'फ़ाइलें';

  @override
  String get cloudStepSettings => 'सेटिंग';

  @override
  String get cloudStepOther => 'बाकी सब';

  @override
  String get cloudErrorUrl => 'यह Supabase प्रोजेक्ट का पता नहीं है।';

  @override
  String get cloudErrorKey =>
      'यह कुंजी इस प्रोजेक्ट की नहीं है। पब्लिशेबल की इस्तेमाल करें।';

  @override
  String get cloudErrorSecretKey =>
      'यह सीक्रेट की है। इससे आपके प्रोजेक्ट पर पूरा नियंत्रण मिलता है, इसलिए Blorple इसे नहीं लेता। पब्लिशेबल की इस्तेमाल करें।';

  @override
  String get cloudErrorUnreachable =>
      'आपके Supabase प्रोजेक्ट ने जवाब नहीं दिया। अपना कनेक्शन देखें।';

  @override
  String get cloudErrorBlocked =>
      'सख़्त ऑफ़लाइन मोड इसे रोक रहा है। इसे प्राइवेसी और नेटवर्क में बंद करें।';

  @override
  String get cloudErrorPaused =>
      'आपका Supabase प्रोजेक्ट रुका हुआ है। इसे Supabase डैशबोर्ड में फिर से चालू करें।';

  @override
  String get cloudErrorSetup =>
      'Blorple की टेबल नहीं मिलीं। अपने प्रोजेक्ट में SQL चलाएँ, फिर कोशिश करें।';

  @override
  String get cloudErrorUpdate =>
      'यह बैकअप नए वर्शन से बना है। Blorple अपडेट करें।';

  @override
  String get cloudErrorToken =>
      'Supabase ने यह टोकन नहीं माना। इसे इस प्रोजेक्ट के डेटाबेस, ऑथ सेटिंग और API कुंजियों की अनुमति चाहिए।';

  @override
  String get cloudErrorPassword => 'ईमेल या पासवर्ड गलत है।';

  @override
  String get cloudErrorEmailTaken => 'इस ईमेल का खाता पहले से है। लॉग इन करें।';

  @override
  String get cloudErrorEmail => 'ईमेल पता जाँचें।';

  @override
  String get cloudErrorConfirm =>
      'पहले अपना ईमेल पुष्ट करें, फिर लॉग इन करें। इसे छोड़ने के लिए प्रोजेक्ट की ऑथ सेटिंग में “Confirm email” बंद करें।';

  @override
  String get cloudErrorWeak => 'थोड़ा लंबा पासवर्ड चुनें।';

  @override
  String get cloudErrorSignups => 'प्रोजेक्ट की ऑथ सेटिंग में साइन अप बंद है।';

  @override
  String get cloudErrorSession => 'कृपया फिर से लॉग इन करें।';

  @override
  String get cloudErrorFull => 'आपके Supabase प्रोजेक्ट में जगह नहीं बची।';

  @override
  String get cloudErrorRate =>
      'Supabase व्यस्त है। Blorple थोड़ी देर में फिर कोशिश करेगा।';

  @override
  String get cloudErrorVault => 'ये कुंजियाँ पुराने पासवर्ड से बंद हैं।';

  @override
  String get cloudErrorMassDelete =>
      'इस फ़ोन से कई चीज़ें हट गई हैं। बैकअप से अभी कुछ नहीं हटाया गया।';

  @override
  String get cloudErrorServer =>
      'आपके Supabase प्रोजेक्ट में कुछ गड़बड़ हुई। जानकारी एरर लॉग और Supabase में है।';

  @override
  String get showPassword => 'दिखाएँ';

  @override
  String get hidePassword => 'छिपाएँ';

  @override
  String get connectorsSheetTitle => 'कनेक्टर';

  @override
  String get connectorsAdd => 'जोड़ें';

  @override
  String get connectorsOffline => 'सख़्त ऑफ़लाइन चालू है।';

  @override
  String get connectorOther => 'कोई और MCP सर्वर';

  @override
  String get connectorSignIn => 'साइन इन करें';

  @override
  String get connectorSignOut => 'साइन आउट करें';

  @override
  String get connectorConnect => 'कनेक्ट करें';

  @override
  String get connectorDismiss => 'हटाएं';

  @override
  String get connectorGetToken => 'टोकन लें';

  @override
  String get connectorReads => 'बिना पूछे पढ़ें';

  @override
  String connectorNeedsSignIn(String name) {
    return '$name में साइन इन करना होगा';
  }

  @override
  String connectorNotConnected(String name) {
    return '$name कनेक्ट नहीं है';
  }

  @override
  String connectorToolCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count टूल',
      one: '1 टूल',
    );
    return '$_temp0';
  }

  @override
  String get connectorsConnectService => 'सेवा कनेक्ट करें';

  @override
  String get connectorFolders => 'फ़ोन के फ़ोल्डर';

  @override
  String get connectorFolderAdd => 'फ़ोन फ़ोल्डर';

  @override
  String get connectorFolderRemove => 'फ़ोल्डर हटाएँ';

  @override
  String get connectorFolderMissing => 'नहीं मिला';

  @override
  String get mcpProgramTitle => 'डिवाइस पर प्रोग्राम';

  @override
  String get mcpProgramCommand => 'कमांड या JSON कॉन्फ़िग';

  @override
  String get mcpProgramName => 'नाम';

  @override
  String get mcpProgramVariables => 'वेरिएबल';

  @override
  String get mcpProgramDevice => 'डिवाइस';

  @override
  String get mcpProgramReview => 'जाँचें';

  @override
  String get mcpProgramRemove => 'हटाएँ';

  @override
  String get mcpProgramBack => 'वापस';

  @override
  String get mcpProgramRun => 'मंज़ूर करके चलाएँ';

  @override
  String get mcpProgramStarting => 'शुरू हो रहा है…';

  @override
  String get mcpProgramDone => 'हो गया';

  @override
  String get mcpProgramPair => 'डिवाइस कनेक्ट करें';

  @override
  String get mcpProgramNeedsDevice =>
      'इसके लिए Code में Termux या कंप्यूटर कनेक्ट होना चाहिए।';

  @override
  String mcpProgramRunTitle(String device) {
    return 'इसे $device पर चलाएँ?';
  }

  @override
  String mcpProgramWarning(String device) {
    return 'यह $device पर आपके यूज़र के तौर पर फ़ाइलें पढ़ सकता है और ऑनलाइन जा सकता है। सिर्फ़ भरोसेमंद प्रोग्राम चलाएँ।';
  }

  @override
  String get usageTitle => 'उपयोग';

  @override
  String get usageRefresh => 'उपयोग रीफ़्रेश करें';

  @override
  String get usageLimitsTab => 'सीमाएँ';

  @override
  String get usageModelsTab => 'मॉडल के अनुसार';

  @override
  String get usageNoDevice => 'कोई डिवाइस कनेक्ट नहीं है';

  @override
  String get usageConnectDevice => 'डिवाइस कनेक्ट करें';

  @override
  String get usageNoAgents => 'इस डिवाइस पर कोई कोडिंग एजेंट नहीं है';

  @override
  String get usageNoTokens => 'इस अवधि में कोई टोकन उपयोग नहीं हुआ';

  @override
  String get usageToday => 'आज';

  @override
  String usageDays(int count) {
    return '$count दिन';
  }

  @override
  String usageHours(int count) {
    return '$count घंटे';
  }

  @override
  String get usageDaily => 'दैनिक';

  @override
  String get usageWeekly => 'साप्ताहिक';

  @override
  String get usageMonthly => 'मासिक';

  @override
  String get usageLimit => 'सीमा';

  @override
  String usageLeft(int percent) {
    return '$percent% बाकी';
  }

  @override
  String usageResetsIn(String time) {
    return '$time में रीसेट होगा';
  }

  @override
  String get usageHasReset => 'रीसेट हो चुका है। देखने के लिए रीफ़्रेश करें।';

  @override
  String usageChecked(String time) {
    return 'जाँचा गया: $time';
  }

  @override
  String get usageJustNow => 'अभी';

  @override
  String usageAgo(String time) {
    return '$time पहले';
  }

  @override
  String usageSpanDaysHours(int days, int hours) {
    return '$days दिन $hours घं';
  }

  @override
  String usageSpanDays(int days) {
    return '$days दिन';
  }

  @override
  String usageSpanHoursMinutes(int hours, int minutes) {
    return '$hours घं $minutes मि';
  }

  @override
  String usageSpanHours(int hours) {
    return '$hours घं';
  }

  @override
  String usageSpanMinutes(int minutes) {
    return '$minutes मि';
  }

  @override
  String usageTokens(String count) {
    return '$count टोकन';
  }

  @override
  String usageInput(String count) {
    return '$count इनपुट';
  }

  @override
  String usageOutput(String count) {
    return '$count आउटपुट';
  }

  @override
  String usageCached(String count) {
    return '$count कैश';
  }

  @override
  String get usageNoPlan => 'इस साइन-इन पर कोई प्लान सीमा नहीं है';

  @override
  String get usageNotReported => 'सीमाएँ नहीं बताता';

  @override
  String get usageSignIn => 'सीमाएँ देखने के लिए इस एजेंट में साइन इन करें';

  @override
  String usageNoModelCounts(String name) {
    return '$name मॉडल के अनुसार टोकन नहीं बताता';
  }

  @override
  String get usageStrictOffline =>
      'सख़्त ऑफ़लाइन मोड चालू है, इसलिए सीमाएँ नहीं जाँची गईं';

  @override
  String usageUnreachable(String name) {
    return '$name से कनेक्ट नहीं हो सका';
  }

  @override
  String get usageUpdateBridge => 'उपयोग देखने के लिए ब्रिज अपडेट करें';

  @override
  String get serverAllowedDevices => 'अनुमति वाले डिवाइस';

  @override
  String get connectDeviceTitle => 'डिवाइस कनेक्ट करें';

  @override
  String get connectDeviceScanHint =>
      'दूसरे डिवाइस के ब्राउज़र में चैट करने के लिए स्कैन करें';

  @override
  String get connectDeviceNotEncrypted =>
      'आपके नेटवर्क पर ट्रैफ़िक एन्क्रिप्ट नहीं होता';

  @override
  String get connectDeviceQrLabel => 'पते और कुंजी वाला QR कोड';

  @override
  String get connectDeviceAddress => 'पता';

  @override
  String get connectDeviceKey => 'API कुंजी';

  @override
  String get connectDeviceVariables => 'वेरिएबल';

  @override
  String get connectDeviceCopySettings => 'सेटिंग कॉपी करें';

  @override
  String get connectDeviceCopied => 'कॉपी हो गया';

  @override
  String get connectDeviceRecent => 'हाल के डिवाइस';

  @override
  String get connectDeviceBlocked => 'ब्लॉक किया गया';

  @override
  String get connectDeviceNoNetwork => 'पहले वाई-फ़ाई से कनेक्ट करें';

  @override
  String get replySettingsTitle => 'उत्तर सेटिंग्स';

  @override
  String get replySettingsAdvanced => 'उन्नत';

  @override
  String get replySettingsReset => 'रीसेट';

  @override
  String get replySettingsMinP => 'Min-P';

  @override
  String get replySettingsTopK => 'Top-K';

  @override
  String get replySettingsRepeatPenalty => 'दोहराव दंड';

  @override
  String get replySettingsPresencePenalty => 'उपस्थिति दंड';

  @override
  String get replySettingsFrequencyPenalty => 'आवृत्ति दंड';

  @override
  String get replySettingsSeed => 'सीड';

  @override
  String get replySettingsMaxTokens => 'अधिकतम टोकन';

  @override
  String get replySettingsUnsupported =>
      'इस मॉडल की सैंपलिंग सेटिंग्स मॉडल स्वयं प्रबंधित करता है।';

  @override
  String get replySettingsApply => 'लागू करें';

  @override
  String get chatTemplateLabel => 'चैट टेम्पलेट';

  @override
  String get chatTemplateFromFile => 'फ़ाइल से';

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
  String get chatTemplatePlain => 'सादा पूर्णता';

  @override
  String get chatTemplateOverrideWarning =>
      'गलत टेम्पलेट से उत्तर खराब हो सकते हैं।';

  @override
  String get lorebooksTitle => 'लोरबुक';

  @override
  String get lorebooksEmpty => 'अभी कोई लोरबुक नहीं है';

  @override
  String get lorebooksCreate => 'लोरबुक बनाएँ';

  @override
  String get lorebooksImport => 'लोरबुक आयात करें';

  @override
  String get lorebooksEdit => 'लोरबुक संपादित करें';

  @override
  String get lorebooksDelete => 'लोरबुक हटाएँ';

  @override
  String get lorebooksDeleteTitle => 'लोरबुक हटाएँ?';

  @override
  String lorebooksDeleteMessage(String name) {
    return '\"$name\" और उसकी सभी प्रविष्टियाँ हटाएँ?';
  }

  @override
  String get lorebooksNameLabel => 'नाम';

  @override
  String get lorebooksScanDepth => 'स्कैन गहराई';

  @override
  String get lorebooksBudgetPercent => 'टोकन बजट';

  @override
  String get lorebooksRecursive => 'पुनरावर्ती स्कैन';

  @override
  String lorebooksEntryCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count प्रविष्टियाँ',
      one: '1 प्रविष्टि',
    );
    return '$_temp0';
  }

  @override
  String get lorebooksEntriesEmpty => 'अभी कोई प्रविष्टि नहीं है';

  @override
  String get lorebooksAddEntry => 'प्रविष्टि जोड़ें';

  @override
  String get lorebooksEditEntry => 'प्रविष्टि संपादित करें';

  @override
  String get lorebooksDeleteEntryTitle => 'प्रविष्टि हटाएँ?';

  @override
  String get lorebooksDeleteEntryMessage =>
      'क्या इस लोरबुक प्रविष्टि को हटाना है?';

  @override
  String get lorebooksEntryKeys => 'कुंजियाँ';

  @override
  String get lorebooksEntryContent => 'पाठ';

  @override
  String get lorebooksEntryConstant => 'हमेशा चालू';

  @override
  String get lorebooksEntryOrder => 'क्रम';

  @override
  String get lorebooksEntryTitle => 'शीर्षक';

  @override
  String get lorebooksEntrySecondaryKeys => 'द्वितीयक कुंजियाँ';

  @override
  String get lorebooksEntrySelectiveLogic => 'द्वितीयक तर्क';

  @override
  String get lorebooksEntryCaseSensitive => 'अक्षर-संवेदी';

  @override
  String get lorebooksEntryMatchWholeWords => 'पूरे शब्द मिलाएँ';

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
    return '\"$name\" आयात किया गया';
  }

  @override
  String get lorebooksLinkedSection => 'जुड़ी हुई लोरबुक';

  @override
  String get lorebooksManage => 'लोरबुक प्रबंधित करें';

  @override
  String get lorebooksSave => 'सहेजें';

  @override
  String get lorebooksDeleteAction => 'हटाएँ';

  @override
  String get ragSearchOptionsTitle => 'खोज विकल्प';

  @override
  String get ragSearchSourcesLabel => 'खोज स्रोत';

  @override
  String get ragSourceDocuments => 'दस्तावेज़';

  @override
  String get ragSourceMemories => 'स्मृतियाँ';

  @override
  String get ragSourceBoth => 'दोनों';

  @override
  String get ragQueryRewriteTitle => 'क्वेरी पुनर्लेखन';

  @override
  String get ragHydeTitle => 'काल्पनिक उत्तर (HyDE)';

  @override
  String get ragListwiseRerankTitle => 'सूची-आधारित पुनर्रैंकिंग';

  @override
  String get ragReindexDocuments => 'दस्तावेज़ फिर से इंडेक्स करें';

  @override
  String get ragReindexDocument => 'फिर से इंडेक्स करें';

  @override
  String ragReindexDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count दस्तावेज़ फिर से इंडेक्स हुए',
      one: '1 दस्तावेज़ फिर से इंडेक्स हुआ',
      zero: 'सभी दस्तावेज़ अद्यतन हैं',
    );
    return '$_temp0';
  }

  @override
  String get ragNeedsReview => 'समीक्षा आवश्यक';

  @override
  String get ragOcrConfidenceSection => 'पृष्ठ OCR विश्वास स्तर';

  @override
  String ragOcrPageConfidence(int page, int percent) {
    return 'पृष्ठ $page: $percent%';
  }

  @override
  String get ragOcrConfidenceUnavailable =>
      'प्रति-पृष्ठ OCR विश्वास स्तर उपलब्ध नहीं था।';

  @override
  String get ragIndexingCancelled => 'दस्तावेज़ इंडेक्सिंग रद्द की गई।';

  @override
  String get ragCancelIndexing => 'रद्द करें';

  @override
  String get ragEditMemoryTitle => 'स्मृति संपादित करें';

  @override
  String get ragSaveChanges => 'सहेजें';

  @override
  String get replyVersionPrevious => 'पिछला संस्करण';

  @override
  String get replyVersionNext => 'अगला संस्करण';

  @override
  String replyVersionCounter(int current, int total) {
    return 'संस्करण $current / $total';
  }

  @override
  String get replyRegenerate => 'फिर से बनाएँ';

  @override
  String get replyDeleteVersion => 'यह संस्करण हटाएँ';

  @override
  String get replyMoreActions => 'जवाब के अन्य विकल्प';

  @override
  String get temporaryChat => 'अस्थायी चैट';

  @override
  String get temporaryChatBadge => 'अस्थायी';

  @override
  String get temporaryChatTurnOff => 'अस्थायी चैट बंद करें';

  @override
  String get temporaryChatEmptyHint => 'इतिहास या मेमोरी में सहेजा नहीं जाता।';

  @override
  String get temporaryChatKeep => 'चैट सहेजें';

  @override
  String get temporaryChatLeaveTitle => 'अस्थायी चैट छोड़ें?';

  @override
  String get temporaryChatLeaveBody =>
      'यह चैट सहेजी नहीं गई है। इसे इतिहास में रखें या हटा दें?';

  @override
  String get temporaryChatDelete => 'हटाएँ';

  @override
  String get modelFitFilterChip => 'आपके फ़ोन के लिए उपयुक्त';

  @override
  String get modelFitSortOption => 'आपके फ़ोन के लिए उपयुक्त';

  @override
  String get modelFitBadgeFits => 'उपयुक्त (अनुमान)';

  @override
  String get modelFitBadgeTight => 'कसा हुआ (अनुमान)';

  @override
  String get modelFitBadgeTooLarge => 'बहुत बड़ा (अनुमान)';

  @override
  String get modelFitBadgeUnknown => 'अज्ञात';

  @override
  String get modelFitEstimateNote =>
      'फ़ाइल के आकार और फ़ोन की RAM के आधार पर अनुमान।';

  @override
  String get storageTitle => 'स्टोरेज';

  @override
  String get storageFreeSpace => 'खाली स्थान';

  @override
  String get storageFreeSpaceUnknown => 'अज्ञात';

  @override
  String get storageModelsUsed => 'मॉडल';

  @override
  String get storageLeftoversSection => 'बचे हुए अधूरे डाउनलोड';

  @override
  String get storageInstalledSection => 'इंस्टॉल किए गए मॉडल';

  @override
  String get storageNoModels => 'कोई मॉडल संग्रहीत नहीं है';

  @override
  String get storageQuantUnknown => 'अज्ञात क्वांटाइज़ेशन';

  @override
  String get storageVerified => 'सत्यापित';

  @override
  String get storageHashAvailable => 'जाँचा नहीं गया';

  @override
  String get storageNoHashKnown => 'कोई हैश ज्ञात नहीं';

  @override
  String get storageChecksumMismatch => 'चेकसम मेल नहीं खाता';

  @override
  String get storageVerifyFile => 'फ़ाइल सत्यापित करें';

  @override
  String get storageVerifying => 'सत्यापित किया जा रहा है…';

  @override
  String get storageVerifyPassed => 'SHA-256 सत्यापित';

  @override
  String get storageVerifyFailed =>
      'SHA-256 मेल नहीं खाया — फ़ाइल अधूरी या ख़राब हो सकती है';

  @override
  String get storageVerifyNoHash =>
      'इस फ़ाइल के लिए कोई विश्वसनीय SHA-256 हैश ज्ञात नहीं है';

  @override
  String storageVerifyError(String error) {
    return 'सत्यापन विफल रहा: $error';
  }

  @override
  String storageDeleteModelTitle(String name) {
    return '$name हटाएँ?';
  }

  @override
  String storageDeleteModelBody(String size) {
    return 'डिवाइस स्टोरेज से $size हटाता है।';
  }

  @override
  String get storageDeleteLeftoverTitle => 'अधूरी फ़ाइल हटाएँ?';

  @override
  String storageDeleteLeftoverBody(String name, String size) {
    return 'बची हुई फ़ाइल $name ($size) हटाता है।';
  }

  @override
  String get storageDeleteAllLeftovers => 'सब साफ़ करें';

  @override
  String get storageDeleteAllLeftoversTitle =>
      'सभी बची हुई अधूरी फ़ाइलें हटाएँ?';

  @override
  String storageDeleteAllLeftoversBody(int count, String size) {
    return '$count बची हुई अधूरी फ़ाइलें ($size) हटाता है।';
  }

  @override
  String get storageDeleteAction => 'हटाएँ';

  @override
  String storageDeletedMessage(String name) {
    return '$name हटाया गया';
  }

  @override
  String get abiUnsupportedTitle => 'ऑन-डिवाइस मॉडल उपलब्ध नहीं';

  @override
  String abiUnsupportedBody(String abi) {
    return 'इस फ़ोन ($abi) में ऑन-डिवाइस मॉडल रनटाइम नहीं है। इसके बजाय Ollama या OpenAI-संगत सर्वर जैसे रिमोट प्रोवाइडर का उपयोग करें।';
  }

  @override
  String get abiCactusUnsupportedTitle => 'Cactus रनटाइम उपलब्ध नहीं';

  @override
  String abiCactusUnsupportedBody(String abi) {
    return 'इस डिवाइस ($abi) में Cactus रनटाइम शामिल नहीं है। इसके बजाय GGUF मॉडल डाउनलोड करें या रिमोट प्रोवाइडर का उपयोग करें।';
  }

  @override
  String get abiOpenProvidersAction => 'प्रोवाइडर खोलें';

  @override
  String get ollamaTreatAsVisionTitle => 'विज़न मॉडल मानें';

  @override
  String get ollamaVisionSetByYou => 'आपके द्वारा सेट';

  @override
  String get ollamaVisionSetByYouNotice =>
      'विज़न आपके द्वारा सक्षम किया गया है (Ollama द्वारा सत्यापित नहीं)।';

  @override
  String get ollamaVisionBadge => 'विज़न · आपके द्वारा सेट';

  @override
  String get ragIndexAgain => 'फिर से इंडेक्स करें';

  @override
  String ragDocumentsNeedReindex(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count दस्तावेज़ों को फिर से इंडेक्स करना होगा',
      one: '1 दस्तावेज़ को फिर से इंडेक्स करना होगा',
    );
    return '$_temp0';
  }

  @override
  String get ragEmbedderMissingNotice =>
      'एम्बेडिंग मॉडल इंस्टॉल नहीं है। डाउनलोड होने तक कीवर्ड से खोज की जा रही है।';

  @override
  String ragEmbedderBrokenNotice(String error) {
    return 'एम्बेडिंग मॉडल चल नहीं सका ($error)। इसके बजाय कीवर्ड से खोज की जा रही है।';
  }

  @override
  String get ragConnectionsTitle => 'कनेक्शन';

  @override
  String ragConnectionsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count कनेक्शन',
      one: '1 कनेक्शन',
    );
    return '$_temp0';
  }

  @override
  String ragConnectionsFull(int count) {
    return '$count कनेक्शन (सीमा पूरी)';
  }

  @override
  String get ragConnectionsNeedModel => 'इस डिवाइस पर मौजूद चैट मॉडल चाहिए';

  @override
  String get voiceTitle => 'आवाज़';

  @override
  String get voiceReadRepliesAloud => 'जवाब ज़ोर से पढ़ें';

  @override
  String get voicePickerLabel => 'आवाज़';

  @override
  String get voiceAutomatic => 'स्वचालित';

  @override
  String get voiceNeedsInternet => 'इंटरनेट आवश्यक है';

  @override
  String get voiceNeuralGroup => 'न्यूरल आवाज़ें';

  @override
  String get voiceSpeedLabel => 'गति';

  @override
  String get voiceListen => 'सुनें';

  @override
  String get voiceStop => 'रोकें';

  @override
  String get voiceReadAloudTooltip => 'ज़ोर से पढ़ें';

  @override
  String get voiceStopReadingTooltip => 'पढ़ना रोकें';

  @override
  String get voiceSampleSentence =>
      'Blorple जवाबों को इस तरह ज़ोर से पढ़ता है।';

  @override
  String get providerInputPriceLabel =>
      'प्रति 10 लाख इनपुट टोकन कीमत (USD, वैकल्पिक)';

  @override
  String get providerOutputPriceLabel =>
      'प्रति 10 लाख आउटपुट टोकन कीमत (USD, वैकल्पिक)';

  @override
  String get providerPriceInvalidError => 'मान्य गैर-ऋणात्मक कीमत दर्ज करें।';

  @override
  String get usageRemoteProviders => 'रिमोट प्रोवाइडर';

  @override
  String get usageMonthLabel => 'महीना';

  @override
  String usageTokensInOut(String input, String output) {
    return '$input इन · $output आउट';
  }

  @override
  String usageAboutCost(String amount) {
    return 'लगभग $amount';
  }

  @override
  String usageRepliesWithoutCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count जवाब बिना गिनती के',
      one: '1 जवाब बिना गिनती के',
    );
    return '$_temp0';
  }

  @override
  String get usageClearAction => 'साफ़ करें';

  @override
  String get usageClearTitle => 'रिमोट उपयोग साफ़ करें?';

  @override
  String get usageClearBody =>
      'इस फ़ोन से रिमोट प्रोवाइडर की दर्ज टोकन गिनती और लागत हटाता है।';

  @override
  String get audioWorkspace => 'ऑडियो वर्कस्पेस';

  @override
  String get audioSource => 'रिकॉर्डिंग';

  @override
  String get audioRecord => 'रिकॉर्ड करें';

  @override
  String get audioUpload => 'फ़ाइल चुनें';

  @override
  String get audioResume => 'फिर शुरू करें';

  @override
  String get audioPause => 'रोकें';

  @override
  String get audioPlay => 'चलाएँ';

  @override
  String get audioStopSave => 'रोकें और सहेजें';

  @override
  String get audioDiscard => 'रद्द करें और हटाएँ';

  @override
  String get audioRename => 'नाम बदलें';

  @override
  String get audioReplace => 'दूसरा चुनें';

  @override
  String get transcribe => 'लिखित रूप दें';

  @override
  String get transcriptLanguage => 'बोली जाने वाली भाषा';

  @override
  String get transcriptLanguageAuto => 'अपने आप पहचानें';

  @override
  String get transcriptModel => 'वाक् मॉडल';

  @override
  String get transcriptModelSetup => 'वाक् मॉडल डाउनलोड करें';

  @override
  String transcriptModelWhy(String model) {
    return '$model इसी फ़ोन पर आवाज़ को टेक्स्ट में बदलता है। रिकॉर्डिंग कभी अपलोड नहीं होती।';
  }

  @override
  String get transcripts => 'ट्रांसक्रिप्ट';

  @override
  String get transcriptGone => 'यह ट्रांसक्रिप्ट हटा दी गई है।';

  @override
  String get transcriptReading => 'रिकॉर्डिंग पढ़ी जा रही है';

  @override
  String transcriptProgress(String done, String total) {
    return '$total में से $done';
  }

  @override
  String transcriptStoppedAt(String time) {
    return '$time पर रुका';
  }

  @override
  String get transcriptContinue => 'जारी रखें';

  @override
  String get transcriptBusy => 'दूसरी रिकॉर्डिंग का ट्रांसक्रिप्ट बन रहा है।';

  @override
  String get transcriptProblemMissing =>
      'रिकॉर्डिंग अब इस फ़ोन पर नहीं है। टेक्स्ट बना रहेगा।';

  @override
  String get transcriptProblemNoSound => 'इस फ़ाइल में आवाज़ नहीं है।';

  @override
  String get transcriptProblemUnsupported =>
      'यह फ़ोन इस तरह की ऑडियो फ़ाइल नहीं पढ़ सकता।';

  @override
  String get transcriptProblemTooLong =>
      'रिकॉर्डिंग अधिकतम 4 घंटे की हो सकती है।';

  @override
  String get transcriptProblemBroken => 'यह ऑडियो फ़ाइल खराब है।';

  @override
  String get transcriptProblemNoSpeech =>
      'इस रिकॉर्डिंग में कोई बोली नहीं मिली।';

  @override
  String get transcriptProblemNoModel => 'वाक् मॉडल इस फ़ोन पर नहीं है।';

  @override
  String get transcriptProblemReplyRunning =>
      'चैट का जवाब पूरा होने दें, फिर जारी रखें।';

  @override
  String get transcriptProblemLowMemory =>
      'इस वाक् मॉडल के लिए पर्याप्त खाली मेमोरी नहीं है। दूसरे ऐप बंद करें या छोटा मॉडल चुनें।';

  @override
  String get transcriptProblemEngine =>
      'वाक् मॉडल विफल हुआ। अब तक पढ़ा गया हिस्सा सुरक्षित है।';

  @override
  String get transcriptNotUnderstood => 'समझ नहीं आया';

  @override
  String get transcriptSpeakerChange => 'बोलने वाला बदला (अनुमान)';

  @override
  String get transcriptGuessSpeakers => 'बोलने वाले के बदलाव का अनुमान';

  @override
  String get transcriptHideSpeakers => 'बोलने वाले के बदलाव छिपाएँ';

  @override
  String get transcriptSearch => 'टेक्स्ट में खोजें';

  @override
  String get transcriptEdit => 'टेक्स्ट संपादित करें';

  @override
  String get transcriptEditDone => 'संपादन समाप्त करें';

  @override
  String get transcriptMore => 'और';

  @override
  String get transcriptCopy => 'कॉपी करें';

  @override
  String get transcriptCopied => 'कॉपी हो गया';

  @override
  String get transcriptShare => 'साझा करें';

  @override
  String get transcriptSaveFile => 'फ़ाइल के रूप में सहेजें';

  @override
  String get transcriptFormatText => 'टेक्स्ट';

  @override
  String get transcriptFormatSubtitles => 'सबटाइटल (SRT)';

  @override
  String get transcriptAgain => 'फिर से ट्रांसक्राइब करें';

  @override
  String get transcriptAgainMessage =>
      'टेक्स्ट फिर से लिखा जाएगा और आपके बदलाव खो जाएँगे।';

  @override
  String get transcriptDelete => 'हटाएँ';

  @override
  String get transcriptDeleteMessage =>
      'टेक्स्ट और रिकॉर्डिंग इस फ़ोन से हटा दी जाएँगी।';

  @override
  String get transcriptDeleteKnowledge => 'क्या इसे नॉलेज बेस से भी हटाएँ?';

  @override
  String get transcriptKeep => 'रखें';

  @override
  String get transcriptNotes => 'नोट्स';

  @override
  String get transcriptNotesCreate => 'नोट्स बनाएँ';

  @override
  String get transcriptNotesAgain => 'नोट्स फिर से लिखें';

  @override
  String get transcriptNotesActions => 'करने के काम';

  @override
  String transcriptNotesPart(int part, int parts) {
    return 'नोट्स लिखे जा रहे हैं, भाग $part/$parts';
  }

  @override
  String get transcriptNotesFailed => 'नोट्स नहीं लिखे जा सके।';

  @override
  String get transcriptNotesNoModel => 'पहले चैट मॉडल चुनें।';

  @override
  String transcriptNotesRemote(String model) {
    return 'टेक्स्ट $model को भेजें?';
  }

  @override
  String get transcriptNotesRemoteMessage =>
      'यह मॉडल इस फ़ोन पर नहीं चलता। पूरी ट्रांसक्रिप्ट फ़ोन से बाहर जाएगी।';

  @override
  String get transcriptNotesSend => 'भेजें';

  @override
  String get transcriptKnowledgeAdd => 'नॉलेज में जोड़ें';

  @override
  String get transcriptKnowledgeUpdate => 'नॉलेज में अपडेट करें';

  @override
  String get transcriptKnowledgeAdded => 'नॉलेज बेस में जोड़ दिया गया';

  @override
  String get transcriptBack10 => '10 सेकंड पीछे';

  @override
  String get transcriptForward10 => '10 सेकंड आगे';

  @override
  String transcriptOpenAt(String time) {
    return 'रिकॉर्डिंग $time पर खोलें';
  }

  @override
  String get transcriptSave => 'सहेजें';

  @override
  String get computersTitle => 'कंप्यूटर';

  @override
  String get computersEmpty => 'अभी कोई कंप्यूटर नहीं';

  @override
  String get computersEmptyHint =>
      'अपने कंप्यूटर पर “blorple share-models” चलाएँ और उसका कोड स्कैन करें';

  @override
  String get computersScan => 'कोड स्कैन करें';

  @override
  String get computersPaste => 'लिंक पेस्ट करें';

  @override
  String get computersFind => 'इस नेटवर्क पर खोजें';

  @override
  String get computersStop => 'रोकें';

  @override
  String get computersFound => 'इस नेटवर्क पर';

  @override
  String get computersNoneFound => 'कोई मॉडल सर्वर नहीं मिला';

  @override
  String get computersConnected => 'कनेक्टेड';

  @override
  String get computersUnreachable => 'संपर्क नहीं हो पा रहा';

  @override
  String get computersPairAgain => 'फिर से पेयर करें';

  @override
  String get computersPair => 'पेयर करें';

  @override
  String get computersPaired => 'पेयर किया गया';

  @override
  String get computersNoCode => 'इस फ़ोटो में कोई QR कोड नहीं है';

  @override
  String get computersWrongCode => 'यह किसी कंप्यूटर का कोड नहीं है';

  @override
  String get computersOtherCode => 'यह कोड किसी दूसरे कंप्यूटर का है';

  @override
  String get computersLink => 'लिंक';

  @override
  String computersEncrypted(String fingerprint) {
    return 'एन्क्रिप्टेड · $fingerprint';
  }

  @override
  String get computersNotEncrypted =>
      'एन्क्रिप्टेड नहीं: इस नेटवर्क पर दूसरे लोग आपके संदेश पढ़ सकते हैं';

  @override
  String computersModelCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count मॉडल',
      zero: 'कोई मॉडल नहीं',
    );
    return '$_temp0';
  }

  @override
  String get computersName => 'नाम';

  @override
  String get computersFallback => 'अगर वह जवाब न दे';

  @override
  String get computersFallbackNone => 'संदेश दिखाएँ';

  @override
  String get computersVision => 'चित्र समझने का समर्थन';

  @override
  String get computersTools => 'टूल का समर्थन';

  @override
  String get computersRemove => 'हटाएँ';

  @override
  String computersRemoveTitle(String name) {
    return '$name को हटाएँ?';
  }

  @override
  String get computersRemoveBody =>
      'इससे इस फ़ोन से उसकी कुंजी मिट जाएगी। दोबारा इस्तेमाल के लिए फिर से पेयर करें।';

  @override
  String computersAnsweredHere(String computer, String model) {
    return '$computer उपलब्ध नहीं था। इस फ़ोन पर $model ने जवाब दिया।';
  }

  @override
  String get computersConnect => 'कनेक्ट करें';

  @override
  String get computersRefused =>
      'अस्वीकार किया गया। इस कंप्यूटर से नया कोड लें।';

  @override
  String get computersRetry => 'फिर कोशिश करें';

  @override
  String get templateManagementTitle => 'संदेश टेम्पलेट';

  @override
  String get templateManagementCopied => 'क्लिपबोर्ड पर कॉपी किया गया';

  @override
  String get networkAuditTitle => 'नेटवर्क ऑडिट लॉग';

  @override
  String get networkAuditRefresh => 'रीफ़्रेश करें';

  @override
  String get networkAuditEmpty =>
      'इस सत्र में कोई बाहरी कनेक्शन दर्ज नहीं हुआ।';

  @override
  String get networkAuditPurposePairedHost => 'पेयर किया गया कंप्यूटर';

  @override
  String get networkAuditPurposeHostDiscovery => 'कंप्यूटर खोज रहे हैं';

  @override
  String get promptLibraryTitle => 'सिस्टम प्रॉम्प्ट लाइब्रेरी';

  @override
  String get promptLibraryAdd => 'नया प्रॉम्प्ट जोड़ें';

  @override
  String get promptLibraryEmptyTitle => 'अभी तक कोई सहेजा गया प्रॉम्प्ट नहीं';

  @override
  String get promptLibraryEmptyBody =>
      'कस्टम सिस्टम प्रॉम्प्ट बनाएं और\nअपनी चैट में दोबारा उपयोग करें।';

  @override
  String get promptLibraryCreate => 'प्रॉम्प्ट बनाएं';

  @override
  String get promptDetailsCreated => 'प्रॉम्प्ट बनाया गया';

  @override
  String get promptDetailsUpdated => 'प्रॉम्प्ट अपडेट किया गया';

  @override
  String get promptDetailsDeleteTitle => 'प्रॉम्प्ट हटाएं?';

  @override
  String promptDetailsDeleteBody(String title) {
    return 'क्या आप वाकई \"$title\" को हटाना चाहते हैं?';
  }

  @override
  String get promptDetailsNewTitle => 'नया सिस्टम प्रॉम्प्ट';

  @override
  String get promptDetailsEditTitle => 'प्रॉम्प्ट संपादित करें';

  @override
  String get promptDetailsDeleteTooltip => 'प्रॉम्प्ट हटाएं';

  @override
  String get promptDetailsDelete => 'हटाएं';

  @override
  String get promptDetailsSave => 'सहेजें';

  @override
  String get promptDetailsSection => 'प्रॉम्प्ट विवरण';

  @override
  String get promptDetailsTitleLabel => 'शीर्षक';

  @override
  String get promptDetailsTitleHint => 'जैसे: Python विशेषज्ञ, रचनात्मक लेखक';

  @override
  String get promptDetailsTitleRequired => 'कृपया एक शीर्षक दर्ज करें';

  @override
  String get promptDetailsInstructions => 'निर्देश';

  @override
  String get promptDetailsInstructionsHelp =>
      'AI मॉडल के लिए व्यक्तित्व और नियम परिभाषित करें।';

  @override
  String get promptDetailsContentHint => 'आप एक सहायक सहायक हैं जो...';

  @override
  String get promptDetailsContentRequired =>
      'कृपया प्रॉम्प्ट सामग्री दर्ज करें';

  @override
  String get notesDeleteTitle => 'नोट हटाएं?';

  @override
  String notesDeleteBody(String title) {
    return '\"$title\" को इस डिवाइस से हटा दिया जाएगा।';
  }

  @override
  String get notesDelete => 'हटाएं';

  @override
  String get notesTitle => 'नोट्स';

  @override
  String get notesEmpty => 'अभी तक कोई नोट नहीं';

  @override
  String get notesActions => 'नोट क्रियाएं';

  @override
  String get notesCopied => 'नोट कॉपी किया गया।';

  @override
  String get notesCopyText => 'टेक्स्ट कॉपी करें';

  @override
  String get notesEditTitle => 'नोट संपादित करें';

  @override
  String get notesSave => 'सहेजें';

  @override
  String get notesTitleLabel => 'शीर्षक';

  @override
  String get notesContentLabel => 'नोट';

  @override
  String get notesValidationError =>
      'नोट में शीर्षक और कुछ टेक्स्ट दोनों होने चाहिए।';

  @override
  String get docsTitle => 'दस्तावेज़';

  @override
  String get promptLabTitle => 'प्रॉम्प्ट लैब';

  @override
  String get promptLabDefaultSystemPrompt =>
      'आप एक विशेषज्ञ सॉफ़्टवेयर इंजीनियर हैं। अवधारणाएँ स्पष्ट रूप से समझाएँ।';

  @override
  String promptLabDefaultUserPrompt(String placeholder) {
    return '$placeholder को संक्षिप्त उदाहरण के साथ समझाएँ।';
  }

  @override
  String get promptLabDefaultVariable => 'Dart में रिकर्शन';

  @override
  String promptLabOutputTokensMeasured(int count) {
    return '$count मापे गए आउटपुट टोकन';
  }

  @override
  String promptLabOutputTokensEstimated(int count) {
    return '$count अनुमानित आउटपुट टोकन';
  }

  @override
  String get promptLabOutputTokensUnavailable =>
      'आउटपुट टोकन संख्या उपलब्ध नहीं';

  @override
  String promptLabTokenRate(String rate) {
    return '$rate टोकन/सेकंड';
  }

  @override
  String promptLabTokenRateEstimated(String rate) {
    return '$rate टोकन/सेकंड (अनुमानित टोकन संख्या)';
  }

  @override
  String get promptLabTokenRateUnavailable => 'टोकन गति उपलब्ध नहीं';

  @override
  String promptLabResultModel(String model) {
    return 'मॉडल: $model';
  }

  @override
  String promptLabResultLatency(int ms) {
    return 'विलंबता: $ms ms';
  }

  @override
  String promptLabResultMetrics(String tokens, String rate) {
    return 'मीट्रिक्स: $tokens · $rate';
  }

  @override
  String promptLabResultParameters(
    String temperature,
    String topP,
    String topK,
    String maxTokens,
  ) {
    return 'लागू पैरामीटर: temperature $temperature, top_p $topP, top_k $topK, max_tokens $maxTokens';
  }

  @override
  String promptLabExperimentFailed(String error) {
    return 'प्रयोग विफल: $error';
  }

  @override
  String promptLabModelsLoadError(String error) {
    return 'मॉडल लोड नहीं हो सके: $error';
  }

  @override
  String get promptLabNoModel => 'कोई चलाने योग्य मॉडल नहीं';

  @override
  String get promptLabModelSection => 'मॉडल';

  @override
  String get promptLabSelectModel => 'मॉडल चुनें';

  @override
  String get promptLabSystemPrompt => 'सिस्टम प्रॉम्प्ट';

  @override
  String get promptLabUserPromptTemplate => 'उपयोगकर्ता प्रॉम्प्ट टेम्पलेट';

  @override
  String promptLabUserPromptHelper(String placeholder) {
    return 'नीचे दिया गया वेरिएबल डालने के लिए $placeholder का उपयोग करें।';
  }

  @override
  String get promptLabVariableValue => 'वेरिएबल मान';

  @override
  String get promptLabTemperatureHint =>
      'अधिक मान रचनात्मकता और विविधता बढ़ाते हैं।';

  @override
  String get promptLabTopPHint =>
      'न्यूक्लियस सैंपलिंग द्वारा विविधता नियंत्रित करता है।';

  @override
  String get promptLabTopK => 'Top K';

  @override
  String get promptLabTopKHint =>
      'टोकन चयन को शीर्ष K उम्मीदवारों तक सीमित करता है।';

  @override
  String get promptLabMaxTokens => 'अधिकतम टोकन';

  @override
  String get promptLabReset => 'रीसेट';

  @override
  String get promptLabRunning => 'चल रहा है…';

  @override
  String get promptLabRun => 'प्रयोग चलाएँ';

  @override
  String get promptLabOutput => 'प्रयोग आउटपुट';

  @override
  String get diagnosticsTitle => 'डायग्नोस्टिक्स';

  @override
  String get diagnosticsCopyTooltip => 'कॉपी करें';

  @override
  String get diagnosticsShareTooltip => 'साझा करें';

  @override
  String get diagnosticsClearTooltip => 'साफ़ करें';

  @override
  String get diagnosticsCopied => 'डायग्नोस्टिक्स कॉपी किए गए';

  @override
  String get diagnosticsShareSubject => 'Blorple डायग्नोस्टिक्स';

  @override
  String get diagnosticsClearTitle => 'डायग्नोस्टिक्स साफ़ करें?';

  @override
  String get diagnosticsClearBody =>
      'इस डिवाइस से सहेजे गए सभी टर्न डायग्नोस्टिक्स हटाएं।';

  @override
  String get diagnosticsClearAction => 'साफ़ करें';

  @override
  String get diagnosticsCleared => 'डायग्नोस्टिक्स साफ़ किए गए';

  @override
  String get diagnosticsEmpty => 'अभी तक कोई डायग्नोस्टिक्स नहीं';

  @override
  String get diagnosticsOutcomeCompleted => 'पूर्ण';

  @override
  String get diagnosticsOutcomeCancelled => 'रद्द';

  @override
  String get diagnosticsOutcomeThermalStop => 'थर्मल स्टॉप';

  @override
  String get diagnosticsOutcomeBudgetStop => 'उत्तर सीमा';

  @override
  String get diagnosticsOutcomeError => 'त्रुटि';

  @override
  String diagnosticsContextWindow(int tokens) {
    return '$tokens संदर्भ';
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
    return '$seconds सेकंड';
  }

  @override
  String diagnosticsTokensInOut(String prompt, String completion) {
    return '$prompt इनपुट / $completion आउटपुट';
  }

  @override
  String diagnosticsMessages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count संदेश',
      one: '1 संदेश',
    );
    return '$_temp0';
  }

  @override
  String diagnosticsTools(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count टूल',
      one: '1 टूल',
    );
    return '$_temp0';
  }

  @override
  String diagnosticsTemplate(String name) {
    return 'टेम्पलेट $name';
  }

  @override
  String diagnosticsThermal(String state) {
    return 'थर्मल $state';
  }

  @override
  String get diagnosticsCompacted => 'संपीड़ित';

  @override
  String get diagnosticsDropped => 'हटाया गया';

  @override
  String diagnosticsCompactedCount(int count) {
    return '$count संपीड़ित';
  }

  @override
  String diagnosticsDroppedCount(int count) {
    return '$count हटाए गए';
  }

  @override
  String diagnosticsCompactionDuration(String label, int ms) {
    return '$label · $ms ms';
  }

  @override
  String get privacyNetworkTitle => 'प्राइवेसी और नेटवर्क केंद्र';

  @override
  String get privacyNetworkStrictActive => 'सख्त ऑफ़लाइन मोड सक्रिय';

  @override
  String get privacyNetworkLocalFirst => 'लोकल-फ़र्स्ट इन्फ़रेंस सक्रिय';

  @override
  String get privacyNetworkStrictMode => 'सख्त ऑफ़लाइन मोड';

  @override
  String get privacyNetworkExternalSection => 'बाहरी कनेक्शन और सेवाएं';

  @override
  String get privacyNetworkAutoUpdate => 'GitHub स्वचालित अपडेट जाँच';

  @override
  String get privacyNetworkAutoUpdateOffTitle => 'स्वचालित अपडेट बंद करें?';

  @override
  String get privacyNetworkAutoUpdateOffBody =>
      'Blorple नए GitHub रिलीज़ का स्वचालित पता लगाना बंद कर देगा। आपको अपडेट मैन्युअल रूप से जाँचने होंगे।';

  @override
  String get privacyNetworkTurnOff => 'बंद करें';

  @override
  String get privacyNetworkKeepOn => 'चालू रखें';

  @override
  String get privacyNetworkHuggingFace => 'Hugging Face मॉडल खोज';

  @override
  String get privacyNetworkWebSearch => 'वेब खोज';

  @override
  String get privacyNetworkGitHubSkills => 'GitHub स्किल इंस्टॉलेशन';

  @override
  String get privacyNetworkMlKit => 'Google ML Kit';

  @override
  String get privacyNetworkBundledFonts => 'बंडल किए गए लोकल फ़ॉन्ट';

  @override
  String get privacyNetworkOfflineOnly => 'केवल ऑफ़लाइन';

  @override
  String get activityLogTitle => 'गतिविधि ऑडिट ट्रेल';

  @override
  String get activityLogExportTooltip => 'लॉग निर्यात करें';

  @override
  String get activityLogClearTooltip => 'लॉग साफ़ करें';

  @override
  String get activityLogExportTitle => 'गतिविधि लॉग निर्यात करें';

  @override
  String get activityLogExportCsv => 'CSV (Excel/Sheets)';

  @override
  String get activityLogExportJson => 'JSON (कच्चा डेटा)';

  @override
  String get activityLogExportCsvSubject => 'गतिविधि लॉग (CSV)';

  @override
  String get activityLogExportJsonSubject => 'गतिविधि लॉग (JSON)';

  @override
  String get activityLogExportText => 'Blorple गतिविधि लॉग';

  @override
  String activityLogExportFailed(String error) {
    return 'निर्यात विफल: $error';
  }

  @override
  String get activityLogSearchHint => 'लॉग खोजें...';

  @override
  String get activityLogFilterAll => 'सभी';

  @override
  String get activityLogFilterChats => 'चैट';

  @override
  String get activityLogFilterPrompts => 'प्रॉम्प्ट';

  @override
  String get activityLogFilterSystem => 'सिस्टम';

  @override
  String get activityLogEmpty => 'अभी तक कोई गतिविधि लॉग नहीं';

  @override
  String get activityLogNoMatches => 'कोई मिलता-जुलता लॉग नहीं मिला';

  @override
  String get activityLogUnknownAction => 'अज्ञात';

  @override
  String get activityLogCopied => 'लॉग विवरण क्लिपबोर्ड पर कॉपी किया गया';

  @override
  String get activityLogToday => 'आज';

  @override
  String get activityLogYesterday => 'कल';

  @override
  String get activityLogClearTitle => 'ऑडिट ट्रेल साफ़ करें?';

  @override
  String get activityLogClearBody =>
      'यह आपकी पूरी गतिविधि इतिहास को स्थायी रूप से हटा देगा। इसे पूर्ववत नहीं किया जा सकता।';

  @override
  String get activityLogClear => 'साफ़ करें';

  @override
  String get toolPermissionsTitle => 'कनेक्टर';

  @override
  String get toolPermissionsToolsTab => 'टूल';

  @override
  String get toolPermissionsAppPermissionsTab => 'ऐप अनुमतियाँ';

  @override
  String get toolPermissionsContextSection => 'संदर्भ और डिवाइस';

  @override
  String get toolPermissionsProductivitySection => 'उत्पादकता और ज्ञान';

  @override
  String get toolPermissionsAgentsSection => 'एजेंट और ऑटोमेशन';

  @override
  String get toolPermissionsLinksSection => 'लिंक और लोकल नेटवर्क';

  @override
  String get toolPermissionsLocalFolder => 'लोकल फ़ोल्डर / नॉलेज वॉल्ट';

  @override
  String get toolPermissionsLocalApi => 'लोकल API / LAN एंडपॉइंट';

  @override
  String get toolPermissionsLoopbackOnly =>
      'केवल लूपबैक · सख्त ऑफ़लाइन द्वारा अवरुद्ध';

  @override
  String get toolPermissionsLanBadge => 'LAN';

  @override
  String get toolPermissionsRuntimeTitle =>
      'हमेशा चालू दिनांक, समय और टेलीमेट्री';

  @override
  String toolPermissionsRuntimePreview(
    String date,
    String time,
    String battery,
    String thermal,
  ) {
    return '$date · $time · $battery% बैटरी · $thermal';
  }

  @override
  String get toolPermissionsBadgeBlocked => 'अवरुद्ध';

  @override
  String get toolPermissionsBadgeOffline => 'ऑफ़लाइन';

  @override
  String get toolPermissionsBadgeLan => 'LAN';

  @override
  String get toolPermissionsBadgeApp => 'ऐप';

  @override
  String get toolPermissionsBadgeInternet => 'इंटरनेट';

  @override
  String toolPermissionsPersonasCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count पर्सोना',
      one: '1 पर्सोना',
    );
    return '$_temp0';
  }

  @override
  String get toolPermissionsAppBanner =>
      'Blorple आपके फ़ोन के असली डिफ़ॉल्ट ऐप का पता लगाता है। पढ़ने/लिखने की क्षमताएँ कॉन्फ़िगर करने, OS अनुमतियाँ देने या Android की प्रतिबंधित सेटिंग्स अनलॉक करने के लिए किसी भी ऐप पर टैप करें।';

  @override
  String get toolPermissionsDefaultApp => 'डिफ़ॉल्ट ऐप';

  @override
  String toolPermissionsNoAppFound(String app) {
    return '$app के लिए कोई ऐप नहीं मिला';
  }

  @override
  String get appearanceThemesTitle => 'दिखावट और थीम';

  @override
  String get appearancePreviewUser => 'नमस्ते! नया डिज़ाइन कैसा लग रहा है?';

  @override
  String get appearancePreviewAssistant =>
      'तुरंत लाइव प्रीव्यू के साथ साफ़ लिक्विड ग्लास।';

  @override
  String get appearanceThemeSection => 'थीम';

  @override
  String get appearanceUserBubbleColor => 'उपयोगकर्ता बबल रंग';

  @override
  String get appearanceReset => 'रीसेट';

  @override
  String get appearanceTypographyLayout => 'टाइपोग्राफ़ी और लेआउट';

  @override
  String get appearanceBehavior => 'व्यवहार';

  @override
  String get appearanceFontSize => 'फ़ॉन्ट आकार';

  @override
  String get appearanceBubbleRadius => 'बबल रेडियस';

  @override
  String get appearancePadding => 'पैडिंग';

  @override
  String get appearanceHapticFeedback => 'हैप्टिक फ़ीडबैक';

  @override
  String get appearanceShowAvatars => 'अवतार दिखाएं';

  @override
  String get appearanceAnimatedIcons => 'एनिमेटेड आइकन';

  @override
  String get appearanceAsciiAnimations => 'ASCII एनिमेशन';

  @override
  String get appearanceThemeLight => 'हल्का';

  @override
  String get appearanceThemeDark => 'गहरा';

  @override
  String get appearanceThemeSystem => 'सिस्टम';

  @override
  String appearanceThemeSemantics(String theme) {
    return '$theme थीम';
  }

  @override
  String appearancePresetSemantics(String name) {
    return '$name प्रीसेट';
  }

  @override
  String get benchmarkTitle => 'प्रदर्शन बेंचमार्क';

  @override
  String get benchmarkShareTooltip => 'बेंचमार्क परिणाम साझा करें';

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
    return 'Blorple ऑन-डिवाइस बेंचमार्क\nमॉडल: $model\nबैकएंड: $backend\nडिकोड गति: $tps tok/s\nपहले टोकन तक समय: $ttft ms\nटोकन: $tokens, $seconds सेकंड में\nआर्किटेक्चर: $arch$thermal';
  }

  @override
  String benchmarkShareThermalSuffix(String state) {
    return ' · थर्मल: $state';
  }

  @override
  String benchmarkShareSubject(String model) {
    return 'Blorple बेंचमार्क · $model';
  }

  @override
  String get benchmarkClearHistoryTooltip => 'इतिहास साफ़ करें';

  @override
  String get benchmarkClearHistoryTitle => 'बेंचमार्क इतिहास साफ़ करें?';

  @override
  String get benchmarkClearHistoryBody =>
      'यह पिछले सभी लोकल प्रदर्शन लॉग हटा देगा।';

  @override
  String get benchmarkClearAction => 'साफ़ करें';

  @override
  String get benchmarkTargetModel => 'बेंचमार्क लक्ष्य मॉडल';

  @override
  String get benchmarkNoModels =>
      'कोई मॉडल डाउनलोड या कनेक्ट नहीं है। बेंचमार्क करने के लिए कैटलॉग से मॉडल डाउनलोड करें या Ollama शुरू करें।';

  @override
  String benchmarkRuntimeNote(String backend) {
    return 'रनटाइम: $backend. नेटवर्क व्यवहार कॉन्फ़िगर किए गए एंडपॉइंट और सख्त ऑफ़लाइन नीति का पालन करता है।';
  }

  @override
  String benchmarkModelsLoadError(String error) {
    return 'मॉडल लोड करने में त्रुटि: $error';
  }

  @override
  String get benchmarkScenario => 'बेंचमार्क परिदृश्य';

  @override
  String get benchmarkQuickTest => 'त्वरित परीक्षण';

  @override
  String get benchmarkComplexReasoning => 'जटिल तर्क';

  @override
  String get benchmarkCustomPrompt => 'कस्टम प्रॉम्प्ट';

  @override
  String get benchmarkCustomPromptHint =>
      'कस्टम परीक्षण प्रॉम्प्ट दर्ज करें...';

  @override
  String get benchmarkDefaultCustomPrompt =>
      'किसी AI प्रोग्राम के लिए तीन शब्दों का आदर्श वाक्य संक्षेप में लिखें।';

  @override
  String get benchmarkStart => 'प्रदर्शन परीक्षण शुरू करें';

  @override
  String get benchmarkSelectModelFirst =>
      'कृपया पहले एक मॉडल चुनें या डाउनलोड करें।';

  @override
  String get benchmarkStatusConnecting => 'मॉडल से कनेक्ट हो रहा है...';

  @override
  String get benchmarkStatusRunningPrompt =>
      'परीक्षण प्रॉम्प्ट चल रहा है (TTFT मापा जा रहा है)...';

  @override
  String get benchmarkStatusGenerating => 'टोकन बनाए जा रहे हैं...';

  @override
  String get benchmarkStatusCompleted => 'पूर्ण!';

  @override
  String benchmarkStatusError(String error) {
    return 'त्रुटि: $error';
  }

  @override
  String get benchmarkLiveSpeed => 'लाइव गति';

  @override
  String get benchmarkApproxLiveTokens => 'अनुमानित लाइव टोकन';

  @override
  String get benchmarkElapsedTime => 'बीता समय';

  @override
  String benchmarkTpsValue(String rate) {
    return '$rate t/s';
  }

  @override
  String benchmarkApproxTokens(int count) {
    return '~$count टोकन';
  }

  @override
  String benchmarkElapsedSeconds(String seconds) {
    return '$seconds सेकंड';
  }

  @override
  String get benchmarkLatestResults => 'नवीनतम परिणाम';

  @override
  String get benchmarkGenerationSpeed => 'जनरेशन गति';

  @override
  String get benchmarkTimeToFirstToken => 'पहले टोकन तक समय';

  @override
  String get benchmarkEstimatedOutput => 'अनुमानित आउटपुट आकार';

  @override
  String get benchmarkMeasuredOutput => 'मापा गया आउटपुट आकार';

  @override
  String get benchmarkTotalDuration => 'कुल अवधि';

  @override
  String benchmarkTokenCount(int count) {
    return '$count टोकन';
  }

  @override
  String get benchmarkCopyReport => 'संगतता रिपोर्ट कॉपी करें';

  @override
  String get benchmarkCopyReportNote =>
      'हार्डवेयर तथ्य और ये गति आंकड़े क्लिपबोर्ड पर कॉपी करता है। कोई प्रॉम्प्ट या आउटपुट शामिल नहीं हैं और कुछ भी अपलोड नहीं होता; चाहें तो इसे GitHub रिपोर्ट में पेस्ट करें।';

  @override
  String get benchmarkReportCopied =>
      'रिपोर्ट कॉपी हो गई। कुछ भी अपलोड नहीं हुआ; साझा करना चाहें तो इसे GitHub संगतता रिपोर्ट में पेस्ट करें।';

  @override
  String benchmarkReportFailed(String error) {
    return 'रिपोर्ट नहीं बन सकी: $error';
  }

  @override
  String get benchmarkHistoryTitle => 'बेंचमार्क इतिहास';

  @override
  String get benchmarkNoPastRuns => 'कोई पिछला रन नहीं';

  @override
  String benchmarkHistorySummary(String tps, int ttft) {
    return '$tps t/s • ${ttft}ms TTFT';
  }

  @override
  String benchmarkHistoryModel(String model, String promptType) {
    return 'मॉडल: $model ($promptType)';
  }

  @override
  String benchmarkHistoryDate(String date) {
    return 'दिनांक: $date';
  }

  @override
  String benchmarkHistoryBackendDevice(
    String backend,
    String device,
    String thermal,
  ) {
    return 'बैकएंड: $backend · डिवाइस: $device$thermal';
  }

  @override
  String benchmarkHistoryThermalSuffix(String state) {
    return ' · थर्मल: $state';
  }

  @override
  String get benchmarkTokenCountEstimated => 'टोकन संख्या अनुमानित है।';
}
