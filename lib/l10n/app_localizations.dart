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
    Locale('zh'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Blorple'**
  String get appTitle;

  /// No description provided for @chatSettings.
  ///
  /// In en, this message translates to:
  /// **'Chat Settings'**
  String get chatSettings;

  /// No description provided for @enableTools.
  ///
  /// In en, this message translates to:
  /// **'Native Agentic Tools'**
  String get enableTools;

  /// No description provided for @enableRag.
  ///
  /// In en, this message translates to:
  /// **'Knowledge Base (RAG)'**
  String get enableRag;

  /// No description provided for @temperature.
  ///
  /// In en, this message translates to:
  /// **'Temperature'**
  String get temperature;

  /// No description provided for @topP.
  ///
  /// In en, this message translates to:
  /// **'Top P'**
  String get topP;

  /// No description provided for @systemPrompt.
  ///
  /// In en, this message translates to:
  /// **'System Prompt'**
  String get systemPrompt;

  /// No description provided for @applyChanges.
  ///
  /// In en, this message translates to:
  /// **'Apply Changes'**
  String get applyChanges;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @deleteMessage.
  ///
  /// In en, this message translates to:
  /// **'Delete Message'**
  String get deleteMessage;

  /// No description provided for @clearChat.
  ///
  /// In en, this message translates to:
  /// **'Clear Conversation'**
  String get clearChat;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @benchmarks.
  ///
  /// In en, this message translates to:
  /// **'Benchmarks'**
  String get benchmarks;

  /// No description provided for @history.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get history;

  /// No description provided for @chat.
  ///
  /// In en, this message translates to:
  /// **'Chat'**
  String get chat;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @languageSystemDefault.
  ///
  /// In en, this message translates to:
  /// **'Device language'**
  String get languageSystemDefault;

  /// No description provided for @languageUnreviewed.
  ///
  /// In en, this message translates to:
  /// **'Translation not yet reviewed'**
  String get languageUnreviewed;

  /// No description provided for @languageCoverageNote.
  ///
  /// In en, this message translates to:
  /// **'Only part of the app is translated so far. Anything without a translation is shown in English.'**
  String get languageCoverageNote;

  /// No description provided for @modelSetupTitle.
  ///
  /// In en, this message translates to:
  /// **'Get your first model'**
  String get modelSetupTitle;

  /// No description provided for @chatInputAttachImageTitle.
  ///
  /// In en, this message translates to:
  /// **'Attach Image'**
  String get chatInputAttachImageTitle;

  /// No description provided for @chatInputCamera.
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get chatInputCamera;

  /// No description provided for @chatInputGallery.
  ///
  /// In en, this message translates to:
  /// **'Gallery'**
  String get chatInputGallery;

  /// No description provided for @chatInputFileTooLarge.
  ///
  /// In en, this message translates to:
  /// **'File too large. Limit to 200KB.'**
  String get chatInputFileTooLarge;

  /// No description provided for @chatInputMessageTooLong.
  ///
  /// In en, this message translates to:
  /// **'Message too long. Please limit to {maxLength} characters.'**
  String chatInputMessageTooLong(int maxLength);

  /// No description provided for @chatInputNoImageCapability.
  ///
  /// In en, this message translates to:
  /// **'The selected model has no verified image-input capability.'**
  String get chatInputNoImageCapability;

  /// No description provided for @chatInputOllamaNotConnectedTitle.
  ///
  /// In en, this message translates to:
  /// **'Ollama Not Connected'**
  String get chatInputOllamaNotConnectedTitle;

  /// No description provided for @chatInputOllamaNotConnectedBody.
  ///
  /// In en, this message translates to:
  /// **'Please ensure Ollama is running and connected. Check your setup and try again.'**
  String get chatInputOllamaNotConnectedBody;

  /// No description provided for @chatInputSetupGuide.
  ///
  /// In en, this message translates to:
  /// **'Setup Guide'**
  String get chatInputSetupGuide;

  /// No description provided for @chatInputCannotEnhance.
  ///
  /// In en, this message translates to:
  /// **'Cannot enhance prompt: Ollama not connected'**
  String get chatInputCannotEnhance;

  /// No description provided for @chatInputSelectEnhancer.
  ///
  /// In en, this message translates to:
  /// **'Select a Prompt Enhancer model in Settings first.'**
  String get chatInputSelectEnhancer;

  /// No description provided for @chatInputPromptEnhanced.
  ///
  /// In en, this message translates to:
  /// **'Prompt enhanced!'**
  String get chatInputPromptEnhanced;

  /// No description provided for @chatInputEnhancementFailed.
  ///
  /// In en, this message translates to:
  /// **'Enhancement failed—check the selected model and runtime.'**
  String get chatInputEnhancementFailed;

  /// No description provided for @chatInputTavilyKeyTitle.
  ///
  /// In en, this message translates to:
  /// **'Tavily API Key Required'**
  String get chatInputTavilyKeyTitle;

  /// No description provided for @chatInputTavilyKeyBody.
  ///
  /// In en, this message translates to:
  /// **'Web Search requires a Tavily API Key. Please go to Settings to configure it.'**
  String get chatInputTavilyKeyBody;

  /// No description provided for @chatInputWebSearchUnavailableTitle.
  ///
  /// In en, this message translates to:
  /// **'No web search available'**
  String get chatInputWebSearchUnavailableTitle;

  /// No description provided for @chatInputWebSearchUnavailableBody.
  ///
  /// In en, this message translates to:
  /// **'Every web search provider is switched off. Open Settings › Connectors to turn on a free provider or add a key.'**
  String get chatInputWebSearchUnavailableBody;

  /// No description provided for @chatInputAddImage.
  ///
  /// In en, this message translates to:
  /// **'Add image'**
  String get chatInputAddImage;

  /// No description provided for @chatInputChooseImageSource.
  ///
  /// In en, this message translates to:
  /// **'Choose a camera or gallery image'**
  String get chatInputChooseImageSource;

  /// No description provided for @chatInputNoVisionSupport.
  ///
  /// In en, this message translates to:
  /// **'Unavailable: selected model has no verified vision support'**
  String get chatInputNoVisionSupport;

  /// No description provided for @chatInputAttachTextFile.
  ///
  /// In en, this message translates to:
  /// **'Attach text file'**
  String get chatInputAttachTextFile;

  /// No description provided for @chatInputUsePromptTemplate.
  ///
  /// In en, this message translates to:
  /// **'Use prompt template'**
  String get chatInputUsePromptTemplate;

  /// No description provided for @chatInputEnhancePrompt.
  ///
  /// In en, this message translates to:
  /// **'Enhance prompt'**
  String get chatInputEnhancePrompt;

  /// No description provided for @chatInputSelectEnhancerHint.
  ///
  /// In en, this message translates to:
  /// **'Select an enhancer model in Settings first'**
  String get chatInputSelectEnhancerHint;

  /// No description provided for @chatInputEditingMessage.
  ///
  /// In en, this message translates to:
  /// **'Editing message'**
  String get chatInputEditingMessage;

  /// No description provided for @chatInputAttachedFile.
  ///
  /// In en, this message translates to:
  /// **'Attached file {name}'**
  String chatInputAttachedFile(String name);

  /// No description provided for @chatInputHintEnhancing.
  ///
  /// In en, this message translates to:
  /// **'Enhancing your prompt...'**
  String get chatInputHintEnhancing;

  /// No description provided for @chatInputHintMessage.
  ///
  /// In en, this message translates to:
  /// **'Message Blorple...'**
  String get chatInputHintMessage;

  /// No description provided for @chatInputSelectPersona.
  ///
  /// In en, this message translates to:
  /// **'Select Persona'**
  String get chatInputSelectPersona;

  /// No description provided for @chatInputActivePersona.
  ///
  /// In en, this message translates to:
  /// **'Active Persona: {name}'**
  String chatInputActivePersona(String name);

  /// No description provided for @chatInputMoreActions.
  ///
  /// In en, this message translates to:
  /// **'More message actions'**
  String get chatInputMoreActions;

  /// No description provided for @chatInputAddImageTitle.
  ///
  /// In en, this message translates to:
  /// **'Add Image'**
  String get chatInputAddImageTitle;

  /// No description provided for @chatInputImageNotVerified.
  ///
  /// In en, this message translates to:
  /// **'Image input is not verified for this model'**
  String get chatInputImageNotVerified;

  /// No description provided for @chatInputAttachFile.
  ///
  /// In en, this message translates to:
  /// **'Attach File'**
  String get chatInputAttachFile;

  /// No description provided for @chatInputTemplates.
  ///
  /// In en, this message translates to:
  /// **'Templates'**
  String get chatInputTemplates;

  /// No description provided for @chatInputListening.
  ///
  /// In en, this message translates to:
  /// **'Listening...'**
  String get chatInputListening;

  /// No description provided for @chatInputVoiceInput.
  ///
  /// In en, this message translates to:
  /// **'Voice Input'**
  String get chatInputVoiceInput;

  /// No description provided for @chatInputWebSearchEnabled.
  ///
  /// In en, this message translates to:
  /// **'Web Search Enabled'**
  String get chatInputWebSearchEnabled;

  /// No description provided for @chatInputWebSearchDisabled.
  ///
  /// In en, this message translates to:
  /// **'Web Search Disabled'**
  String get chatInputWebSearchDisabled;

  /// No description provided for @chatInputStopGenerating.
  ///
  /// In en, this message translates to:
  /// **'Stop generating'**
  String get chatInputStopGenerating;

  /// No description provided for @chatInputSendShortcut.
  ///
  /// In en, this message translates to:
  /// **'Send (Ctrl/⌘ + Enter)'**
  String get chatInputSendShortcut;

  /// No description provided for @chatInputAiLimitationsLabel.
  ///
  /// In en, this message translates to:
  /// **'About AI limitations'**
  String get chatInputAiLimitationsLabel;

  /// No description provided for @chatInputAiLimitationsTitle.
  ///
  /// In en, this message translates to:
  /// **'AI limitations'**
  String get chatInputAiLimitationsTitle;

  /// No description provided for @chatInputAiLimitationsBody.
  ///
  /// In en, this message translates to:
  /// **'Blorple can run compatible models on your device or use endpoints you configure. Models can make mistakes or invent facts. Check anything important.'**
  String get chatInputAiLimitationsBody;

  /// No description provided for @chatInputGotIt.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get chatInputGotIt;

  /// No description provided for @chatInputAiDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'AI can make mistakes. Check important info.'**
  String get chatInputAiDisclaimer;

  /// No description provided for @chatInputSelectAiPersona.
  ///
  /// In en, this message translates to:
  /// **'Select AI Persona'**
  String get chatInputSelectAiPersona;

  /// No description provided for @chatInputManage.
  ///
  /// In en, this message translates to:
  /// **'Manage'**
  String get chatInputManage;

  /// No description provided for @chatMenuMoreOptions.
  ///
  /// In en, this message translates to:
  /// **'More options'**
  String get chatMenuMoreOptions;

  /// No description provided for @chatMenuVoice.
  ///
  /// In en, this message translates to:
  /// **'Voice conversation'**
  String get chatMenuVoice;

  /// No description provided for @chatMenuChatSettings.
  ///
  /// In en, this message translates to:
  /// **'Chat settings'**
  String get chatMenuChatSettings;

  /// No description provided for @chatMenuMedia.
  ///
  /// In en, this message translates to:
  /// **'Media in this chat'**
  String get chatMenuMedia;

  /// No description provided for @chatMenuAppSettings.
  ///
  /// In en, this message translates to:
  /// **'App settings'**
  String get chatMenuAppSettings;

  /// No description provided for @chatMenuUnload.
  ///
  /// In en, this message translates to:
  /// **'Unload model from memory'**
  String get chatMenuUnload;

  /// No description provided for @chatBodyScrollToBottom.
  ///
  /// In en, this message translates to:
  /// **'Scroll to bottom'**
  String get chatBodyScrollToBottom;

  /// No description provided for @chatBodyNoModelReady.
  ///
  /// In en, this message translates to:
  /// **'No model ready'**
  String get chatBodyNoModelReady;

  /// No description provided for @chatBodyDisconnectedBody.
  ///
  /// In en, this message translates to:
  /// **'Download an on-device model, or connect an Ollama or OpenAI-compatible server.'**
  String get chatBodyDisconnectedBody;

  /// No description provided for @chatBodyGetModel.
  ///
  /// In en, this message translates to:
  /// **'Get a model'**
  String get chatBodyGetModel;

  /// No description provided for @chatBodyConnectServer.
  ///
  /// In en, this message translates to:
  /// **'Connect a server'**
  String get chatBodyConnectServer;

  /// No description provided for @chatBodySetupGuide.
  ///
  /// In en, this message translates to:
  /// **'Setup guide'**
  String get chatBodySetupGuide;

  /// No description provided for @chatBodyRemoteModel.
  ///
  /// In en, this message translates to:
  /// **'Remote model'**
  String get chatBodyRemoteModel;

  /// No description provided for @chatBodyGreetingNamed.
  ///
  /// In en, this message translates to:
  /// **'Hi {name}, what\'s on your mind?'**
  String chatBodyGreetingNamed(String name);

  /// No description provided for @chatBodyGreeting.
  ///
  /// In en, this message translates to:
  /// **'Hi, what\'s on your mind?'**
  String get chatBodyGreeting;

  /// No description provided for @chatBodyOnThisPhone.
  ///
  /// In en, this message translates to:
  /// **'On this phone'**
  String get chatBodyOnThisPhone;

  /// No description provided for @chatBodyYourServer.
  ///
  /// In en, this message translates to:
  /// **'Your server'**
  String get chatBodyYourServer;

  /// No description provided for @chatBodyLoadingModel.
  ///
  /// In en, this message translates to:
  /// **'*Loading model, please wait...*'**
  String get chatBodyLoadingModel;

  /// No description provided for @historySearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search chats...'**
  String get historySearchHint;

  /// No description provided for @historySelectedCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} Selected} other{{count} Selected}}'**
  String historySelectedCount(int count);

  /// No description provided for @historyTitle.
  ///
  /// In en, this message translates to:
  /// **'Chat History'**
  String get historyTitle;

  /// No description provided for @historyCancelSelection.
  ///
  /// In en, this message translates to:
  /// **'Cancel selection'**
  String get historyCancelSelection;

  /// No description provided for @historyTagSelected.
  ///
  /// In en, this message translates to:
  /// **'Tag selected chats'**
  String get historyTagSelected;

  /// No description provided for @historyArchiveSelected.
  ///
  /// In en, this message translates to:
  /// **'Archive selected chats'**
  String get historyArchiveSelected;

  /// No description provided for @historyExportSelected.
  ///
  /// In en, this message translates to:
  /// **'Export selected chats'**
  String get historyExportSelected;

  /// No description provided for @historyDeleteSelected.
  ///
  /// In en, this message translates to:
  /// **'Delete selected chats'**
  String get historyDeleteSelected;

  /// No description provided for @historySearchChats.
  ///
  /// In en, this message translates to:
  /// **'Search chats'**
  String get historySearchChats;

  /// No description provided for @historyFilterChats.
  ///
  /// In en, this message translates to:
  /// **'Filter chats'**
  String get historyFilterChats;

  /// No description provided for @historyArchivedChats.
  ///
  /// In en, this message translates to:
  /// **'Archived Chats'**
  String get historyArchivedChats;

  /// No description provided for @historyManageChats.
  ///
  /// In en, this message translates to:
  /// **'Manage Chats'**
  String get historyManageChats;

  /// No description provided for @historyDeselectAll.
  ///
  /// In en, this message translates to:
  /// **'Deselect All'**
  String get historyDeselectAll;

  /// No description provided for @historySelectAll.
  ///
  /// In en, this message translates to:
  /// **'Select All'**
  String get historySelectAll;

  /// No description provided for @historyModelFilter.
  ///
  /// In en, this message translates to:
  /// **'Model: {model}'**
  String historyModelFilter(String model);

  /// No description provided for @historyTagFilter.
  ///
  /// In en, this message translates to:
  /// **'Tag: {tag}'**
  String historyTagFilter(String tag);

  /// No description provided for @historyAfterFilter.
  ///
  /// In en, this message translates to:
  /// **'After: {date}'**
  String historyAfterFilter(String date);

  /// No description provided for @historyNoResultsTitle.
  ///
  /// In en, this message translates to:
  /// **'No results found'**
  String get historyNoResultsTitle;

  /// No description provided for @historyNoResultsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Try adjusting your search or filters'**
  String get historyNoResultsSubtitle;

  /// No description provided for @historyNoChatTitle.
  ///
  /// In en, this message translates to:
  /// **'No chat history'**
  String get historyNoChatTitle;

  /// No description provided for @historyNoChatSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Start a new conversation to begin'**
  String get historyNoChatSubtitle;

  /// No description provided for @historyStartNewChat.
  ///
  /// In en, this message translates to:
  /// **'Start New Chat'**
  String get historyStartNewChat;

  /// No description provided for @historyNoActiveTitle.
  ///
  /// In en, this message translates to:
  /// **'No active chats'**
  String get historyNoActiveTitle;

  /// No description provided for @historyNoActiveSubtitle.
  ///
  /// In en, this message translates to:
  /// **'All your chats are archived'**
  String get historyNoActiveSubtitle;

  /// No description provided for @historyViewArchived.
  ///
  /// In en, this message translates to:
  /// **'View Archived'**
  String get historyViewArchived;

  /// No description provided for @historyPinned.
  ///
  /// In en, this message translates to:
  /// **'Pinned'**
  String get historyPinned;

  /// No description provided for @historyRecent.
  ///
  /// In en, this message translates to:
  /// **'Recent'**
  String get historyRecent;

  /// No description provided for @historyNewChat.
  ///
  /// In en, this message translates to:
  /// **'New Chat'**
  String get historyNewChat;

  /// No description provided for @historyFilterTitle.
  ///
  /// In en, this message translates to:
  /// **'Filter Chats'**
  String get historyFilterTitle;

  /// No description provided for @historyDateRange.
  ///
  /// In en, this message translates to:
  /// **'Date Range'**
  String get historyDateRange;

  /// No description provided for @historyAnytime.
  ///
  /// In en, this message translates to:
  /// **'Anytime'**
  String get historyAnytime;

  /// No description provided for @historyLast7Days.
  ///
  /// In en, this message translates to:
  /// **'Last 7 Days'**
  String get historyLast7Days;

  /// No description provided for @historyLast30Days.
  ///
  /// In en, this message translates to:
  /// **'Last 30 Days'**
  String get historyLast30Days;

  /// No description provided for @historyModelLabel.
  ///
  /// In en, this message translates to:
  /// **'Model'**
  String get historyModelLabel;

  /// No description provided for @historyAllModels.
  ///
  /// In en, this message translates to:
  /// **'All Models'**
  String get historyAllModels;

  /// No description provided for @historyTagLabel.
  ///
  /// In en, this message translates to:
  /// **'Tag'**
  String get historyTagLabel;

  /// No description provided for @historyAllTags.
  ///
  /// In en, this message translates to:
  /// **'All Tags'**
  String get historyAllTags;

  /// No description provided for @historyApply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get historyApply;

  /// No description provided for @historyChatOptions.
  ///
  /// In en, this message translates to:
  /// **'Chat Options'**
  String get historyChatOptions;

  /// No description provided for @historyUnpinChat.
  ///
  /// In en, this message translates to:
  /// **'Unpin Chat'**
  String get historyUnpinChat;

  /// No description provided for @historyPinChat.
  ///
  /// In en, this message translates to:
  /// **'Pin Chat'**
  String get historyPinChat;

  /// No description provided for @historyChatUnpinned.
  ///
  /// In en, this message translates to:
  /// **'Chat unpinned'**
  String get historyChatUnpinned;

  /// No description provided for @historyChatPinned.
  ///
  /// In en, this message translates to:
  /// **'Chat pinned'**
  String get historyChatPinned;

  /// No description provided for @historyArchiveChat.
  ///
  /// In en, this message translates to:
  /// **'Archive Chat'**
  String get historyArchiveChat;

  /// No description provided for @historyChatArchived.
  ///
  /// In en, this message translates to:
  /// **'Chat archived'**
  String get historyChatArchived;

  /// No description provided for @historyManageTags.
  ///
  /// In en, this message translates to:
  /// **'Manage Tags'**
  String get historyManageTags;

  /// No description provided for @historyRenameChat.
  ///
  /// In en, this message translates to:
  /// **'Rename Chat'**
  String get historyRenameChat;

  /// No description provided for @historyDeleteChat.
  ///
  /// In en, this message translates to:
  /// **'Delete Chat'**
  String get historyDeleteChat;

  /// No description provided for @historyChatTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Chat Title'**
  String get historyChatTitleLabel;

  /// No description provided for @historySave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get historySave;

  /// No description provided for @historyDeleteChatTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete Chat?'**
  String get historyDeleteChatTitle;

  /// No description provided for @historyDeleteChatBody.
  ///
  /// In en, this message translates to:
  /// **'This chat will be permanently deleted.'**
  String get historyDeleteChatBody;

  /// No description provided for @historyDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get historyDelete;

  /// No description provided for @historyChatDeleted.
  ///
  /// In en, this message translates to:
  /// **'Chat deleted!'**
  String get historyChatDeleted;

  /// No description provided for @historyDeleteSelectedTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete Selected?'**
  String get historyDeleteSelectedTitle;

  /// No description provided for @historyDeleteSelectedBody.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Delete {count} chat? This cannot be undone.} other{Delete {count} chats? This cannot be undone.}}'**
  String historyDeleteSelectedBody(int count);

  /// No description provided for @historyDeleteAll.
  ///
  /// In en, this message translates to:
  /// **'Delete All'**
  String get historyDeleteAll;

  /// No description provided for @historyChatsDeleted.
  ///
  /// In en, this message translates to:
  /// **'Chats deleted successfully!'**
  String get historyChatsDeleted;

  /// No description provided for @historySelectedChatsArchived.
  ///
  /// In en, this message translates to:
  /// **'Selected chats archived'**
  String get historySelectedChatsArchived;

  /// No description provided for @historyTagSelectedTitle.
  ///
  /// In en, this message translates to:
  /// **'Tag Selected Chats'**
  String get historyTagSelectedTitle;

  /// No description provided for @historyTagNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Tag name'**
  String get historyTagNameLabel;

  /// No description provided for @historySuggestions.
  ///
  /// In en, this message translates to:
  /// **'Suggestions'**
  String get historySuggestions;

  /// No description provided for @historyRemoveTag.
  ///
  /// In en, this message translates to:
  /// **'Remove Tag'**
  String get historyRemoveTag;

  /// No description provided for @historyAddTag.
  ///
  /// In en, this message translates to:
  /// **'Add Tag'**
  String get historyAddTag;

  /// No description provided for @historyTagAdded.
  ///
  /// In en, this message translates to:
  /// **'Tag \"{tag}\" added to chats'**
  String historyTagAdded(String tag);

  /// No description provided for @historyTagRemoved.
  ///
  /// In en, this message translates to:
  /// **'Tag \"{tag}\" removed from chats'**
  String historyTagRemoved(String tag);

  /// No description provided for @historyOpenChat.
  ///
  /// In en, this message translates to:
  /// **'Open chat'**
  String get historyOpenChat;

  /// No description provided for @onboardingWelcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome to Blorple'**
  String get onboardingWelcomeTitle;

  /// No description provided for @onboardingWelcomeBody.
  ///
  /// In en, this message translates to:
  /// **'A local-first assistant with clear network controls.\n\nRun models on this phone, or connect an Ollama or OpenAI-compatible server you choose. Optional online features stay under your control.'**
  String get onboardingWelcomeBody;

  /// No description provided for @onboardingSetupTitle.
  ///
  /// In en, this message translates to:
  /// **'Setup & Chat'**
  String get onboardingSetupTitle;

  /// No description provided for @onboardingSetupBody.
  ///
  /// In en, this message translates to:
  /// **'Choose a verified on-device model, or connect to an Ollama server on a trusted computer. Android/Termux builds are experimental and not officially supported by Ollama.\n\nCustomize your experience with different models, system prompts, and themes.'**
  String get onboardingSetupBody;

  /// No description provided for @onboardingPrivacyTitle.
  ///
  /// In en, this message translates to:
  /// **'Privacy & Connection Controls'**
  String get onboardingPrivacyTitle;

  /// No description provided for @onboardingPrivacyBody.
  ///
  /// In en, this message translates to:
  /// **'Configure network permissions according to your privacy standards. All settings can be adjusted later.'**
  String get onboardingPrivacyBody;

  /// No description provided for @onboardingAutoUpdateTitle.
  ///
  /// In en, this message translates to:
  /// **'Check GitHub for updates automatically?'**
  String get onboardingAutoUpdateTitle;

  /// No description provided for @onboardingAutoUpdateBody.
  ///
  /// In en, this message translates to:
  /// **'Connects to api.github.com for new releases. (Default: Off)'**
  String get onboardingAutoUpdateBody;

  /// No description provided for @onboardingOnlineModelsTitle.
  ///
  /// In en, this message translates to:
  /// **'Allow optional online model browsing?'**
  String get onboardingOnlineModelsTitle;

  /// No description provided for @onboardingOnlineModelsBody.
  ///
  /// In en, this message translates to:
  /// **'Enables searching Hugging Face for downloadable GGUF models.'**
  String get onboardingOnlineModelsBody;

  /// No description provided for @onboardingStrictOfflineTitle.
  ///
  /// In en, this message translates to:
  /// **'Enable Strict Offline Mode'**
  String get onboardingStrictOfflineTitle;

  /// No description provided for @onboardingStrictOfflineBody.
  ///
  /// In en, this message translates to:
  /// **'Blocks all non-loopback network calls at application level.'**
  String get onboardingStrictOfflineBody;

  /// No description provided for @onboardingGetStarted.
  ///
  /// In en, this message translates to:
  /// **'Get Started'**
  String get onboardingGetStarted;

  /// No description provided for @onboardingNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get onboardingNext;

  /// No description provided for @setupTitle.
  ///
  /// In en, this message translates to:
  /// **'Get your first model'**
  String get setupTitle;

  /// No description provided for @setupIntro.
  ///
  /// In en, this message translates to:
  /// **'A model is the AI itself. Run one on this phone, or connect a server you control. You can change this any time.'**
  String get setupIntro;

  /// No description provided for @setupNoFitMessage.
  ///
  /// In en, this message translates to:
  /// **'No catalog model fits the memory and storage measured on this device. You can still use your own server or import a GGUF file.'**
  String get setupNoFitMessage;

  /// No description provided for @setupCatalogError.
  ///
  /// In en, this message translates to:
  /// **'The model catalog could not be loaded: {error}'**
  String setupCatalogError(String error);

  /// No description provided for @setupDownloadTitle.
  ///
  /// In en, this message translates to:
  /// **'Download {name}?'**
  String setupDownloadTitle(String name);

  /// No description provided for @setupDownloadBody.
  ///
  /// In en, this message translates to:
  /// **'{sizeMb} MB from Hugging Face, checked against its published size and SHA-256, then stored privately on this phone. Use Wi-Fi if you are on a metered connection.\n\nLicense: {license}.'**
  String setupDownloadBody(int sizeMb, String license);

  /// No description provided for @setupLicenseNotSupplied.
  ///
  /// In en, this message translates to:
  /// **'not supplied by catalog metadata'**
  String get setupLicenseNotSupplied;

  /// No description provided for @setupDiscoveryOffTitle.
  ///
  /// In en, this message translates to:
  /// **'Model discovery is off'**
  String get setupDiscoveryOffTitle;

  /// No description provided for @setupDiscoveryOffBody.
  ///
  /// In en, this message translates to:
  /// **'Strict Offline Mode or the online model browsing switch is on, so the catalog will not be contacted. Go back one step to change that, or import a GGUF file or use your own server below.'**
  String get setupDiscoveryOffBody;

  /// No description provided for @setupFindTitle.
  ///
  /// In en, this message translates to:
  /// **'Find a model for this phone'**
  String get setupFindTitle;

  /// No description provided for @setupFindBody.
  ///
  /// In en, this message translates to:
  /// **'Blorple checks your free memory and storage, then lists models that should fit. Choosing one downloads it from Hugging Face; no personal data is sent.'**
  String get setupFindBody;

  /// No description provided for @setupFindModels.
  ///
  /// In en, this message translates to:
  /// **'Find models'**
  String get setupFindModels;

  /// No description provided for @setupCheckingDevice.
  ///
  /// In en, this message translates to:
  /// **'Checking your device and catalog…'**
  String get setupCheckingDevice;

  /// No description provided for @setupCouldNotLoad.
  ///
  /// In en, this message translates to:
  /// **'Could not load models'**
  String get setupCouldNotLoad;

  /// No description provided for @setupUnknownError.
  ///
  /// In en, this message translates to:
  /// **'Unknown error.'**
  String get setupUnknownError;

  /// No description provided for @setupTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get setupTryAgain;

  /// No description provided for @setupHeadsUp.
  ///
  /// In en, this message translates to:
  /// **'Heads up'**
  String get setupHeadsUp;

  /// No description provided for @setupDownloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading {name}'**
  String setupDownloading(String name);

  /// No description provided for @setupModelGeneric.
  ///
  /// In en, this message translates to:
  /// **'model'**
  String get setupModelGeneric;

  /// No description provided for @setupProgressStarting.
  ///
  /// In en, this message translates to:
  /// **'Starting…'**
  String get setupProgressStarting;

  /// No description provided for @setupProgress.
  ///
  /// In en, this message translates to:
  /// **'{phase} · {percent}% · {downloaded} of {total} MB'**
  String setupProgress(
    String phase,
    String percent,
    String downloaded,
    String total,
  );

  /// No description provided for @setupCancelDownload.
  ///
  /// In en, this message translates to:
  /// **'Cancel download'**
  String get setupCancelDownload;

  /// No description provided for @setupInstalled.
  ///
  /// In en, this message translates to:
  /// **'{name} is ready'**
  String setupInstalled(String name);

  /// No description provided for @setupModelFallbackTitle.
  ///
  /// In en, this message translates to:
  /// **'Model'**
  String get setupModelFallbackTitle;

  /// No description provided for @setupInstalledBody.
  ///
  /// In en, this message translates to:
  /// **'It is installed and set as your default. Tap Get Started to open chat. The first reply loads the model and can take a moment.'**
  String get setupInstalledBody;

  /// No description provided for @setupUnknown.
  ///
  /// In en, this message translates to:
  /// **'unknown'**
  String get setupUnknown;

  /// No description provided for @setupSizeMb.
  ///
  /// In en, this message translates to:
  /// **'{sizeMb} MB'**
  String setupSizeMb(String sizeMb);

  /// No description provided for @setupSizeGb.
  ///
  /// In en, this message translates to:
  /// **'{sizeGb} GB'**
  String setupSizeGb(String sizeGb);

  /// No description provided for @setupModelSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{size} · {license} · {badge}, not yet load-tested on this device'**
  String setupModelSubtitle(String size, String license, String badge);

  /// No description provided for @setupDownloadModelTooltip.
  ///
  /// In en, this message translates to:
  /// **'Download {name}'**
  String setupDownloadModelTooltip(String name);

  /// No description provided for @setupOtherWays.
  ///
  /// In en, this message translates to:
  /// **'Other ways to start'**
  String get setupOtherWays;

  /// No description provided for @setupOwnServerTitle.
  ///
  /// In en, this message translates to:
  /// **'Use my own Ollama or compatible server'**
  String get setupOwnServerTitle;

  /// No description provided for @setupOwnServerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Set the address in Privacy and network'**
  String get setupOwnServerSubtitle;

  /// No description provided for @setupImportGguf.
  ///
  /// In en, this message translates to:
  /// **'Import a GGUF file I already have'**
  String get setupImportGguf;

  /// No description provided for @setupDecideLater.
  ///
  /// In en, this message translates to:
  /// **'Decide later'**
  String get setupDecideLater;

  /// No description provided for @setupDecideLaterSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Chat will guide you when you need a model'**
  String get setupDecideLaterSubtitle;

  /// No description provided for @setupDownloadFailed.
  ///
  /// In en, this message translates to:
  /// **'The download did not finish: {error}. Nothing was installed; you can retry or pick another model.'**
  String setupDownloadFailed(String error);

  /// No description provided for @setupDownload.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get setupDownload;

  /// No description provided for @setupDeviceSummary.
  ///
  /// In en, this message translates to:
  /// **'This device: {totalRam} RAM ({freeRam} free), {freeStorage} storage free.'**
  String setupDeviceSummary(
    String totalRam,
    String freeRam,
    String freeStorage,
  );

  /// No description provided for @setupPhaseDownloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading'**
  String get setupPhaseDownloading;

  /// No description provided for @skillDetailsTitle.
  ///
  /// In en, this message translates to:
  /// **'Skill Details'**
  String get skillDetailsTitle;

  /// No description provided for @skillNotFound.
  ///
  /// In en, this message translates to:
  /// **'Skill not found'**
  String get skillNotFound;

  /// No description provided for @skillDescription.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get skillDescription;

  /// No description provided for @skillSource.
  ///
  /// In en, this message translates to:
  /// **'Source'**
  String get skillSource;

  /// No description provided for @skillActive.
  ///
  /// In en, this message translates to:
  /// **'Active & Running'**
  String get skillActive;

  /// No description provided for @skillDisabled.
  ///
  /// In en, this message translates to:
  /// **'Disabled / Paused'**
  String get skillDisabled;

  /// No description provided for @skillInstructions.
  ///
  /// In en, this message translates to:
  /// **'Skill Instructions'**
  String get skillInstructions;

  /// No description provided for @cloudAgentEngineTitle.
  ///
  /// In en, this message translates to:
  /// **'Coding engine'**
  String get cloudAgentEngineTitle;

  /// No description provided for @cloudAgentLeavesPhone.
  ///
  /// In en, this message translates to:
  /// **'Leaves this phone'**
  String get cloudAgentLeavesPhone;

  /// No description provided for @cloudAgentLocalTitle.
  ///
  /// In en, this message translates to:
  /// **'Local (On-device)'**
  String get cloudAgentLocalTitle;

  /// No description provided for @cloudAgentBridgeUpdateTitle.
  ///
  /// In en, this message translates to:
  /// **'Update the bridge to v1.1.0+'**
  String get cloudAgentBridgeUpdateTitle;

  /// No description provided for @cloudAgentEgressFilterTitle.
  ///
  /// In en, this message translates to:
  /// **'Best-effort egress filter'**
  String get cloudAgentEgressFilterTitle;

  /// No description provided for @cloudAgentConsentConfirm.
  ///
  /// In en, this message translates to:
  /// **'I understand'**
  String get cloudAgentConsentConfirm;

  /// No description provided for @cloudAgentKeepLocal.
  ///
  /// In en, this message translates to:
  /// **'Keep local only'**
  String get cloudAgentKeepLocal;

  /// No description provided for @chatGptContinueButton.
  ///
  /// In en, this message translates to:
  /// **'Continue with ChatGPT'**
  String get chatGptContinueButton;

  /// No description provided for @chatGptUsingPlanBadge.
  ///
  /// In en, this message translates to:
  /// **'Using ChatGPT plan'**
  String get chatGptUsingPlanBadge;

  /// No description provided for @chatGptManageUsage.
  ///
  /// In en, this message translates to:
  /// **'Manage usage'**
  String get chatGptManageUsage;

  /// No description provided for @chatGptSignOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get chatGptSignOut;

  /// No description provided for @backgroundTasksAgentCommands.
  ///
  /// In en, this message translates to:
  /// **'Agent commands'**
  String get backgroundTasksAgentCommands;

  /// No description provided for @backgroundTasksStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get backgroundTasksStop;

  /// No description provided for @backgroundTasksStopTurn.
  ///
  /// In en, this message translates to:
  /// **'Stop turn'**
  String get backgroundTasksStopTurn;

  /// No description provided for @backgroundTasksStopTurnTitle.
  ///
  /// In en, this message translates to:
  /// **'Stop agent turn?'**
  String get backgroundTasksStopTurnTitle;

  /// No description provided for @backgroundTasksStopTurnBody.
  ///
  /// In en, this message translates to:
  /// **'This stops the current turn for {agent}, not only this command.'**
  String backgroundTasksStopTurnBody(String agent);

  /// No description provided for @backgroundTasksManagedByClaude.
  ///
  /// In en, this message translates to:
  /// **'Background (managed by Claude)'**
  String get backgroundTasksManagedByClaude;

  /// No description provided for @backgroundTasksInterrupted.
  ///
  /// In en, this message translates to:
  /// **'Interrupted'**
  String get backgroundTasksInterrupted;

  /// No description provided for @backgroundTasksUnknown.
  ///
  /// In en, this message translates to:
  /// **'Status unknown'**
  String get backgroundTasksUnknown;

  /// No description provided for @backgroundTasksOpenInChat.
  ///
  /// In en, this message translates to:
  /// **'Open in chat'**
  String get backgroundTasksOpenInChat;

  /// No description provided for @backgroundTasksOutputTruncated.
  ///
  /// In en, this message translates to:
  /// **'Showing the last 512 KiB of output.'**
  String get backgroundTasksOutputTruncated;

  /// No description provided for @bridgeStartButton.
  ///
  /// In en, this message translates to:
  /// **'Start bridge'**
  String get bridgeStartButton;

  /// No description provided for @bridgeStartCopied.
  ///
  /// In en, this message translates to:
  /// **'Copied `blorple start`'**
  String get bridgeStartCopied;

  /// No description provided for @bridgeUpdateRunCommand.
  ///
  /// In en, this message translates to:
  /// **'Update bridge: run `blorple update`'**
  String get bridgeUpdateRunCommand;

  /// No description provided for @bridgeUpdateUseSetup.
  ///
  /// In en, this message translates to:
  /// **'Update bridge: run the setup command (bridges before 1.3.0 do not have `blorple update`)'**
  String get bridgeUpdateUseSetup;

  /// No description provided for @bridgeUpdateCopyButton.
  ///
  /// In en, this message translates to:
  /// **'Copy update'**
  String get bridgeUpdateCopyButton;

  /// No description provided for @bridgeUpdateCopied.
  ///
  /// In en, this message translates to:
  /// **'Update command copied'**
  String get bridgeUpdateCopied;

  /// No description provided for @bridgeCommandsDocTitle.
  ///
  /// In en, this message translates to:
  /// **'Bridge commands (blorple)'**
  String get bridgeCommandsDocTitle;

  /// No description provided for @liteModeTitle.
  ///
  /// In en, this message translates to:
  /// **'Lite mode'**
  String get liteModeTitle;

  /// No description provided for @liteSuggestionTitle.
  ///
  /// In en, this message translates to:
  /// **'Try Lite mode'**
  String get liteSuggestionTitle;

  /// No description provided for @liteSuggestionTurnOn.
  ///
  /// In en, this message translates to:
  /// **'Turn on'**
  String get liteSuggestionTurnOn;

  /// No description provided for @liteSuggestionDismiss.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get liteSuggestionDismiss;

  /// No description provided for @liteOfferSmallestModel.
  ///
  /// In en, this message translates to:
  /// **'No local model installed. Get {model}?'**
  String liteOfferSmallestModel(String model);

  /// No description provided for @liteOfferDownloadAction.
  ///
  /// In en, this message translates to:
  /// **'Get'**
  String get liteOfferDownloadAction;

  /// No description provided for @handoffSnapshotTitle.
  ///
  /// In en, this message translates to:
  /// **'Snapshot'**
  String get handoffSnapshotTitle;

  /// No description provided for @handoffGoal.
  ///
  /// In en, this message translates to:
  /// **'Goal'**
  String get handoffGoal;

  /// No description provided for @handoffConstraints.
  ///
  /// In en, this message translates to:
  /// **'Constraints'**
  String get handoffConstraints;

  /// No description provided for @handoffDecisions.
  ///
  /// In en, this message translates to:
  /// **'Decisions'**
  String get handoffDecisions;

  /// No description provided for @handoffProgress.
  ///
  /// In en, this message translates to:
  /// **'Progress'**
  String get handoffProgress;

  /// No description provided for @handoffOpenQuestions.
  ///
  /// In en, this message translates to:
  /// **'Open questions'**
  String get handoffOpenQuestions;

  /// No description provided for @handoffSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get handoffSave;

  /// No description provided for @loadToolsWhenNeededTitle.
  ///
  /// In en, this message translates to:
  /// **'Load tools when needed'**
  String get loadToolsWhenNeededTitle;

  /// No description provided for @mcpToolPinnedBadge.
  ///
  /// In en, this message translates to:
  /// **'Pinned'**
  String get mcpToolPinnedBadge;

  /// No description provided for @contextToolTokensSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved {tokens} tool tokens'**
  String contextToolTokensSaved(String tokens);

  /// No description provided for @projectsTitle.
  ///
  /// In en, this message translates to:
  /// **'Projects'**
  String get projectsTitle;

  /// No description provided for @projectNew.
  ///
  /// In en, this message translates to:
  /// **'New project'**
  String get projectNew;

  /// No description provided for @projectEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit project'**
  String get projectEdit;

  /// No description provided for @projectDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete project'**
  String get projectDelete;

  /// No description provided for @projectDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete project?'**
  String get projectDeleteTitle;

  /// No description provided for @projectDeleteChats.
  ///
  /// In en, this message translates to:
  /// **'Delete chats'**
  String get projectDeleteChats;

  /// No description provided for @projectDeleteFiles.
  ///
  /// In en, this message translates to:
  /// **'Delete files'**
  String get projectDeleteFiles;

  /// No description provided for @projectTabChats.
  ///
  /// In en, this message translates to:
  /// **'Chats'**
  String get projectTabChats;

  /// No description provided for @projectTabFiles.
  ///
  /// In en, this message translates to:
  /// **'Files'**
  String get projectTabFiles;

  /// No description provided for @projectTabMemory.
  ///
  /// In en, this message translates to:
  /// **'Memory'**
  String get projectTabMemory;

  /// No description provided for @projectNewChat.
  ///
  /// In en, this message translates to:
  /// **'New chat in project'**
  String get projectNewChat;

  /// No description provided for @projectMoveChat.
  ///
  /// In en, this message translates to:
  /// **'Move to project'**
  String get projectMoveChat;

  /// No description provided for @projectNoneOption.
  ///
  /// In en, this message translates to:
  /// **'No project'**
  String get projectNoneOption;

  /// No description provided for @projectNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Project name'**
  String get projectNameLabel;

  /// No description provided for @projectPersonaLabel.
  ///
  /// In en, this message translates to:
  /// **'Persona'**
  String get projectPersonaLabel;

  /// No description provided for @projectModelLabel.
  ///
  /// In en, this message translates to:
  /// **'Default model'**
  String get projectModelLabel;

  /// No description provided for @projectNoDefault.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get projectNoDefault;

  /// No description provided for @projectRerollAvatar.
  ///
  /// In en, this message translates to:
  /// **'Reroll avatar'**
  String get projectRerollAvatar;

  /// No description provided for @projectAddFile.
  ///
  /// In en, this message translates to:
  /// **'Add file'**
  String get projectAddFile;

  /// No description provided for @projectAssignExistingFile.
  ///
  /// In en, this message translates to:
  /// **'Link file'**
  String get projectAssignExistingFile;

  /// No description provided for @projectRemoveFromProject.
  ///
  /// In en, this message translates to:
  /// **'Remove from project'**
  String get projectRemoveFromProject;

  /// No description provided for @projectNoChats.
  ///
  /// In en, this message translates to:
  /// **'No chats yet'**
  String get projectNoChats;

  /// No description provided for @projectNoFiles.
  ///
  /// In en, this message translates to:
  /// **'No files yet'**
  String get projectNoFiles;

  /// No description provided for @projectMemoryHint.
  ///
  /// In en, this message translates to:
  /// **'Project memory…'**
  String get projectMemoryHint;

  /// No description provided for @projectSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get projectSave;

  /// No description provided for @projectCreate.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get projectCreate;

  /// No description provided for @automationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Automations'**
  String get automationsTitle;

  /// No description provided for @automationNew.
  ///
  /// In en, this message translates to:
  /// **'New automation'**
  String get automationNew;

  /// No description provided for @automationEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit automation'**
  String get automationEdit;

  /// No description provided for @automationDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete automation'**
  String get automationDelete;

  /// No description provided for @automationDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete automation?'**
  String get automationDeleteTitle;

  /// No description provided for @automationEmpty.
  ///
  /// In en, this message translates to:
  /// **'No automations yet'**
  String get automationEmpty;

  /// No description provided for @automationNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get automationNameLabel;

  /// No description provided for @automationSourceLabel.
  ///
  /// In en, this message translates to:
  /// **'Source'**
  String get automationSourceLabel;

  /// No description provided for @automationSourceUrl.
  ///
  /// In en, this message translates to:
  /// **'URL'**
  String get automationSourceUrl;

  /// No description provided for @automationSourceRss.
  ///
  /// In en, this message translates to:
  /// **'Feed'**
  String get automationSourceRss;

  /// No description provided for @automationSourceProjectFiles.
  ///
  /// In en, this message translates to:
  /// **'Project files'**
  String get automationSourceProjectFiles;

  /// No description provided for @automationSourceNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get automationSourceNotes;

  /// No description provided for @automationUrlLabel.
  ///
  /// In en, this message translates to:
  /// **'URL'**
  String get automationUrlLabel;

  /// No description provided for @automationAllNotes.
  ///
  /// In en, this message translates to:
  /// **'All notes'**
  String get automationAllNotes;

  /// No description provided for @automationNoteLabel.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get automationNoteLabel;

  /// No description provided for @automationPromptLabel.
  ///
  /// In en, this message translates to:
  /// **'Instruction'**
  String get automationPromptLabel;

  /// No description provided for @automationScheduleLabel.
  ///
  /// In en, this message translates to:
  /// **'Schedule'**
  String get automationScheduleLabel;

  /// No description provided for @automationScheduleHourly.
  ///
  /// In en, this message translates to:
  /// **'1h'**
  String get automationScheduleHourly;

  /// No description provided for @automationScheduleSixHours.
  ///
  /// In en, this message translates to:
  /// **'6h'**
  String get automationScheduleSixHours;

  /// No description provided for @automationScheduleDaily.
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get automationScheduleDaily;

  /// No description provided for @automationWifiOnly.
  ///
  /// In en, this message translates to:
  /// **'Only on Wi-Fi'**
  String get automationWifiOnly;

  /// No description provided for @automationAutoRun.
  ///
  /// In en, this message translates to:
  /// **'Run when open'**
  String get automationAutoRun;

  /// No description provided for @automationCheckNow.
  ///
  /// In en, this message translates to:
  /// **'Check now'**
  String get automationCheckNow;

  /// No description provided for @automationRunNow.
  ///
  /// In en, this message translates to:
  /// **'Run now'**
  String get automationRunNow;

  /// No description provided for @automationOpenChat.
  ///
  /// In en, this message translates to:
  /// **'Open chat'**
  String get automationOpenChat;

  /// No description provided for @automationHistory.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get automationHistory;

  /// No description provided for @automationNoHistory.
  ///
  /// In en, this message translates to:
  /// **'No checks yet'**
  String get automationNoHistory;

  /// No description provided for @automationStatusQueued.
  ///
  /// In en, this message translates to:
  /// **'{count} queued'**
  String automationStatusQueued(int count);

  /// No description provided for @automationStatusUnchanged.
  ///
  /// In en, this message translates to:
  /// **'Unchanged'**
  String get automationStatusUnchanged;

  /// No description provided for @automationStatusBlocked.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get automationStatusBlocked;

  /// No description provided for @automationStatusError.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get automationStatusError;

  /// No description provided for @automationStatusDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get automationStatusDone;

  /// No description provided for @errorLogTitle.
  ///
  /// In en, this message translates to:
  /// **'Error Log'**
  String get errorLogTitle;

  /// No description provided for @errorLogExport.
  ///
  /// In en, this message translates to:
  /// **'Export log'**
  String get errorLogExport;

  /// No description provided for @errorLogClearTooltip.
  ///
  /// In en, this message translates to:
  /// **'Clear log'**
  String get errorLogClearTooltip;

  /// No description provided for @errorLogClearTitle.
  ///
  /// In en, this message translates to:
  /// **'Clear Error Log?'**
  String get errorLogClearTitle;

  /// No description provided for @errorLogClearDescription.
  ///
  /// In en, this message translates to:
  /// **'This removes all saved diagnostic entries.'**
  String get errorLogClearDescription;

  /// No description provided for @errorLogClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get errorLogClear;

  /// No description provided for @errorLogCleared.
  ///
  /// In en, this message translates to:
  /// **'Error log cleared'**
  String get errorLogCleared;

  /// No description provided for @errorLogSeverity.
  ///
  /// In en, this message translates to:
  /// **'Severity'**
  String get errorLogSeverity;

  /// No description provided for @errorLogCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get errorLogCategory;

  /// No description provided for @errorLogAllSeverities.
  ///
  /// In en, this message translates to:
  /// **'All Severities'**
  String get errorLogAllSeverities;

  /// No description provided for @errorLogAllCategories.
  ///
  /// In en, this message translates to:
  /// **'All Categories'**
  String get errorLogAllCategories;

  /// No description provided for @errorLogEmpty.
  ///
  /// In en, this message translates to:
  /// **'No errors logged'**
  String get errorLogEmpty;

  /// No description provided for @errorLogEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Diagnostics will appear here if something needs attention.'**
  String get errorLogEmptyHint;

  /// No description provided for @errorLogAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get errorLogAll;

  /// No description provided for @errorLogTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get errorLogTime;

  /// No description provided for @errorLogDetails.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get errorLogDetails;

  /// No description provided for @errorLogSuggestedFix.
  ///
  /// In en, this message translates to:
  /// **'Suggested Fix'**
  String get errorLogSuggestedFix;

  /// No description provided for @errorLogStackTrace.
  ///
  /// In en, this message translates to:
  /// **'Stack Trace'**
  String get errorLogStackTrace;

  /// No description provided for @errorLogClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get errorLogClose;

  /// No description provided for @errorLogInfo.
  ///
  /// In en, this message translates to:
  /// **'Info'**
  String get errorLogInfo;

  /// No description provided for @errorLogWarning.
  ///
  /// In en, this message translates to:
  /// **'Warning'**
  String get errorLogWarning;

  /// No description provided for @errorLogError.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get errorLogError;

  /// No description provided for @errorLogCritical.
  ///
  /// In en, this message translates to:
  /// **'Critical'**
  String get errorLogCritical;

  /// No description provided for @errorLogConnection.
  ///
  /// In en, this message translates to:
  /// **'Connection'**
  String get errorLogConnection;

  /// No description provided for @errorLogModelLoading.
  ///
  /// In en, this message translates to:
  /// **'Model loading'**
  String get errorLogModelLoading;

  /// No description provided for @errorLogInference.
  ///
  /// In en, this message translates to:
  /// **'Inference'**
  String get errorLogInference;

  /// No description provided for @errorLogStorage.
  ///
  /// In en, this message translates to:
  /// **'Storage'**
  String get errorLogStorage;

  /// No description provided for @errorLogNetwork.
  ///
  /// In en, this message translates to:
  /// **'Network'**
  String get errorLogNetwork;

  /// No description provided for @errorLogPermission.
  ///
  /// In en, this message translates to:
  /// **'Permission'**
  String get errorLogPermission;

  /// No description provided for @reportBugTitle.
  ///
  /// In en, this message translates to:
  /// **'Report a bug'**
  String get reportBugTitle;

  /// No description provided for @reportBugPrompt.
  ///
  /// In en, this message translates to:
  /// **'What happened?'**
  String get reportBugPrompt;

  /// No description provided for @reportBugOpenGithub.
  ///
  /// In en, this message translates to:
  /// **'Open GitHub issue'**
  String get reportBugOpenGithub;

  /// No description provided for @reportBugShareLog.
  ///
  /// In en, this message translates to:
  /// **'Share with error log'**
  String get reportBugShareLog;

  /// No description provided for @cloudTitle.
  ///
  /// In en, this message translates to:
  /// **'Supabase backup'**
  String get cloudTitle;

  /// No description provided for @cloudQuestion.
  ///
  /// In en, this message translates to:
  /// **'Do you have a Supabase project?'**
  String get cloudQuestion;

  /// No description provided for @cloudYesConnect.
  ///
  /// In en, this message translates to:
  /// **'Yes, connect it'**
  String get cloudYesConnect;

  /// No description provided for @cloudCreateProject.
  ///
  /// In en, this message translates to:
  /// **'Create a free project'**
  String get cloudCreateProject;

  /// No description provided for @cloudAutomatic.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get cloudAutomatic;

  /// No description provided for @cloudByHand.
  ///
  /// In en, this message translates to:
  /// **'By hand'**
  String get cloudByHand;

  /// No description provided for @cloudProjectUrl.
  ///
  /// In en, this message translates to:
  /// **'Project URL'**
  String get cloudProjectUrl;

  /// No description provided for @cloudPublishableKey.
  ///
  /// In en, this message translates to:
  /// **'Publishable key'**
  String get cloudPublishableKey;

  /// No description provided for @cloudCopySql.
  ///
  /// In en, this message translates to:
  /// **'Copy the SQL'**
  String get cloudCopySql;

  /// No description provided for @cloudSqlCopied.
  ///
  /// In en, this message translates to:
  /// **'SQL copied'**
  String get cloudSqlCopied;

  /// No description provided for @cloudOpenSqlEditor.
  ///
  /// In en, this message translates to:
  /// **'Open the SQL editor'**
  String get cloudOpenSqlEditor;

  /// No description provided for @cloudAccessToken.
  ///
  /// In en, this message translates to:
  /// **'Access token'**
  String get cloudAccessToken;

  /// No description provided for @cloudTokenNote.
  ///
  /// In en, this message translates to:
  /// **'Used once for setup. Never saved.'**
  String get cloudTokenNote;

  /// No description provided for @cloudCreateToken.
  ///
  /// In en, this message translates to:
  /// **'Create a token'**
  String get cloudCreateToken;

  /// No description provided for @cloudSkipConfirmation.
  ///
  /// In en, this message translates to:
  /// **'Skip email confirmation'**
  String get cloudSkipConfirmation;

  /// No description provided for @cloudConnect.
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get cloudConnect;

  /// No description provided for @cloudLogIn.
  ///
  /// In en, this message translates to:
  /// **'Log in'**
  String get cloudLogIn;

  /// No description provided for @cloudSignUp.
  ///
  /// In en, this message translates to:
  /// **'Sign up'**
  String get cloudSignUp;

  /// No description provided for @cloudEmail.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get cloudEmail;

  /// No description provided for @cloudPassword.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get cloudPassword;

  /// No description provided for @cloudOtherProject.
  ///
  /// In en, this message translates to:
  /// **'Use another project'**
  String get cloudOtherProject;

  /// No description provided for @cloudChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking for changes'**
  String get cloudChecking;

  /// No description provided for @cloudRestoring.
  ///
  /// In en, this message translates to:
  /// **'Restoring: {what}'**
  String cloudRestoring(String what);

  /// No description provided for @cloudBackingUp.
  ///
  /// In en, this message translates to:
  /// **'Backing up: {what}'**
  String cloudBackingUp(String what);

  /// No description provided for @cloudNotYet.
  ///
  /// In en, this message translates to:
  /// **'Not backed up yet'**
  String get cloudNotYet;

  /// No description provided for @cloudBackedUp.
  ///
  /// In en, this message translates to:
  /// **'Backed up {when}'**
  String cloudBackedUp(String when);

  /// No description provided for @cloudBringBack.
  ///
  /// In en, this message translates to:
  /// **'Bring them back'**
  String get cloudBringBack;

  /// No description provided for @cloudDeleteToo.
  ///
  /// In en, this message translates to:
  /// **'Delete them from the backup too'**
  String get cloudDeleteToo;

  /// No description provided for @cloudFilesTooLarge.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 file is too large to back up} other{{count} files are too large to back up}}'**
  String cloudFilesTooLarge(int count);

  /// No description provided for @cloudContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get cloudContinue;

  /// No description provided for @cloudBackUpNow.
  ///
  /// In en, this message translates to:
  /// **'Back up now'**
  String get cloudBackUpNow;

  /// No description provided for @cloudAutomaticBackup.
  ///
  /// In en, this message translates to:
  /// **'Automatic backup'**
  String get cloudAutomaticBackup;

  /// No description provided for @cloudUnlockKeys.
  ///
  /// In en, this message translates to:
  /// **'Unlock saved API keys'**
  String get cloudUnlockKeys;

  /// No description provided for @cloudViewData.
  ///
  /// In en, this message translates to:
  /// **'View your data in Supabase'**
  String get cloudViewData;

  /// No description provided for @cloudSignOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get cloudSignOut;

  /// No description provided for @cloudSignOutMessage.
  ///
  /// In en, this message translates to:
  /// **'Your chats stay on this phone. This Supabase project stays saved, so you only need your password to log in again.'**
  String get cloudSignOutMessage;

  /// No description provided for @cloudDisconnect.
  ///
  /// In en, this message translates to:
  /// **'Disconnect project'**
  String get cloudDisconnect;

  /// No description provided for @cloudDisconnectMessage.
  ///
  /// In en, this message translates to:
  /// **'This phone forgets the project. Your backup and everything on this phone stay.'**
  String get cloudDisconnectMessage;

  /// No description provided for @cloudCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cloudCancel;

  /// No description provided for @cloudDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get cloudDelete;

  /// No description provided for @cloudMassDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Delete 1 item from the backup?} other{Delete {count} items from the backup?}}'**
  String cloudMassDeleteTitle(int count);

  /// No description provided for @cloudMassDeleteMessage.
  ///
  /// In en, this message translates to:
  /// **'They are already gone from this phone. After this they cannot be brought back.'**
  String get cloudMassDeleteMessage;

  /// No description provided for @cloudOtherAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'Different account'**
  String get cloudOtherAccountTitle;

  /// No description provided for @cloudOtherAccountMessage.
  ///
  /// In en, this message translates to:
  /// **'This phone was backed up to another account. Continue to add everything on this phone to the account you just used.'**
  String get cloudOtherAccountMessage;

  /// No description provided for @cloudUnlock.
  ///
  /// In en, this message translates to:
  /// **'Unlock'**
  String get cloudUnlock;

  /// No description provided for @cloudOldPassword.
  ///
  /// In en, this message translates to:
  /// **'Earlier password'**
  String get cloudOldPassword;

  /// No description provided for @cloudReplaceKeys.
  ///
  /// In en, this message translates to:
  /// **'Start with new keys'**
  String get cloudReplaceKeys;

  /// No description provided for @cloudReplaceKeysMessage.
  ///
  /// In en, this message translates to:
  /// **'API keys saved in the backup with the earlier password are deleted. Keys on this phone are saved again.'**
  String get cloudReplaceKeysMessage;

  /// No description provided for @cloudStepChats.
  ///
  /// In en, this message translates to:
  /// **'Chats'**
  String get cloudStepChats;

  /// No description provided for @cloudStepCode.
  ///
  /// In en, this message translates to:
  /// **'Code sessions'**
  String get cloudStepCode;

  /// No description provided for @cloudStepDocuments.
  ///
  /// In en, this message translates to:
  /// **'Documents'**
  String get cloudStepDocuments;

  /// No description provided for @cloudStepFiles.
  ///
  /// In en, this message translates to:
  /// **'Files'**
  String get cloudStepFiles;

  /// No description provided for @cloudStepSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get cloudStepSettings;

  /// No description provided for @cloudStepOther.
  ///
  /// In en, this message translates to:
  /// **'Everything else'**
  String get cloudStepOther;

  /// No description provided for @cloudErrorUrl.
  ///
  /// In en, this message translates to:
  /// **'That is not a Supabase project address.'**
  String get cloudErrorUrl;

  /// No description provided for @cloudErrorKey.
  ///
  /// In en, this message translates to:
  /// **'That key does not belong to this project. Use the publishable key.'**
  String get cloudErrorKey;

  /// No description provided for @cloudErrorSecretKey.
  ///
  /// In en, this message translates to:
  /// **'That is a secret key. It gives full access to your project, so Blorple does not accept it. Use the publishable key.'**
  String get cloudErrorSecretKey;

  /// No description provided for @cloudErrorUnreachable.
  ///
  /// In en, this message translates to:
  /// **'Your Supabase project did not answer. Check your connection.'**
  String get cloudErrorUnreachable;

  /// No description provided for @cloudErrorBlocked.
  ///
  /// In en, this message translates to:
  /// **'Strict Offline Mode is blocking this. Turn it off in Privacy & Network Centre.'**
  String get cloudErrorBlocked;

  /// No description provided for @cloudErrorPaused.
  ///
  /// In en, this message translates to:
  /// **'Your Supabase project is paused. Open it in the Supabase dashboard to start it again.'**
  String get cloudErrorPaused;

  /// No description provided for @cloudErrorSetup.
  ///
  /// In en, this message translates to:
  /// **'The Blorple tables are missing. Run the SQL in your project, then try again.'**
  String get cloudErrorSetup;

  /// No description provided for @cloudErrorUpdate.
  ///
  /// In en, this message translates to:
  /// **'This backup was made by a newer version. Update Blorple.'**
  String get cloudErrorUpdate;

  /// No description provided for @cloudErrorToken.
  ///
  /// In en, this message translates to:
  /// **'Supabase refused that access token. It needs access to this project’s database, auth settings and API keys.'**
  String get cloudErrorToken;

  /// No description provided for @cloudErrorPassword.
  ///
  /// In en, this message translates to:
  /// **'Wrong email or password.'**
  String get cloudErrorPassword;

  /// No description provided for @cloudErrorEmailTaken.
  ///
  /// In en, this message translates to:
  /// **'This email already has an account. Log in instead.'**
  String get cloudErrorEmailTaken;

  /// No description provided for @cloudErrorEmail.
  ///
  /// In en, this message translates to:
  /// **'Check the email address.'**
  String get cloudErrorEmail;

  /// No description provided for @cloudErrorConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm your email first, then log in. To skip this, turn off “Confirm email” in your project’s auth settings.'**
  String get cloudErrorConfirm;

  /// No description provided for @cloudErrorWeak.
  ///
  /// In en, this message translates to:
  /// **'Choose a longer password.'**
  String get cloudErrorWeak;

  /// No description provided for @cloudErrorSignups.
  ///
  /// In en, this message translates to:
  /// **'Sign-ups are turned off in your project’s auth settings.'**
  String get cloudErrorSignups;

  /// No description provided for @cloudErrorSession.
  ///
  /// In en, this message translates to:
  /// **'Please log in again.'**
  String get cloudErrorSession;

  /// No description provided for @cloudErrorFull.
  ///
  /// In en, this message translates to:
  /// **'Your Supabase project is out of space.'**
  String get cloudErrorFull;

  /// No description provided for @cloudErrorRate.
  ///
  /// In en, this message translates to:
  /// **'Supabase is busy. Blorple will try again shortly.'**
  String get cloudErrorRate;

  /// No description provided for @cloudErrorVault.
  ///
  /// In en, this message translates to:
  /// **'These keys were locked with an earlier password.'**
  String get cloudErrorVault;

  /// No description provided for @cloudErrorMassDelete.
  ///
  /// In en, this message translates to:
  /// **'Many items are gone from this phone. Nothing was deleted from the backup yet.'**
  String get cloudErrorMassDelete;

  /// No description provided for @cloudErrorServer.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong in your Supabase project. The details are in the Error Log and in Supabase.'**
  String get cloudErrorServer;

  /// No description provided for @showPassword.
  ///
  /// In en, this message translates to:
  /// **'Show'**
  String get showPassword;

  /// No description provided for @hidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide'**
  String get hidePassword;

  /// No description provided for @connectorsSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Connectors'**
  String get connectorsSheetTitle;

  /// No description provided for @connectorsAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get connectorsAdd;

  /// No description provided for @connectorsOffline.
  ///
  /// In en, this message translates to:
  /// **'Strict Offline is on.'**
  String get connectorsOffline;

  /// No description provided for @connectorOther.
  ///
  /// In en, this message translates to:
  /// **'Another MCP server'**
  String get connectorOther;

  /// No description provided for @connectorSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get connectorSignIn;

  /// No description provided for @connectorSignOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get connectorSignOut;

  /// No description provided for @connectorConnect.
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get connectorConnect;

  /// No description provided for @connectorDismiss.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get connectorDismiss;

  /// No description provided for @connectorGetToken.
  ///
  /// In en, this message translates to:
  /// **'Get a token'**
  String get connectorGetToken;

  /// No description provided for @connectorReads.
  ///
  /// In en, this message translates to:
  /// **'Read without asking'**
  String get connectorReads;

  /// No description provided for @connectorNeedsSignIn.
  ///
  /// In en, this message translates to:
  /// **'{name} needs you to sign in'**
  String connectorNeedsSignIn(String name);

  /// No description provided for @connectorNotConnected.
  ///
  /// In en, this message translates to:
  /// **'{name} is not connected'**
  String connectorNotConnected(String name);

  /// No description provided for @connectorToolCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 tool} other{{count} tools}}'**
  String connectorToolCount(int count);

  /// No description provided for @connectorsConnectService.
  ///
  /// In en, this message translates to:
  /// **'Connect a service'**
  String get connectorsConnectService;

  /// No description provided for @connectorFolders.
  ///
  /// In en, this message translates to:
  /// **'Phone folders'**
  String get connectorFolders;

  /// No description provided for @connectorFolderAdd.
  ///
  /// In en, this message translates to:
  /// **'Phone folder'**
  String get connectorFolderAdd;

  /// No description provided for @connectorFolderRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove folder'**
  String get connectorFolderRemove;

  /// No description provided for @connectorFolderMissing.
  ///
  /// In en, this message translates to:
  /// **'Not found'**
  String get connectorFolderMissing;

  /// No description provided for @mcpProgramTitle.
  ///
  /// In en, this message translates to:
  /// **'Program on your device'**
  String get mcpProgramTitle;

  /// No description provided for @mcpProgramCommand.
  ///
  /// In en, this message translates to:
  /// **'Command or JSON config'**
  String get mcpProgramCommand;

  /// No description provided for @mcpProgramName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get mcpProgramName;

  /// No description provided for @mcpProgramVariables.
  ///
  /// In en, this message translates to:
  /// **'Variables'**
  String get mcpProgramVariables;

  /// No description provided for @mcpProgramDevice.
  ///
  /// In en, this message translates to:
  /// **'Device'**
  String get mcpProgramDevice;

  /// No description provided for @mcpProgramReview.
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get mcpProgramReview;

  /// No description provided for @mcpProgramRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get mcpProgramRemove;

  /// No description provided for @mcpProgramBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get mcpProgramBack;

  /// No description provided for @mcpProgramRun.
  ///
  /// In en, this message translates to:
  /// **'Approve and run'**
  String get mcpProgramRun;

  /// No description provided for @mcpProgramStarting.
  ///
  /// In en, this message translates to:
  /// **'Starting…'**
  String get mcpProgramStarting;

  /// No description provided for @mcpProgramDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get mcpProgramDone;

  /// No description provided for @mcpProgramPair.
  ///
  /// In en, this message translates to:
  /// **'Connect a device'**
  String get mcpProgramPair;

  /// No description provided for @mcpProgramNeedsDevice.
  ///
  /// In en, this message translates to:
  /// **'This needs Termux or a computer connected in Code.'**
  String get mcpProgramNeedsDevice;

  /// No description provided for @mcpProgramRunTitle.
  ///
  /// In en, this message translates to:
  /// **'Run this on {device}?'**
  String mcpProgramRunTitle(String device);

  /// No description provided for @mcpProgramWarning.
  ///
  /// In en, this message translates to:
  /// **'It can read files and go online as your user on {device}. Run only programs you trust.'**
  String mcpProgramWarning(String device);

  /// No description provided for @usageTitle.
  ///
  /// In en, this message translates to:
  /// **'Usage'**
  String get usageTitle;

  /// No description provided for @usageRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh usage'**
  String get usageRefresh;

  /// No description provided for @usageLimitsTab.
  ///
  /// In en, this message translates to:
  /// **'Limits'**
  String get usageLimitsTab;

  /// No description provided for @usageModelsTab.
  ///
  /// In en, this message translates to:
  /// **'By model'**
  String get usageModelsTab;

  /// No description provided for @usageNoDevice.
  ///
  /// In en, this message translates to:
  /// **'No device connected'**
  String get usageNoDevice;

  /// No description provided for @usageConnectDevice.
  ///
  /// In en, this message translates to:
  /// **'Connect device'**
  String get usageConnectDevice;

  /// No description provided for @usageNoAgents.
  ///
  /// In en, this message translates to:
  /// **'No coding agents on this device'**
  String get usageNoAgents;

  /// No description provided for @usageNoTokens.
  ///
  /// In en, this message translates to:
  /// **'No tokens used in this period'**
  String get usageNoTokens;

  /// No description provided for @usageToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get usageToday;

  /// No description provided for @usageDays.
  ///
  /// In en, this message translates to:
  /// **'{count} days'**
  String usageDays(int count);

  /// No description provided for @usageHours.
  ///
  /// In en, this message translates to:
  /// **'{count} hours'**
  String usageHours(int count);

  /// No description provided for @usageDaily.
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get usageDaily;

  /// No description provided for @usageWeekly.
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get usageWeekly;

  /// No description provided for @usageMonthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get usageMonthly;

  /// No description provided for @usageLimit.
  ///
  /// In en, this message translates to:
  /// **'Limit'**
  String get usageLimit;

  /// No description provided for @usageLeft.
  ///
  /// In en, this message translates to:
  /// **'{percent}% left'**
  String usageLeft(int percent);

  /// No description provided for @usageResetsIn.
  ///
  /// In en, this message translates to:
  /// **'Resets in {time}'**
  String usageResetsIn(String time);

  /// No description provided for @usageHasReset.
  ///
  /// In en, this message translates to:
  /// **'Has reset. Refresh to check.'**
  String get usageHasReset;

  /// No description provided for @usageChecked.
  ///
  /// In en, this message translates to:
  /// **'Checked {time}'**
  String usageChecked(String time);

  /// No description provided for @usageJustNow.
  ///
  /// In en, this message translates to:
  /// **'just now'**
  String get usageJustNow;

  /// No description provided for @usageAgo.
  ///
  /// In en, this message translates to:
  /// **'{time} ago'**
  String usageAgo(String time);

  /// No description provided for @usageSpanDaysHours.
  ///
  /// In en, this message translates to:
  /// **'{days}d {hours}h'**
  String usageSpanDaysHours(int days, int hours);

  /// No description provided for @usageSpanDays.
  ///
  /// In en, this message translates to:
  /// **'{days}d'**
  String usageSpanDays(int days);

  /// No description provided for @usageSpanHoursMinutes.
  ///
  /// In en, this message translates to:
  /// **'{hours}h {minutes}m'**
  String usageSpanHoursMinutes(int hours, int minutes);

  /// No description provided for @usageSpanHours.
  ///
  /// In en, this message translates to:
  /// **'{hours}h'**
  String usageSpanHours(int hours);

  /// No description provided for @usageSpanMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes}m'**
  String usageSpanMinutes(int minutes);

  /// No description provided for @usageTokens.
  ///
  /// In en, this message translates to:
  /// **'{count} tokens'**
  String usageTokens(String count);

  /// No description provided for @usageInput.
  ///
  /// In en, this message translates to:
  /// **'{count} in'**
  String usageInput(String count);

  /// No description provided for @usageOutput.
  ///
  /// In en, this message translates to:
  /// **'{count} out'**
  String usageOutput(String count);

  /// No description provided for @usageCached.
  ///
  /// In en, this message translates to:
  /// **'{count} cached'**
  String usageCached(String count);

  /// No description provided for @usageNoPlan.
  ///
  /// In en, this message translates to:
  /// **'No plan limits on this sign-in'**
  String get usageNoPlan;

  /// No description provided for @usageNotReported.
  ///
  /// In en, this message translates to:
  /// **'Does not report limits'**
  String get usageNotReported;

  /// No description provided for @usageSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in to this agent to see its limits'**
  String get usageSignIn;

  /// No description provided for @usageNoModelCounts.
  ///
  /// In en, this message translates to:
  /// **'{name} does not report tokens by model'**
  String usageNoModelCounts(String name);

  /// No description provided for @usageStrictOffline.
  ///
  /// In en, this message translates to:
  /// **'Strict Offline Mode is on, so limits are not checked'**
  String get usageStrictOffline;

  /// No description provided for @usageUnreachable.
  ///
  /// In en, this message translates to:
  /// **'Could not reach {name}'**
  String usageUnreachable(String name);

  /// No description provided for @usageUpdateBridge.
  ///
  /// In en, this message translates to:
  /// **'Update the bridge to see usage'**
  String get usageUpdateBridge;

  /// No description provided for @serverAllowedDevices.
  ///
  /// In en, this message translates to:
  /// **'Allowed devices'**
  String get serverAllowedDevices;

  /// No description provided for @connectDeviceTitle.
  ///
  /// In en, this message translates to:
  /// **'Connect a device'**
  String get connectDeviceTitle;

  /// No description provided for @connectDeviceScanHint.
  ///
  /// In en, this message translates to:
  /// **'Scan to chat from another device’s browser'**
  String get connectDeviceScanHint;

  /// No description provided for @connectDeviceNotEncrypted.
  ///
  /// In en, this message translates to:
  /// **'Traffic on your network isn’t encrypted'**
  String get connectDeviceNotEncrypted;

  /// No description provided for @connectDeviceQrLabel.
  ///
  /// In en, this message translates to:
  /// **'QR code with the address and key'**
  String get connectDeviceQrLabel;

  /// No description provided for @connectDeviceAddress.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get connectDeviceAddress;

  /// No description provided for @connectDeviceKey.
  ///
  /// In en, this message translates to:
  /// **'API key'**
  String get connectDeviceKey;

  /// No description provided for @connectDeviceVariables.
  ///
  /// In en, this message translates to:
  /// **'Variables'**
  String get connectDeviceVariables;

  /// No description provided for @connectDeviceCopySettings.
  ///
  /// In en, this message translates to:
  /// **'Copy settings'**
  String get connectDeviceCopySettings;

  /// No description provided for @connectDeviceCopied.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get connectDeviceCopied;

  /// No description provided for @connectDeviceRecent.
  ///
  /// In en, this message translates to:
  /// **'Recent devices'**
  String get connectDeviceRecent;

  /// No description provided for @connectDeviceBlocked.
  ///
  /// In en, this message translates to:
  /// **'Blocked'**
  String get connectDeviceBlocked;

  /// No description provided for @connectDeviceNoNetwork.
  ///
  /// In en, this message translates to:
  /// **'Connect to Wi-Fi first'**
  String get connectDeviceNoNetwork;

  /// No description provided for @replySettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Reply settings'**
  String get replySettingsTitle;

  /// No description provided for @replySettingsAdvanced.
  ///
  /// In en, this message translates to:
  /// **'Advanced'**
  String get replySettingsAdvanced;

  /// No description provided for @replySettingsReset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get replySettingsReset;

  /// No description provided for @replySettingsMinP.
  ///
  /// In en, this message translates to:
  /// **'Min-P'**
  String get replySettingsMinP;

  /// No description provided for @replySettingsTopK.
  ///
  /// In en, this message translates to:
  /// **'Top-K'**
  String get replySettingsTopK;

  /// No description provided for @replySettingsRepeatPenalty.
  ///
  /// In en, this message translates to:
  /// **'Repeat penalty'**
  String get replySettingsRepeatPenalty;

  /// No description provided for @replySettingsPresencePenalty.
  ///
  /// In en, this message translates to:
  /// **'Presence penalty'**
  String get replySettingsPresencePenalty;

  /// No description provided for @replySettingsFrequencyPenalty.
  ///
  /// In en, this message translates to:
  /// **'Frequency penalty'**
  String get replySettingsFrequencyPenalty;

  /// No description provided for @replySettingsSeed.
  ///
  /// In en, this message translates to:
  /// **'Seed'**
  String get replySettingsSeed;

  /// No description provided for @replySettingsMaxTokens.
  ///
  /// In en, this message translates to:
  /// **'Max tokens'**
  String get replySettingsMaxTokens;

  /// No description provided for @replySettingsUnsupported.
  ///
  /// In en, this message translates to:
  /// **'Sampling settings are managed by this model.'**
  String get replySettingsUnsupported;

  /// No description provided for @replySettingsApply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get replySettingsApply;

  /// No description provided for @chatTemplateLabel.
  ///
  /// In en, this message translates to:
  /// **'Chat template'**
  String get chatTemplateLabel;

  /// No description provided for @chatTemplateFromFile.
  ///
  /// In en, this message translates to:
  /// **'From the file'**
  String get chatTemplateFromFile;

  /// No description provided for @chatTemplateChatMl.
  ///
  /// In en, this message translates to:
  /// **'ChatML'**
  String get chatTemplateChatMl;

  /// No description provided for @chatTemplateLlama3.
  ///
  /// In en, this message translates to:
  /// **'Llama 3'**
  String get chatTemplateLlama3;

  /// No description provided for @chatTemplateMistral.
  ///
  /// In en, this message translates to:
  /// **'Mistral'**
  String get chatTemplateMistral;

  /// No description provided for @chatTemplateGemma.
  ///
  /// In en, this message translates to:
  /// **'Gemma'**
  String get chatTemplateGemma;

  /// No description provided for @chatTemplatePhi.
  ///
  /// In en, this message translates to:
  /// **'Phi'**
  String get chatTemplatePhi;

  /// No description provided for @chatTemplateAlpaca.
  ///
  /// In en, this message translates to:
  /// **'Alpaca'**
  String get chatTemplateAlpaca;

  /// No description provided for @chatTemplatePlain.
  ///
  /// In en, this message translates to:
  /// **'Plain completion'**
  String get chatTemplatePlain;

  /// No description provided for @chatTemplateOverrideWarning.
  ///
  /// In en, this message translates to:
  /// **'Wrong template, worse replies.'**
  String get chatTemplateOverrideWarning;

  /// No description provided for @lorebooksTitle.
  ///
  /// In en, this message translates to:
  /// **'Lorebooks'**
  String get lorebooksTitle;

  /// No description provided for @lorebooksEmpty.
  ///
  /// In en, this message translates to:
  /// **'No lorebooks yet'**
  String get lorebooksEmpty;

  /// No description provided for @lorebooksCreate.
  ///
  /// In en, this message translates to:
  /// **'Create lorebook'**
  String get lorebooksCreate;

  /// No description provided for @lorebooksImport.
  ///
  /// In en, this message translates to:
  /// **'Import lorebook'**
  String get lorebooksImport;

  /// No description provided for @lorebooksEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit lorebook'**
  String get lorebooksEdit;

  /// No description provided for @lorebooksDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete lorebook'**
  String get lorebooksDelete;

  /// No description provided for @lorebooksDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete lorebook?'**
  String get lorebooksDeleteTitle;

  /// No description provided for @lorebooksDeleteMessage.
  ///
  /// In en, this message translates to:
  /// **'Delete \"{name}\" and all of its entries?'**
  String lorebooksDeleteMessage(String name);

  /// No description provided for @lorebooksNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get lorebooksNameLabel;

  /// No description provided for @lorebooksScanDepth.
  ///
  /// In en, this message translates to:
  /// **'Scan depth'**
  String get lorebooksScanDepth;

  /// No description provided for @lorebooksBudgetPercent.
  ///
  /// In en, this message translates to:
  /// **'Token budget'**
  String get lorebooksBudgetPercent;

  /// No description provided for @lorebooksRecursive.
  ///
  /// In en, this message translates to:
  /// **'Recursive scan'**
  String get lorebooksRecursive;

  /// No description provided for @lorebooksEntryCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 entry} other{{count} entries}}'**
  String lorebooksEntryCount(int count);

  /// No description provided for @lorebooksEntriesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No entries yet'**
  String get lorebooksEntriesEmpty;

  /// No description provided for @lorebooksAddEntry.
  ///
  /// In en, this message translates to:
  /// **'Add entry'**
  String get lorebooksAddEntry;

  /// No description provided for @lorebooksEditEntry.
  ///
  /// In en, this message translates to:
  /// **'Edit entry'**
  String get lorebooksEditEntry;

  /// No description provided for @lorebooksDeleteEntryTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete entry?'**
  String get lorebooksDeleteEntryTitle;

  /// No description provided for @lorebooksDeleteEntryMessage.
  ///
  /// In en, this message translates to:
  /// **'Remove this lorebook entry?'**
  String get lorebooksDeleteEntryMessage;

  /// No description provided for @lorebooksEntryKeys.
  ///
  /// In en, this message translates to:
  /// **'Keys'**
  String get lorebooksEntryKeys;

  /// No description provided for @lorebooksEntryContent.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get lorebooksEntryContent;

  /// No description provided for @lorebooksEntryConstant.
  ///
  /// In en, this message translates to:
  /// **'Always on'**
  String get lorebooksEntryConstant;

  /// No description provided for @lorebooksEntryOrder.
  ///
  /// In en, this message translates to:
  /// **'Order'**
  String get lorebooksEntryOrder;

  /// No description provided for @lorebooksEntryTitle.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get lorebooksEntryTitle;

  /// No description provided for @lorebooksEntrySecondaryKeys.
  ///
  /// In en, this message translates to:
  /// **'Secondary keys'**
  String get lorebooksEntrySecondaryKeys;

  /// No description provided for @lorebooksEntrySelectiveLogic.
  ///
  /// In en, this message translates to:
  /// **'Secondary logic'**
  String get lorebooksEntrySelectiveLogic;

  /// No description provided for @lorebooksEntryCaseSensitive.
  ///
  /// In en, this message translates to:
  /// **'Case sensitive'**
  String get lorebooksEntryCaseSensitive;

  /// No description provided for @lorebooksEntryMatchWholeWords.
  ///
  /// In en, this message translates to:
  /// **'Match whole words'**
  String get lorebooksEntryMatchWholeWords;

  /// No description provided for @lorebooksLogicAndAny.
  ///
  /// In en, this message translates to:
  /// **'AND ANY'**
  String get lorebooksLogicAndAny;

  /// No description provided for @lorebooksLogicAndAll.
  ///
  /// In en, this message translates to:
  /// **'AND ALL'**
  String get lorebooksLogicAndAll;

  /// No description provided for @lorebooksLogicNotAny.
  ///
  /// In en, this message translates to:
  /// **'NOT ANY'**
  String get lorebooksLogicNotAny;

  /// No description provided for @lorebooksLogicNotAll.
  ///
  /// In en, this message translates to:
  /// **'NOT ALL'**
  String get lorebooksLogicNotAll;

  /// No description provided for @lorebooksImported.
  ///
  /// In en, this message translates to:
  /// **'Imported \"{name}\"'**
  String lorebooksImported(String name);

  /// No description provided for @lorebooksLinkedSection.
  ///
  /// In en, this message translates to:
  /// **'Linked lorebooks'**
  String get lorebooksLinkedSection;

  /// No description provided for @lorebooksManage.
  ///
  /// In en, this message translates to:
  /// **'Manage lorebooks'**
  String get lorebooksManage;

  /// No description provided for @lorebooksSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get lorebooksSave;

  /// No description provided for @lorebooksDeleteAction.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get lorebooksDeleteAction;

  /// No description provided for @ragSearchOptionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Search options'**
  String get ragSearchOptionsTitle;

  /// No description provided for @ragSearchSourcesLabel.
  ///
  /// In en, this message translates to:
  /// **'Search sources'**
  String get ragSearchSourcesLabel;

  /// No description provided for @ragSourceDocuments.
  ///
  /// In en, this message translates to:
  /// **'Documents'**
  String get ragSourceDocuments;

  /// No description provided for @ragSourceMemories.
  ///
  /// In en, this message translates to:
  /// **'Memories'**
  String get ragSourceMemories;

  /// No description provided for @ragSourceBoth.
  ///
  /// In en, this message translates to:
  /// **'Both'**
  String get ragSourceBoth;

  /// No description provided for @ragQueryRewriteTitle.
  ///
  /// In en, this message translates to:
  /// **'Query rewriting'**
  String get ragQueryRewriteTitle;

  /// No description provided for @ragHydeTitle.
  ///
  /// In en, this message translates to:
  /// **'Sample answer (HyDE)'**
  String get ragHydeTitle;

  /// No description provided for @ragListwiseRerankTitle.
  ///
  /// In en, this message translates to:
  /// **'Reranking'**
  String get ragListwiseRerankTitle;

  /// No description provided for @ragReindexDocuments.
  ///
  /// In en, this message translates to:
  /// **'Re-index documents'**
  String get ragReindexDocuments;

  /// No description provided for @ragReindexDocument.
  ///
  /// In en, this message translates to:
  /// **'Re-index'**
  String get ragReindexDocument;

  /// No description provided for @ragReindexDone.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{All documents up to date} =1{Re-indexed 1 document} other{Re-indexed {count} documents}}'**
  String ragReindexDone(int count);

  /// No description provided for @ragNeedsReview.
  ///
  /// In en, this message translates to:
  /// **'Needs review'**
  String get ragNeedsReview;

  /// No description provided for @ragOcrConfidenceSection.
  ///
  /// In en, this message translates to:
  /// **'OCR page confidence'**
  String get ragOcrConfidenceSection;

  /// No description provided for @ragOcrPageConfidence.
  ///
  /// In en, this message translates to:
  /// **'Page {page}: {percent}%'**
  String ragOcrPageConfidence(int page, int percent);

  /// No description provided for @ragOcrConfidenceUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Per-page OCR confidence was not reported.'**
  String get ragOcrConfidenceUnavailable;

  /// No description provided for @ragIndexingCancelled.
  ///
  /// In en, this message translates to:
  /// **'Document indexing cancelled.'**
  String get ragIndexingCancelled;

  /// No description provided for @ragCancelIndexing.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get ragCancelIndexing;

  /// No description provided for @ragEditMemoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit Memory Entry'**
  String get ragEditMemoryTitle;

  /// No description provided for @ragSaveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get ragSaveChanges;

  /// No description provided for @replyVersionPrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous version'**
  String get replyVersionPrevious;

  /// No description provided for @replyVersionNext.
  ///
  /// In en, this message translates to:
  /// **'Next version'**
  String get replyVersionNext;

  /// No description provided for @replyVersionCounter.
  ///
  /// In en, this message translates to:
  /// **'Version {current} of {total}'**
  String replyVersionCounter(int current, int total);

  /// No description provided for @replyRegenerate.
  ///
  /// In en, this message translates to:
  /// **'Regenerate'**
  String get replyRegenerate;

  /// No description provided for @replyDeleteVersion.
  ///
  /// In en, this message translates to:
  /// **'Delete this version'**
  String get replyDeleteVersion;

  /// No description provided for @replyMoreActions.
  ///
  /// In en, this message translates to:
  /// **'More reply actions'**
  String get replyMoreActions;

  /// No description provided for @temporaryChat.
  ///
  /// In en, this message translates to:
  /// **'Temporary chat'**
  String get temporaryChat;

  /// No description provided for @temporaryChatBadge.
  ///
  /// In en, this message translates to:
  /// **'Temporary'**
  String get temporaryChatBadge;

  /// No description provided for @temporaryChatTurnOff.
  ///
  /// In en, this message translates to:
  /// **'Exit temporary chat'**
  String get temporaryChatTurnOff;

  /// No description provided for @temporaryChatEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Not saved to history or memory.'**
  String get temporaryChatEmptyHint;

  /// No description provided for @temporaryChatKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep chat'**
  String get temporaryChatKeep;

  /// No description provided for @temporaryChatLeaveTitle.
  ///
  /// In en, this message translates to:
  /// **'Leave temporary chat?'**
  String get temporaryChatLeaveTitle;

  /// No description provided for @temporaryChatLeaveBody.
  ///
  /// In en, this message translates to:
  /// **'This chat is not saved. Keep it in your history or delete it?'**
  String get temporaryChatLeaveBody;

  /// No description provided for @temporaryChatDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get temporaryChatDelete;

  /// No description provided for @modelFitFilterChip.
  ///
  /// In en, this message translates to:
  /// **'Fits your phone'**
  String get modelFitFilterChip;

  /// No description provided for @modelFitSortOption.
  ///
  /// In en, this message translates to:
  /// **'Fits your phone'**
  String get modelFitSortOption;

  /// No description provided for @modelFitBadgeFits.
  ///
  /// In en, this message translates to:
  /// **'Fits (est.)'**
  String get modelFitBadgeFits;

  /// No description provided for @modelFitBadgeTight.
  ///
  /// In en, this message translates to:
  /// **'Tight (est.)'**
  String get modelFitBadgeTight;

  /// No description provided for @modelFitBadgeTooLarge.
  ///
  /// In en, this message translates to:
  /// **'Too large (est.)'**
  String get modelFitBadgeTooLarge;

  /// No description provided for @modelFitBadgeUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get modelFitBadgeUnknown;

  /// No description provided for @modelFitEstimateNote.
  ///
  /// In en, this message translates to:
  /// **'Estimate based on file size and phone RAM.'**
  String get modelFitEstimateNote;

  /// No description provided for @storageTitle.
  ///
  /// In en, this message translates to:
  /// **'Storage'**
  String get storageTitle;

  /// No description provided for @storageFreeSpace.
  ///
  /// In en, this message translates to:
  /// **'Free space'**
  String get storageFreeSpace;

  /// No description provided for @storageFreeSpaceUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get storageFreeSpaceUnknown;

  /// No description provided for @storageModelsUsed.
  ///
  /// In en, this message translates to:
  /// **'Models'**
  String get storageModelsUsed;

  /// No description provided for @storageLeftoversSection.
  ///
  /// In en, this message translates to:
  /// **'Leftover partial downloads'**
  String get storageLeftoversSection;

  /// No description provided for @storageInstalledSection.
  ///
  /// In en, this message translates to:
  /// **'Installed models'**
  String get storageInstalledSection;

  /// No description provided for @storageNoModels.
  ///
  /// In en, this message translates to:
  /// **'No models stored'**
  String get storageNoModels;

  /// No description provided for @storageQuantUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown quant'**
  String get storageQuantUnknown;

  /// No description provided for @storageVerified.
  ///
  /// In en, this message translates to:
  /// **'Verified'**
  String get storageVerified;

  /// No description provided for @storageHashAvailable.
  ///
  /// In en, this message translates to:
  /// **'Not checked'**
  String get storageHashAvailable;

  /// No description provided for @storageNoHashKnown.
  ///
  /// In en, this message translates to:
  /// **'No hash known'**
  String get storageNoHashKnown;

  /// No description provided for @storageChecksumMismatch.
  ///
  /// In en, this message translates to:
  /// **'Checksum mismatch'**
  String get storageChecksumMismatch;

  /// No description provided for @storageVerifyFile.
  ///
  /// In en, this message translates to:
  /// **'Verify file'**
  String get storageVerifyFile;

  /// No description provided for @storageVerifying.
  ///
  /// In en, this message translates to:
  /// **'Verifying…'**
  String get storageVerifying;

  /// No description provided for @storageVerifyPassed.
  ///
  /// In en, this message translates to:
  /// **'SHA-256 verified'**
  String get storageVerifyPassed;

  /// No description provided for @storageVerifyFailed.
  ///
  /// In en, this message translates to:
  /// **'SHA-256 mismatch — file may be incomplete or corrupted'**
  String get storageVerifyFailed;

  /// No description provided for @storageVerifyNoHash.
  ///
  /// In en, this message translates to:
  /// **'No trusted SHA-256 hash is known for this file'**
  String get storageVerifyNoHash;

  /// No description provided for @storageVerifyError.
  ///
  /// In en, this message translates to:
  /// **'Verification failed: {error}'**
  String storageVerifyError(String error);

  /// No description provided for @storageDeleteModelTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}?'**
  String storageDeleteModelTitle(String name);

  /// No description provided for @storageDeleteModelBody.
  ///
  /// In en, this message translates to:
  /// **'Removes {size} from device storage.'**
  String storageDeleteModelBody(String size);

  /// No description provided for @storageDeleteLeftoverTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete partial file?'**
  String get storageDeleteLeftoverTitle;

  /// No description provided for @storageDeleteLeftoverBody.
  ///
  /// In en, this message translates to:
  /// **'Removes leftover file {name} ({size}).'**
  String storageDeleteLeftoverBody(String name, String size);

  /// No description provided for @storageDeleteAllLeftovers.
  ///
  /// In en, this message translates to:
  /// **'Clean up all'**
  String get storageDeleteAllLeftovers;

  /// No description provided for @storageDeleteAllLeftoversTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete all leftover partials?'**
  String get storageDeleteAllLeftoversTitle;

  /// No description provided for @storageDeleteAllLeftoversBody.
  ///
  /// In en, this message translates to:
  /// **'Removes {count} leftover partial files ({size}).'**
  String storageDeleteAllLeftoversBody(int count, String size);

  /// No description provided for @storageDeleteAction.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get storageDeleteAction;

  /// No description provided for @storageDeletedMessage.
  ///
  /// In en, this message translates to:
  /// **'{name} deleted'**
  String storageDeletedMessage(String name);

  /// No description provided for @abiUnsupportedTitle.
  ///
  /// In en, this message translates to:
  /// **'On-device models unavailable'**
  String get abiUnsupportedTitle;

  /// No description provided for @abiUnsupportedBody.
  ///
  /// In en, this message translates to:
  /// **'This phone ({abi}) has no on-device model runtime. Use a remote provider such as Ollama or an OpenAI-compatible server instead.'**
  String abiUnsupportedBody(String abi);

  /// No description provided for @abiCactusUnsupportedTitle.
  ///
  /// In en, this message translates to:
  /// **'Cactus runtime unavailable'**
  String get abiCactusUnsupportedTitle;

  /// No description provided for @abiCactusUnsupportedBody.
  ///
  /// In en, this message translates to:
  /// **'This device ({abi}) does not include the Cactus runtime. Download a GGUF model or use a remote provider instead.'**
  String abiCactusUnsupportedBody(String abi);

  /// No description provided for @abiOpenProvidersAction.
  ///
  /// In en, this message translates to:
  /// **'Open Providers'**
  String get abiOpenProvidersAction;

  /// No description provided for @ollamaTreatAsVisionTitle.
  ///
  /// In en, this message translates to:
  /// **'Treat as vision model'**
  String get ollamaTreatAsVisionTitle;

  /// No description provided for @ollamaVisionSetByYou.
  ///
  /// In en, this message translates to:
  /// **'Set by you'**
  String get ollamaVisionSetByYou;

  /// No description provided for @ollamaVisionSetByYouNotice.
  ///
  /// In en, this message translates to:
  /// **'Vision enabled by you (not verified by Ollama).'**
  String get ollamaVisionSetByYouNotice;

  /// No description provided for @ollamaVisionBadge.
  ///
  /// In en, this message translates to:
  /// **'Vision · Set by you'**
  String get ollamaVisionBadge;

  /// No description provided for @ragIndexAgain.
  ///
  /// In en, this message translates to:
  /// **'Index again'**
  String get ragIndexAgain;

  /// No description provided for @ragDocumentsNeedReindex.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 document needs indexing again} other{{count} documents need indexing again}}'**
  String ragDocumentsNeedReindex(int count);

  /// No description provided for @ragEmbedderMissingNotice.
  ///
  /// In en, this message translates to:
  /// **'Embedding model is not installed. Searching by keywords until it is downloaded.'**
  String get ragEmbedderMissingNotice;

  /// No description provided for @ragEmbedderBrokenNotice.
  ///
  /// In en, this message translates to:
  /// **'Embedding model could not run ({error}). Searching by keywords instead.'**
  String ragEmbedderBrokenNotice(String error);

  /// No description provided for @ragConnectionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Connections'**
  String get ragConnectionsTitle;

  /// No description provided for @ragConnectionsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 connection} other{{count} connections}}'**
  String ragConnectionsCount(int count);

  /// No description provided for @ragConnectionsFull.
  ///
  /// In en, this message translates to:
  /// **'{count} connections (limit reached)'**
  String ragConnectionsFull(int count);

  /// No description provided for @ragConnectionsNeedModel.
  ///
  /// In en, this message translates to:
  /// **'Needs a chat model on this device'**
  String get ragConnectionsNeedModel;

  /// No description provided for @voiceTitle.
  ///
  /// In en, this message translates to:
  /// **'Voice'**
  String get voiceTitle;

  /// No description provided for @voiceReadRepliesAloud.
  ///
  /// In en, this message translates to:
  /// **'Read replies aloud'**
  String get voiceReadRepliesAloud;

  /// No description provided for @voicePickerLabel.
  ///
  /// In en, this message translates to:
  /// **'Voice'**
  String get voicePickerLabel;

  /// No description provided for @voiceAutomatic.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get voiceAutomatic;

  /// No description provided for @voiceNeedsInternet.
  ///
  /// In en, this message translates to:
  /// **'Needs internet'**
  String get voiceNeedsInternet;

  /// No description provided for @voiceNeuralGroup.
  ///
  /// In en, this message translates to:
  /// **'Neural voices'**
  String get voiceNeuralGroup;

  /// No description provided for @voiceSpeedLabel.
  ///
  /// In en, this message translates to:
  /// **'Speed'**
  String get voiceSpeedLabel;

  /// No description provided for @voiceListen.
  ///
  /// In en, this message translates to:
  /// **'Listen'**
  String get voiceListen;

  /// No description provided for @voiceStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get voiceStop;

  /// No description provided for @voiceReadAloudTooltip.
  ///
  /// In en, this message translates to:
  /// **'Read aloud'**
  String get voiceReadAloudTooltip;

  /// No description provided for @voiceStopReadingTooltip.
  ///
  /// In en, this message translates to:
  /// **'Stop reading'**
  String get voiceStopReadingTooltip;

  /// No description provided for @voiceSampleSentence.
  ///
  /// In en, this message translates to:
  /// **'This is how Blorple reads replies aloud.'**
  String get voiceSampleSentence;

  /// No description provided for @providerInputPriceLabel.
  ///
  /// In en, this message translates to:
  /// **'Input price per 1M tokens (USD, optional)'**
  String get providerInputPriceLabel;

  /// No description provided for @providerOutputPriceLabel.
  ///
  /// In en, this message translates to:
  /// **'Output price per 1M tokens (USD, optional)'**
  String get providerOutputPriceLabel;

  /// No description provided for @providerPriceInvalidError.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid non-negative price.'**
  String get providerPriceInvalidError;

  /// No description provided for @usageRemoteProviders.
  ///
  /// In en, this message translates to:
  /// **'Remote providers'**
  String get usageRemoteProviders;

  /// No description provided for @usageMonthLabel.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get usageMonthLabel;

  /// No description provided for @usageTokensInOut.
  ///
  /// In en, this message translates to:
  /// **'{input} in · {output} out'**
  String usageTokensInOut(String input, String output);

  /// No description provided for @usageAboutCost.
  ///
  /// In en, this message translates to:
  /// **'about {amount}'**
  String usageAboutCost(String amount);

  /// No description provided for @usageRepliesWithoutCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 reply without a count} other{{count} replies without a count}}'**
  String usageRepliesWithoutCount(int count);

  /// No description provided for @usageClearAction.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get usageClearAction;

  /// No description provided for @usageClearTitle.
  ///
  /// In en, this message translates to:
  /// **'Clear remote usage?'**
  String get usageClearTitle;

  /// No description provided for @usageClearBody.
  ///
  /// In en, this message translates to:
  /// **'Removes recorded remote provider token counts and costs from this phone.'**
  String get usageClearBody;

  /// No description provided for @audioWorkspace.
  ///
  /// In en, this message translates to:
  /// **'Audio Workspace'**
  String get audioWorkspace;

  /// No description provided for @audioSource.
  ///
  /// In en, this message translates to:
  /// **'Recording'**
  String get audioSource;

  /// No description provided for @audioRecord.
  ///
  /// In en, this message translates to:
  /// **'Record'**
  String get audioRecord;

  /// No description provided for @audioUpload.
  ///
  /// In en, this message translates to:
  /// **'Choose a file'**
  String get audioUpload;

  /// No description provided for @audioResume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get audioResume;

  /// No description provided for @audioPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get audioPause;

  /// No description provided for @audioPlay.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get audioPlay;

  /// No description provided for @audioStopSave.
  ///
  /// In en, this message translates to:
  /// **'Stop and save'**
  String get audioStopSave;

  /// No description provided for @audioDiscard.
  ///
  /// In en, this message translates to:
  /// **'Cancel and delete'**
  String get audioDiscard;

  /// No description provided for @audioRename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get audioRename;

  /// No description provided for @audioReplace.
  ///
  /// In en, this message translates to:
  /// **'Choose another'**
  String get audioReplace;

  /// No description provided for @transcribe.
  ///
  /// In en, this message translates to:
  /// **'Transcribe'**
  String get transcribe;

  /// No description provided for @transcriptLanguage.
  ///
  /// In en, this message translates to:
  /// **'Spoken language'**
  String get transcriptLanguage;

  /// No description provided for @transcriptLanguageAuto.
  ///
  /// In en, this message translates to:
  /// **'Detect automatically'**
  String get transcriptLanguageAuto;

  /// No description provided for @transcriptModel.
  ///
  /// In en, this message translates to:
  /// **'Speech model'**
  String get transcriptModel;

  /// No description provided for @transcriptModelSetup.
  ///
  /// In en, this message translates to:
  /// **'Download a speech model'**
  String get transcriptModelSetup;

  /// No description provided for @transcriptModelWhy.
  ///
  /// In en, this message translates to:
  /// **'{model} turns speech into text on this phone. The recording is never uploaded.'**
  String transcriptModelWhy(String model);

  /// No description provided for @transcripts.
  ///
  /// In en, this message translates to:
  /// **'Transcripts'**
  String get transcripts;

  /// No description provided for @transcriptGone.
  ///
  /// In en, this message translates to:
  /// **'This transcript was deleted.'**
  String get transcriptGone;

  /// No description provided for @transcriptReading.
  ///
  /// In en, this message translates to:
  /// **'Reading the recording'**
  String get transcriptReading;

  /// No description provided for @transcriptProgress.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total}'**
  String transcriptProgress(String done, String total);

  /// No description provided for @transcriptStoppedAt.
  ///
  /// In en, this message translates to:
  /// **'Stopped at {time}'**
  String transcriptStoppedAt(String time);

  /// No description provided for @transcriptContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get transcriptContinue;

  /// No description provided for @transcriptBusy.
  ///
  /// In en, this message translates to:
  /// **'Another recording is being transcribed.'**
  String get transcriptBusy;

  /// No description provided for @transcriptProblemMissing.
  ///
  /// In en, this message translates to:
  /// **'The recording is no longer on this phone. The text stays.'**
  String get transcriptProblemMissing;

  /// No description provided for @transcriptProblemNoSound.
  ///
  /// In en, this message translates to:
  /// **'This file has no sound.'**
  String get transcriptProblemNoSound;

  /// No description provided for @transcriptProblemUnsupported.
  ///
  /// In en, this message translates to:
  /// **'This phone cannot read this kind of audio file.'**
  String get transcriptProblemUnsupported;

  /// No description provided for @transcriptProblemTooLong.
  ///
  /// In en, this message translates to:
  /// **'Recordings can be up to 4 hours long.'**
  String get transcriptProblemTooLong;

  /// No description provided for @transcriptProblemBroken.
  ///
  /// In en, this message translates to:
  /// **'This audio file is damaged.'**
  String get transcriptProblemBroken;

  /// No description provided for @transcriptProblemNoSpeech.
  ///
  /// In en, this message translates to:
  /// **'No speech was found in this recording.'**
  String get transcriptProblemNoSpeech;

  /// No description provided for @transcriptProblemNoModel.
  ///
  /// In en, this message translates to:
  /// **'The speech model is not on this phone.'**
  String get transcriptProblemNoModel;

  /// No description provided for @transcriptProblemReplyRunning.
  ///
  /// In en, this message translates to:
  /// **'Wait for the reply in the chat to end, then continue.'**
  String get transcriptProblemReplyRunning;

  /// No description provided for @transcriptProblemLowMemory.
  ///
  /// In en, this message translates to:
  /// **'There is not enough free memory for this speech model. Close other apps or choose a smaller one.'**
  String get transcriptProblemLowMemory;

  /// No description provided for @transcriptProblemEngine.
  ///
  /// In en, this message translates to:
  /// **'The speech model failed. What was read so far is kept.'**
  String get transcriptProblemEngine;

  /// No description provided for @transcriptNotUnderstood.
  ///
  /// In en, this message translates to:
  /// **'Not understood'**
  String get transcriptNotUnderstood;

  /// No description provided for @transcriptSpeakerChange.
  ///
  /// In en, this message translates to:
  /// **'Speaker change (guess)'**
  String get transcriptSpeakerChange;

  /// No description provided for @transcriptGuessSpeakers.
  ///
  /// In en, this message translates to:
  /// **'Guess speaker changes'**
  String get transcriptGuessSpeakers;

  /// No description provided for @transcriptHideSpeakers.
  ///
  /// In en, this message translates to:
  /// **'Hide speaker changes'**
  String get transcriptHideSpeakers;

  /// No description provided for @transcriptSearch.
  ///
  /// In en, this message translates to:
  /// **'Search in the text'**
  String get transcriptSearch;

  /// No description provided for @transcriptEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit text'**
  String get transcriptEdit;

  /// No description provided for @transcriptEditDone.
  ///
  /// In en, this message translates to:
  /// **'Stop editing'**
  String get transcriptEditDone;

  /// No description provided for @transcriptMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get transcriptMore;

  /// No description provided for @transcriptCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get transcriptCopy;

  /// No description provided for @transcriptCopied.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get transcriptCopied;

  /// No description provided for @transcriptShare.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get transcriptShare;

  /// No description provided for @transcriptSaveFile.
  ///
  /// In en, this message translates to:
  /// **'Save as a file'**
  String get transcriptSaveFile;

  /// No description provided for @transcriptFormatText.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get transcriptFormatText;

  /// No description provided for @transcriptFormatSubtitles.
  ///
  /// In en, this message translates to:
  /// **'Subtitles (SRT)'**
  String get transcriptFormatSubtitles;

  /// No description provided for @transcriptAgain.
  ///
  /// In en, this message translates to:
  /// **'Transcribe again'**
  String get transcriptAgain;

  /// No description provided for @transcriptAgainMessage.
  ///
  /// In en, this message translates to:
  /// **'The text is written again and your edits are lost.'**
  String get transcriptAgainMessage;

  /// No description provided for @transcriptDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get transcriptDelete;

  /// No description provided for @transcriptDeleteMessage.
  ///
  /// In en, this message translates to:
  /// **'The text and the recording are deleted from this phone.'**
  String get transcriptDeleteMessage;

  /// No description provided for @transcriptDeleteKnowledge.
  ///
  /// In en, this message translates to:
  /// **'Delete it from the knowledge base too?'**
  String get transcriptDeleteKnowledge;

  /// No description provided for @transcriptKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep'**
  String get transcriptKeep;

  /// No description provided for @transcriptNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get transcriptNotes;

  /// No description provided for @transcriptNotesCreate.
  ///
  /// In en, this message translates to:
  /// **'Create notes'**
  String get transcriptNotesCreate;

  /// No description provided for @transcriptNotesAgain.
  ///
  /// In en, this message translates to:
  /// **'Write the notes again'**
  String get transcriptNotesAgain;

  /// No description provided for @transcriptNotesActions.
  ///
  /// In en, this message translates to:
  /// **'Action items'**
  String get transcriptNotesActions;

  /// No description provided for @transcriptNotesPart.
  ///
  /// In en, this message translates to:
  /// **'Writing notes, part {part} of {parts}'**
  String transcriptNotesPart(int part, int parts);

  /// No description provided for @transcriptNotesFailed.
  ///
  /// In en, this message translates to:
  /// **'The notes could not be written.'**
  String get transcriptNotesFailed;

  /// No description provided for @transcriptNotesNoModel.
  ///
  /// In en, this message translates to:
  /// **'Choose a chat model first.'**
  String get transcriptNotesNoModel;

  /// No description provided for @transcriptNotesRemote.
  ///
  /// In en, this message translates to:
  /// **'Send the text to {model}?'**
  String transcriptNotesRemote(String model);

  /// No description provided for @transcriptNotesRemoteMessage.
  ///
  /// In en, this message translates to:
  /// **'This model does not run on this phone. The whole transcript leaves it.'**
  String get transcriptNotesRemoteMessage;

  /// No description provided for @transcriptNotesSend.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get transcriptNotesSend;

  /// No description provided for @transcriptKnowledgeAdd.
  ///
  /// In en, this message translates to:
  /// **'Add to knowledge'**
  String get transcriptKnowledgeAdd;

  /// No description provided for @transcriptKnowledgeUpdate.
  ///
  /// In en, this message translates to:
  /// **'Update in knowledge'**
  String get transcriptKnowledgeUpdate;

  /// No description provided for @transcriptKnowledgeAdded.
  ///
  /// In en, this message translates to:
  /// **'Added to the knowledge base'**
  String get transcriptKnowledgeAdded;

  /// No description provided for @transcriptBack10.
  ///
  /// In en, this message translates to:
  /// **'Back 10 seconds'**
  String get transcriptBack10;

  /// No description provided for @transcriptForward10.
  ///
  /// In en, this message translates to:
  /// **'Forward 10 seconds'**
  String get transcriptForward10;

  /// No description provided for @transcriptOpenAt.
  ///
  /// In en, this message translates to:
  /// **'Open the recording at {time}'**
  String transcriptOpenAt(String time);

  /// No description provided for @transcriptSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get transcriptSave;

  /// No description provided for @computersTitle.
  ///
  /// In en, this message translates to:
  /// **'Computers'**
  String get computersTitle;

  /// No description provided for @computersEmpty.
  ///
  /// In en, this message translates to:
  /// **'No computers yet'**
  String get computersEmpty;

  /// No description provided for @computersEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Run “blorple share-models” on your computer and scan its code'**
  String get computersEmptyHint;

  /// No description provided for @computersScan.
  ///
  /// In en, this message translates to:
  /// **'Scan a code'**
  String get computersScan;

  /// No description provided for @computersPaste.
  ///
  /// In en, this message translates to:
  /// **'Paste a link'**
  String get computersPaste;

  /// No description provided for @computersFind.
  ///
  /// In en, this message translates to:
  /// **'Find on this network'**
  String get computersFind;

  /// No description provided for @computersStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get computersStop;

  /// No description provided for @computersFound.
  ///
  /// In en, this message translates to:
  /// **'On this network'**
  String get computersFound;

  /// No description provided for @computersNoneFound.
  ///
  /// In en, this message translates to:
  /// **'No model server found'**
  String get computersNoneFound;

  /// No description provided for @computersConnected.
  ///
  /// In en, this message translates to:
  /// **'Connected'**
  String get computersConnected;

  /// No description provided for @computersUnreachable.
  ///
  /// In en, this message translates to:
  /// **'Not reachable'**
  String get computersUnreachable;

  /// No description provided for @computersPairAgain.
  ///
  /// In en, this message translates to:
  /// **'Pair again'**
  String get computersPairAgain;

  /// No description provided for @computersPair.
  ///
  /// In en, this message translates to:
  /// **'Pair'**
  String get computersPair;

  /// No description provided for @computersPaired.
  ///
  /// In en, this message translates to:
  /// **'Paired'**
  String get computersPaired;

  /// No description provided for @computersNoCode.
  ///
  /// In en, this message translates to:
  /// **'No QR code in this photo'**
  String get computersNoCode;

  /// No description provided for @computersWrongCode.
  ///
  /// In en, this message translates to:
  /// **'This is not a code for a computer'**
  String get computersWrongCode;

  /// No description provided for @computersOtherCode.
  ///
  /// In en, this message translates to:
  /// **'This code belongs to another computer'**
  String get computersOtherCode;

  /// No description provided for @computersLink.
  ///
  /// In en, this message translates to:
  /// **'Link'**
  String get computersLink;

  /// No description provided for @computersEncrypted.
  ///
  /// In en, this message translates to:
  /// **'Encrypted · {fingerprint}'**
  String computersEncrypted(String fingerprint);

  /// No description provided for @computersNotEncrypted.
  ///
  /// In en, this message translates to:
  /// **'Not encrypted: others on this network could read your messages'**
  String get computersNotEncrypted;

  /// No description provided for @computersModelCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No models} =1{1 model} other{{count} models}}'**
  String computersModelCount(int count);

  /// No description provided for @computersName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get computersName;

  /// No description provided for @computersFallback.
  ///
  /// In en, this message translates to:
  /// **'If it does not answer'**
  String get computersFallback;

  /// No description provided for @computersFallbackNone.
  ///
  /// In en, this message translates to:
  /// **'Show a message'**
  String get computersFallbackNone;

  /// No description provided for @computersVision.
  ///
  /// In en, this message translates to:
  /// **'Vision support'**
  String get computersVision;

  /// No description provided for @computersTools.
  ///
  /// In en, this message translates to:
  /// **'Tool support'**
  String get computersTools;

  /// No description provided for @computersRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get computersRemove;

  /// No description provided for @computersRemoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove {name}?'**
  String computersRemoveTitle(String name);

  /// No description provided for @computersRemoveBody.
  ///
  /// In en, this message translates to:
  /// **'This deletes its key from this phone. To use it again, pair it again.'**
  String get computersRemoveBody;

  /// No description provided for @computersAnsweredHere.
  ///
  /// In en, this message translates to:
  /// **'{computer} was not available. Answered by {model} on this phone.'**
  String computersAnsweredHere(String computer, String model);

  /// No description provided for @computersConnect.
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get computersConnect;

  /// No description provided for @computersRefused.
  ///
  /// In en, this message translates to:
  /// **'Refused. Get a new code from this computer.'**
  String get computersRefused;

  /// No description provided for @computersRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get computersRetry;

  /// No description provided for @templateManagementTitle.
  ///
  /// In en, this message translates to:
  /// **'Message Templates'**
  String get templateManagementTitle;

  /// No description provided for @templateManagementCopied.
  ///
  /// In en, this message translates to:
  /// **'Copied to clipboard'**
  String get templateManagementCopied;

  /// No description provided for @networkAuditTitle.
  ///
  /// In en, this message translates to:
  /// **'Network Audit Log'**
  String get networkAuditTitle;

  /// No description provided for @networkAuditRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get networkAuditRefresh;

  /// No description provided for @networkAuditEmpty.
  ///
  /// In en, this message translates to:
  /// **'No external connections recorded in this session.'**
  String get networkAuditEmpty;

  /// No description provided for @networkAuditPurposePairedHost.
  ///
  /// In en, this message translates to:
  /// **'Paired computer'**
  String get networkAuditPurposePairedHost;

  /// No description provided for @networkAuditPurposeHostDiscovery.
  ///
  /// In en, this message translates to:
  /// **'Looking for computers'**
  String get networkAuditPurposeHostDiscovery;

  /// No description provided for @promptLibraryTitle.
  ///
  /// In en, this message translates to:
  /// **'System Prompts Library'**
  String get promptLibraryTitle;

  /// No description provided for @promptLibraryAdd.
  ///
  /// In en, this message translates to:
  /// **'Add new prompt'**
  String get promptLibraryAdd;

  /// No description provided for @promptLibraryEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No saved prompts yet'**
  String get promptLibraryEmptyTitle;

  /// No description provided for @promptLibraryEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Create custom system prompts to\nreuse across your chats.'**
  String get promptLibraryEmptyBody;

  /// No description provided for @promptLibraryCreate.
  ///
  /// In en, this message translates to:
  /// **'Create Prompt'**
  String get promptLibraryCreate;

  /// No description provided for @promptDetailsCreated.
  ///
  /// In en, this message translates to:
  /// **'Prompt created'**
  String get promptDetailsCreated;

  /// No description provided for @promptDetailsUpdated.
  ///
  /// In en, this message translates to:
  /// **'Prompt updated'**
  String get promptDetailsUpdated;

  /// No description provided for @promptDetailsDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete Prompt?'**
  String get promptDetailsDeleteTitle;

  /// No description provided for @promptDetailsDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete \"{title}\"?'**
  String promptDetailsDeleteBody(String title);

  /// No description provided for @promptDetailsNewTitle.
  ///
  /// In en, this message translates to:
  /// **'New System Prompt'**
  String get promptDetailsNewTitle;

  /// No description provided for @promptDetailsEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit Prompt'**
  String get promptDetailsEditTitle;

  /// No description provided for @promptDetailsDeleteTooltip.
  ///
  /// In en, this message translates to:
  /// **'Delete Prompt'**
  String get promptDetailsDeleteTooltip;

  /// No description provided for @promptDetailsDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get promptDetailsDelete;

  /// No description provided for @promptDetailsSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get promptDetailsSave;

  /// No description provided for @promptDetailsSection.
  ///
  /// In en, this message translates to:
  /// **'Prompt Details'**
  String get promptDetailsSection;

  /// No description provided for @promptDetailsTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get promptDetailsTitleLabel;

  /// No description provided for @promptDetailsTitleHint.
  ///
  /// In en, this message translates to:
  /// **'e.g., Python Expert, Creative Writer'**
  String get promptDetailsTitleHint;

  /// No description provided for @promptDetailsTitleRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter a title'**
  String get promptDetailsTitleRequired;

  /// No description provided for @promptDetailsInstructions.
  ///
  /// In en, this message translates to:
  /// **'Instructions'**
  String get promptDetailsInstructions;

  /// No description provided for @promptDetailsInstructionsHelp.
  ///
  /// In en, this message translates to:
  /// **'Define the persona and rules for the AI model.'**
  String get promptDetailsInstructionsHelp;

  /// No description provided for @promptDetailsContentHint.
  ///
  /// In en, this message translates to:
  /// **'You are a helpful assistant who...'**
  String get promptDetailsContentHint;

  /// No description provided for @promptDetailsContentRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter the prompt content'**
  String get promptDetailsContentRequired;

  /// No description provided for @notesDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete note?'**
  String get notesDeleteTitle;

  /// No description provided for @notesDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'\"{title}\" will be removed from this device.'**
  String notesDeleteBody(String title);

  /// No description provided for @notesDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get notesDelete;

  /// No description provided for @notesTitle.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get notesTitle;

  /// No description provided for @notesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No notes yet'**
  String get notesEmpty;

  /// No description provided for @notesActions.
  ///
  /// In en, this message translates to:
  /// **'Note actions'**
  String get notesActions;

  /// No description provided for @notesCopied.
  ///
  /// In en, this message translates to:
  /// **'Note copied.'**
  String get notesCopied;

  /// No description provided for @notesCopyText.
  ///
  /// In en, this message translates to:
  /// **'Copy text'**
  String get notesCopyText;

  /// No description provided for @notesEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit note'**
  String get notesEditTitle;

  /// No description provided for @notesSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get notesSave;

  /// No description provided for @notesTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get notesTitleLabel;

  /// No description provided for @notesContentLabel.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get notesContentLabel;

  /// No description provided for @notesValidationError.
  ///
  /// In en, this message translates to:
  /// **'A note needs both a title and some text.'**
  String get notesValidationError;

  /// No description provided for @docsTitle.
  ///
  /// In en, this message translates to:
  /// **'Documentation'**
  String get docsTitle;

  /// No description provided for @promptLabTitle.
  ///
  /// In en, this message translates to:
  /// **'Prompt Lab'**
  String get promptLabTitle;

  /// No description provided for @promptLabDefaultSystemPrompt.
  ///
  /// In en, this message translates to:
  /// **'You are an expert software engineer. Explain concepts clearly.'**
  String get promptLabDefaultSystemPrompt;

  /// No description provided for @promptLabDefaultUserPrompt.
  ///
  /// In en, this message translates to:
  /// **'Explain {placeholder} with a concise example.'**
  String promptLabDefaultUserPrompt(String placeholder);

  /// No description provided for @promptLabDefaultVariable.
  ///
  /// In en, this message translates to:
  /// **'recursion in Dart'**
  String get promptLabDefaultVariable;

  /// No description provided for @promptLabOutputTokensMeasured.
  ///
  /// In en, this message translates to:
  /// **'{count} measured output tokens'**
  String promptLabOutputTokensMeasured(int count);

  /// No description provided for @promptLabOutputTokensEstimated.
  ///
  /// In en, this message translates to:
  /// **'{count} estimated output tokens'**
  String promptLabOutputTokensEstimated(int count);

  /// No description provided for @promptLabOutputTokensUnavailable.
  ///
  /// In en, this message translates to:
  /// **'output token count unavailable'**
  String get promptLabOutputTokensUnavailable;

  /// No description provided for @promptLabTokenRate.
  ///
  /// In en, this message translates to:
  /// **'{rate} tokens/sec'**
  String promptLabTokenRate(String rate);

  /// No description provided for @promptLabTokenRateEstimated.
  ///
  /// In en, this message translates to:
  /// **'{rate} tokens/sec (estimated token count)'**
  String promptLabTokenRateEstimated(String rate);

  /// No description provided for @promptLabTokenRateUnavailable.
  ///
  /// In en, this message translates to:
  /// **'token speed unavailable'**
  String get promptLabTokenRateUnavailable;

  /// No description provided for @promptLabResultModel.
  ///
  /// In en, this message translates to:
  /// **'Model: {model}'**
  String promptLabResultModel(String model);

  /// No description provided for @promptLabResultLatency.
  ///
  /// In en, this message translates to:
  /// **'Latency: {ms} ms'**
  String promptLabResultLatency(int ms);

  /// No description provided for @promptLabResultMetrics.
  ///
  /// In en, this message translates to:
  /// **'Metrics: {tokens} · {rate}'**
  String promptLabResultMetrics(String tokens, String rate);

  /// No description provided for @promptLabResultParameters.
  ///
  /// In en, this message translates to:
  /// **'Parameters applied: temperature {temperature}, top_p {topP}, top_k {topK}, max_tokens {maxTokens}'**
  String promptLabResultParameters(
    String temperature,
    String topP,
    String topK,
    String maxTokens,
  );

  /// No description provided for @promptLabExperimentFailed.
  ///
  /// In en, this message translates to:
  /// **'Experiment failed: {error}'**
  String promptLabExperimentFailed(String error);

  /// No description provided for @promptLabModelsLoadError.
  ///
  /// In en, this message translates to:
  /// **'Could not load models: {error}'**
  String promptLabModelsLoadError(String error);

  /// No description provided for @promptLabNoModel.
  ///
  /// In en, this message translates to:
  /// **'No runnable model'**
  String get promptLabNoModel;

  /// No description provided for @promptLabModelSection.
  ///
  /// In en, this message translates to:
  /// **'MODEL'**
  String get promptLabModelSection;

  /// No description provided for @promptLabSelectModel.
  ///
  /// In en, this message translates to:
  /// **'Select Model'**
  String get promptLabSelectModel;

  /// No description provided for @promptLabSystemPrompt.
  ///
  /// In en, this message translates to:
  /// **'System prompt'**
  String get promptLabSystemPrompt;

  /// No description provided for @promptLabUserPromptTemplate.
  ///
  /// In en, this message translates to:
  /// **'User prompt template'**
  String get promptLabUserPromptTemplate;

  /// No description provided for @promptLabUserPromptHelper.
  ///
  /// In en, this message translates to:
  /// **'Use {placeholder} to insert the variable below.'**
  String promptLabUserPromptHelper(String placeholder);

  /// No description provided for @promptLabVariableValue.
  ///
  /// In en, this message translates to:
  /// **'Variable value'**
  String get promptLabVariableValue;

  /// No description provided for @promptLabTemperatureHint.
  ///
  /// In en, this message translates to:
  /// **'Higher values increase creativity and variety.'**
  String get promptLabTemperatureHint;

  /// No description provided for @promptLabTopPHint.
  ///
  /// In en, this message translates to:
  /// **'Controls diversity via nucleus sampling.'**
  String get promptLabTopPHint;

  /// No description provided for @promptLabTopK.
  ///
  /// In en, this message translates to:
  /// **'Top K'**
  String get promptLabTopK;

  /// No description provided for @promptLabTopKHint.
  ///
  /// In en, this message translates to:
  /// **'Limits token selection to top K candidates.'**
  String get promptLabTopKHint;

  /// No description provided for @promptLabMaxTokens.
  ///
  /// In en, this message translates to:
  /// **'Max tokens'**
  String get promptLabMaxTokens;

  /// No description provided for @promptLabReset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get promptLabReset;

  /// No description provided for @promptLabRunning.
  ///
  /// In en, this message translates to:
  /// **'Running…'**
  String get promptLabRunning;

  /// No description provided for @promptLabRun.
  ///
  /// In en, this message translates to:
  /// **'Run experiment'**
  String get promptLabRun;

  /// No description provided for @promptLabOutput.
  ///
  /// In en, this message translates to:
  /// **'Experiment output'**
  String get promptLabOutput;

  /// No description provided for @diagnosticsTitle.
  ///
  /// In en, this message translates to:
  /// **'Diagnostics'**
  String get diagnosticsTitle;

  /// No description provided for @diagnosticsCopyTooltip.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get diagnosticsCopyTooltip;

  /// No description provided for @diagnosticsShareTooltip.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get diagnosticsShareTooltip;

  /// No description provided for @diagnosticsClearTooltip.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get diagnosticsClearTooltip;

  /// No description provided for @diagnosticsCopied.
  ///
  /// In en, this message translates to:
  /// **'Diagnostics copied'**
  String get diagnosticsCopied;

  /// No description provided for @diagnosticsShareSubject.
  ///
  /// In en, this message translates to:
  /// **'Blorple Diagnostics'**
  String get diagnosticsShareSubject;

  /// No description provided for @diagnosticsClearTitle.
  ///
  /// In en, this message translates to:
  /// **'Clear diagnostics?'**
  String get diagnosticsClearTitle;

  /// No description provided for @diagnosticsClearBody.
  ///
  /// In en, this message translates to:
  /// **'Remove all saved turn diagnostics from this device.'**
  String get diagnosticsClearBody;

  /// No description provided for @diagnosticsClearAction.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get diagnosticsClearAction;

  /// No description provided for @diagnosticsCleared.
  ///
  /// In en, this message translates to:
  /// **'Diagnostics cleared'**
  String get diagnosticsCleared;

  /// No description provided for @diagnosticsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No diagnostics yet'**
  String get diagnosticsEmpty;

  /// No description provided for @diagnosticsOutcomeCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get diagnosticsOutcomeCompleted;

  /// No description provided for @diagnosticsOutcomeCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get diagnosticsOutcomeCancelled;

  /// No description provided for @diagnosticsOutcomeThermalStop.
  ///
  /// In en, this message translates to:
  /// **'Thermal stop'**
  String get diagnosticsOutcomeThermalStop;

  /// No description provided for @diagnosticsOutcomeBudgetStop.
  ///
  /// In en, this message translates to:
  /// **'Reply limit'**
  String get diagnosticsOutcomeBudgetStop;

  /// No description provided for @diagnosticsOutcomeError.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get diagnosticsOutcomeError;

  /// No description provided for @diagnosticsContextWindow.
  ///
  /// In en, this message translates to:
  /// **'{tokens} ctx'**
  String diagnosticsContextWindow(int tokens);

  /// No description provided for @diagnosticsTtft.
  ///
  /// In en, this message translates to:
  /// **'TTFT {ms} ms'**
  String diagnosticsTtft(int ms);

  /// No description provided for @diagnosticsTokensPerSecond.
  ///
  /// In en, this message translates to:
  /// **'{rate} tok/s'**
  String diagnosticsTokensPerSecond(String rate);

  /// No description provided for @diagnosticsDurationSeconds.
  ///
  /// In en, this message translates to:
  /// **'{seconds} s'**
  String diagnosticsDurationSeconds(String seconds);

  /// No description provided for @diagnosticsTokensInOut.
  ///
  /// In en, this message translates to:
  /// **'{prompt} in / {completion} out'**
  String diagnosticsTokensInOut(String prompt, String completion);

  /// No description provided for @diagnosticsMessages.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 msg} other{{count} msgs}}'**
  String diagnosticsMessages(int count);

  /// No description provided for @diagnosticsTools.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 tool} other{{count} tools}}'**
  String diagnosticsTools(int count);

  /// No description provided for @diagnosticsTemplate.
  ///
  /// In en, this message translates to:
  /// **'Template {name}'**
  String diagnosticsTemplate(String name);

  /// No description provided for @diagnosticsThermal.
  ///
  /// In en, this message translates to:
  /// **'Thermal {state}'**
  String diagnosticsThermal(String state);

  /// No description provided for @diagnosticsCompacted.
  ///
  /// In en, this message translates to:
  /// **'Compacted'**
  String get diagnosticsCompacted;

  /// No description provided for @diagnosticsDropped.
  ///
  /// In en, this message translates to:
  /// **'Dropped'**
  String get diagnosticsDropped;

  /// No description provided for @diagnosticsCompactedCount.
  ///
  /// In en, this message translates to:
  /// **'Compacted {count}'**
  String diagnosticsCompactedCount(int count);

  /// No description provided for @diagnosticsDroppedCount.
  ///
  /// In en, this message translates to:
  /// **'Dropped {count}'**
  String diagnosticsDroppedCount(int count);

  /// No description provided for @diagnosticsCompactionDuration.
  ///
  /// In en, this message translates to:
  /// **'{label} · {ms} ms'**
  String diagnosticsCompactionDuration(String label, int ms);

  /// No description provided for @privacyNetworkTitle.
  ///
  /// In en, this message translates to:
  /// **'Privacy & Network Centre'**
  String get privacyNetworkTitle;

  /// No description provided for @privacyNetworkStrictActive.
  ///
  /// In en, this message translates to:
  /// **'Strict Offline Mode Active'**
  String get privacyNetworkStrictActive;

  /// No description provided for @privacyNetworkLocalFirst.
  ///
  /// In en, this message translates to:
  /// **'Local-First Inference Active'**
  String get privacyNetworkLocalFirst;

  /// No description provided for @privacyNetworkStrictMode.
  ///
  /// In en, this message translates to:
  /// **'Strict Offline Mode'**
  String get privacyNetworkStrictMode;

  /// No description provided for @privacyNetworkExternalSection.
  ///
  /// In en, this message translates to:
  /// **'External Connections & Services'**
  String get privacyNetworkExternalSection;

  /// No description provided for @privacyNetworkAutoUpdate.
  ///
  /// In en, this message translates to:
  /// **'Automatic GitHub Update Check'**
  String get privacyNetworkAutoUpdate;

  /// No description provided for @privacyNetworkAutoUpdateOffTitle.
  ///
  /// In en, this message translates to:
  /// **'Turn Off Automatic Updates?'**
  String get privacyNetworkAutoUpdateOffTitle;

  /// No description provided for @privacyNetworkAutoUpdateOffBody.
  ///
  /// In en, this message translates to:
  /// **'Blorple will stop automatically detecting new GitHub releases. You will need to check for updates manually.'**
  String get privacyNetworkAutoUpdateOffBody;

  /// No description provided for @privacyNetworkTurnOff.
  ///
  /// In en, this message translates to:
  /// **'Turn Off'**
  String get privacyNetworkTurnOff;

  /// No description provided for @privacyNetworkKeepOn.
  ///
  /// In en, this message translates to:
  /// **'Keep On'**
  String get privacyNetworkKeepOn;

  /// No description provided for @privacyNetworkHuggingFace.
  ///
  /// In en, this message translates to:
  /// **'Hugging Face Model Discovery'**
  String get privacyNetworkHuggingFace;

  /// No description provided for @privacyNetworkWebSearch.
  ///
  /// In en, this message translates to:
  /// **'Web Search'**
  String get privacyNetworkWebSearch;

  /// No description provided for @privacyNetworkGitHubSkills.
  ///
  /// In en, this message translates to:
  /// **'GitHub Skill Installation'**
  String get privacyNetworkGitHubSkills;

  /// No description provided for @privacyNetworkMlKit.
  ///
  /// In en, this message translates to:
  /// **'Google ML Kit'**
  String get privacyNetworkMlKit;

  /// No description provided for @privacyNetworkBundledFonts.
  ///
  /// In en, this message translates to:
  /// **'Bundled Local Fonts'**
  String get privacyNetworkBundledFonts;

  /// No description provided for @privacyNetworkOfflineOnly.
  ///
  /// In en, this message translates to:
  /// **'Offline Only'**
  String get privacyNetworkOfflineOnly;

  /// No description provided for @activityLogTitle.
  ///
  /// In en, this message translates to:
  /// **'Activity Audit Trail'**
  String get activityLogTitle;

  /// No description provided for @activityLogExportTooltip.
  ///
  /// In en, this message translates to:
  /// **'Export Logs'**
  String get activityLogExportTooltip;

  /// No description provided for @activityLogClearTooltip.
  ///
  /// In en, this message translates to:
  /// **'Clear Logs'**
  String get activityLogClearTooltip;

  /// No description provided for @activityLogExportTitle.
  ///
  /// In en, this message translates to:
  /// **'Export Activity Logs'**
  String get activityLogExportTitle;

  /// No description provided for @activityLogExportCsv.
  ///
  /// In en, this message translates to:
  /// **'CSV (Excel/Sheets)'**
  String get activityLogExportCsv;

  /// No description provided for @activityLogExportJson.
  ///
  /// In en, this message translates to:
  /// **'JSON (Raw Data)'**
  String get activityLogExportJson;

  /// No description provided for @activityLogExportCsvSubject.
  ///
  /// In en, this message translates to:
  /// **'Activity Logs (CSV)'**
  String get activityLogExportCsvSubject;

  /// No description provided for @activityLogExportJsonSubject.
  ///
  /// In en, this message translates to:
  /// **'Activity Logs (JSON)'**
  String get activityLogExportJsonSubject;

  /// No description provided for @activityLogExportText.
  ///
  /// In en, this message translates to:
  /// **'Blorple Activity Logs'**
  String get activityLogExportText;

  /// No description provided for @activityLogExportFailed.
  ///
  /// In en, this message translates to:
  /// **'Export failed: {error}'**
  String activityLogExportFailed(String error);

  /// No description provided for @activityLogSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search logs...'**
  String get activityLogSearchHint;

  /// No description provided for @activityLogFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get activityLogFilterAll;

  /// No description provided for @activityLogFilterChats.
  ///
  /// In en, this message translates to:
  /// **'Chats'**
  String get activityLogFilterChats;

  /// No description provided for @activityLogFilterPrompts.
  ///
  /// In en, this message translates to:
  /// **'Prompts'**
  String get activityLogFilterPrompts;

  /// No description provided for @activityLogFilterSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get activityLogFilterSystem;

  /// No description provided for @activityLogEmpty.
  ///
  /// In en, this message translates to:
  /// **'No activity logs yet'**
  String get activityLogEmpty;

  /// No description provided for @activityLogNoMatches.
  ///
  /// In en, this message translates to:
  /// **'No matching logs found'**
  String get activityLogNoMatches;

  /// No description provided for @activityLogUnknownAction.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get activityLogUnknownAction;

  /// No description provided for @activityLogCopied.
  ///
  /// In en, this message translates to:
  /// **'Log details copied to clipboard'**
  String get activityLogCopied;

  /// No description provided for @activityLogToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get activityLogToday;

  /// No description provided for @activityLogYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get activityLogYesterday;

  /// No description provided for @activityLogClearTitle.
  ///
  /// In en, this message translates to:
  /// **'Clear Audit Trail?'**
  String get activityLogClearTitle;

  /// No description provided for @activityLogClearBody.
  ///
  /// In en, this message translates to:
  /// **'This will permanently delete your entire activity history. This action cannot be undone.'**
  String get activityLogClearBody;

  /// No description provided for @activityLogClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get activityLogClear;

  /// No description provided for @toolPermissionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Connectors'**
  String get toolPermissionsTitle;

  /// No description provided for @toolPermissionsToolsTab.
  ///
  /// In en, this message translates to:
  /// **'Tools'**
  String get toolPermissionsToolsTab;

  /// No description provided for @toolPermissionsAppPermissionsTab.
  ///
  /// In en, this message translates to:
  /// **'App permissions'**
  String get toolPermissionsAppPermissionsTab;

  /// No description provided for @toolPermissionsContextSection.
  ///
  /// In en, this message translates to:
  /// **'Context & Device'**
  String get toolPermissionsContextSection;

  /// No description provided for @toolPermissionsProductivitySection.
  ///
  /// In en, this message translates to:
  /// **'Productivity & Knowledge'**
  String get toolPermissionsProductivitySection;

  /// No description provided for @toolPermissionsAgentsSection.
  ///
  /// In en, this message translates to:
  /// **'Agents & Automation'**
  String get toolPermissionsAgentsSection;

  /// No description provided for @toolPermissionsLinksSection.
  ///
  /// In en, this message translates to:
  /// **'Links & Local Network'**
  String get toolPermissionsLinksSection;

  /// No description provided for @toolPermissionsLocalFolder.
  ///
  /// In en, this message translates to:
  /// **'Local Folder / Knowledge Vault'**
  String get toolPermissionsLocalFolder;

  /// No description provided for @toolPermissionsLocalApi.
  ///
  /// In en, this message translates to:
  /// **'Local API / LAN Endpoints'**
  String get toolPermissionsLocalApi;

  /// No description provided for @toolPermissionsLoopbackOnly.
  ///
  /// In en, this message translates to:
  /// **'Loopback only · blocked by Strict Offline'**
  String get toolPermissionsLoopbackOnly;

  /// No description provided for @toolPermissionsLanBadge.
  ///
  /// In en, this message translates to:
  /// **'LAN'**
  String get toolPermissionsLanBadge;

  /// No description provided for @toolPermissionsRuntimeTitle.
  ///
  /// In en, this message translates to:
  /// **'Always-On Date, Time & Telemetry'**
  String get toolPermissionsRuntimeTitle;

  /// No description provided for @toolPermissionsRuntimePreview.
  ///
  /// In en, this message translates to:
  /// **'{date} · {time} · {battery}% battery · {thermal}'**
  String toolPermissionsRuntimePreview(
    String date,
    String time,
    String battery,
    String thermal,
  );

  /// No description provided for @toolPermissionsBadgeBlocked.
  ///
  /// In en, this message translates to:
  /// **'Blocked'**
  String get toolPermissionsBadgeBlocked;

  /// No description provided for @toolPermissionsBadgeOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get toolPermissionsBadgeOffline;

  /// No description provided for @toolPermissionsBadgeLan.
  ///
  /// In en, this message translates to:
  /// **'LAN'**
  String get toolPermissionsBadgeLan;

  /// No description provided for @toolPermissionsBadgeApp.
  ///
  /// In en, this message translates to:
  /// **'App'**
  String get toolPermissionsBadgeApp;

  /// No description provided for @toolPermissionsBadgeInternet.
  ///
  /// In en, this message translates to:
  /// **'Internet'**
  String get toolPermissionsBadgeInternet;

  /// No description provided for @toolPermissionsPersonasCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 persona} other{{count} personas}}'**
  String toolPermissionsPersonasCount(int count);

  /// No description provided for @toolPermissionsAppBanner.
  ///
  /// In en, this message translates to:
  /// **'Blorple detects your phone\'s real default apps. Tap any app to configure read/write capabilities, grant OS permissions, or unlock Android Restricted Settings.'**
  String get toolPermissionsAppBanner;

  /// No description provided for @toolPermissionsDefaultApp.
  ///
  /// In en, this message translates to:
  /// **'Default app'**
  String get toolPermissionsDefaultApp;

  /// No description provided for @toolPermissionsNoAppFound.
  ///
  /// In en, this message translates to:
  /// **'No app found for {app}'**
  String toolPermissionsNoAppFound(String app);

  /// No description provided for @appearanceThemesTitle.
  ///
  /// In en, this message translates to:
  /// **'Appearance & Themes'**
  String get appearanceThemesTitle;

  /// No description provided for @appearancePreviewUser.
  ///
  /// In en, this message translates to:
  /// **'Hey! How does the new design look?'**
  String get appearancePreviewUser;

  /// No description provided for @appearancePreviewAssistant.
  ///
  /// In en, this message translates to:
  /// **'Clean Liquid Glass with instant live preview.'**
  String get appearancePreviewAssistant;

  /// No description provided for @appearanceThemeSection.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get appearanceThemeSection;

  /// No description provided for @appearanceUserBubbleColor.
  ///
  /// In en, this message translates to:
  /// **'User Bubble Color'**
  String get appearanceUserBubbleColor;

  /// No description provided for @appearanceReset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get appearanceReset;

  /// No description provided for @appearanceTypographyLayout.
  ///
  /// In en, this message translates to:
  /// **'Typography & Layout'**
  String get appearanceTypographyLayout;

  /// No description provided for @appearanceBehavior.
  ///
  /// In en, this message translates to:
  /// **'Behavior'**
  String get appearanceBehavior;

  /// No description provided for @appearanceFontSize.
  ///
  /// In en, this message translates to:
  /// **'Font Size'**
  String get appearanceFontSize;

  /// No description provided for @appearanceBubbleRadius.
  ///
  /// In en, this message translates to:
  /// **'Bubble Radius'**
  String get appearanceBubbleRadius;

  /// No description provided for @appearancePadding.
  ///
  /// In en, this message translates to:
  /// **'Padding'**
  String get appearancePadding;

  /// No description provided for @appearanceHapticFeedback.
  ///
  /// In en, this message translates to:
  /// **'Haptic Feedback'**
  String get appearanceHapticFeedback;

  /// No description provided for @appearanceShowAvatars.
  ///
  /// In en, this message translates to:
  /// **'Show Avatars'**
  String get appearanceShowAvatars;

  /// No description provided for @appearanceAnimatedIcons.
  ///
  /// In en, this message translates to:
  /// **'Animated icons'**
  String get appearanceAnimatedIcons;

  /// No description provided for @appearanceAsciiAnimations.
  ///
  /// In en, this message translates to:
  /// **'ASCII animations'**
  String get appearanceAsciiAnimations;

  /// No description provided for @appearanceThemeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get appearanceThemeLight;

  /// No description provided for @appearanceThemeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get appearanceThemeDark;

  /// No description provided for @appearanceThemeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get appearanceThemeSystem;

  /// No description provided for @appearanceThemeSemantics.
  ///
  /// In en, this message translates to:
  /// **'{theme} theme'**
  String appearanceThemeSemantics(String theme);

  /// No description provided for @appearancePresetSemantics.
  ///
  /// In en, this message translates to:
  /// **'{name} preset'**
  String appearancePresetSemantics(String name);

  /// No description provided for @benchmarkTitle.
  ///
  /// In en, this message translates to:
  /// **'Performance Benchmark'**
  String get benchmarkTitle;

  /// No description provided for @benchmarkShareTooltip.
  ///
  /// In en, this message translates to:
  /// **'Share Benchmark Result'**
  String get benchmarkShareTooltip;

  /// No description provided for @benchmarkShareText.
  ///
  /// In en, this message translates to:
  /// **'Blorple On-Device Benchmark\nModel: {model}\nBackend: {backend}\nDecode speed: {tps} tok/s\nTime to first token: {ttft} ms\nTokens: {tokens} in {seconds}s\nArchitecture: {arch}{thermal}'**
  String benchmarkShareText(
    String model,
    String backend,
    String tps,
    int ttft,
    int tokens,
    String seconds,
    String arch,
    String thermal,
  );

  /// No description provided for @benchmarkShareThermalSuffix.
  ///
  /// In en, this message translates to:
  /// **' · Thermal: {state}'**
  String benchmarkShareThermalSuffix(String state);

  /// No description provided for @benchmarkShareSubject.
  ///
  /// In en, this message translates to:
  /// **'Blorple Benchmark · {model}'**
  String benchmarkShareSubject(String model);

  /// No description provided for @benchmarkClearHistoryTooltip.
  ///
  /// In en, this message translates to:
  /// **'Clear History'**
  String get benchmarkClearHistoryTooltip;

  /// No description provided for @benchmarkClearHistoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Clear Benchmark History?'**
  String get benchmarkClearHistoryTitle;

  /// No description provided for @benchmarkClearHistoryBody.
  ///
  /// In en, this message translates to:
  /// **'This will delete all past local performance logs.'**
  String get benchmarkClearHistoryBody;

  /// No description provided for @benchmarkClearAction.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get benchmarkClearAction;

  /// No description provided for @benchmarkTargetModel.
  ///
  /// In en, this message translates to:
  /// **'Benchmark Target Model'**
  String get benchmarkTargetModel;

  /// No description provided for @benchmarkNoModels.
  ///
  /// In en, this message translates to:
  /// **'No models downloaded or connected. Go to the Catalog to download a model or start Ollama to perform a benchmark.'**
  String get benchmarkNoModels;

  /// No description provided for @benchmarkRuntimeNote.
  ///
  /// In en, this message translates to:
  /// **'Runtime: {backend}. Network behavior follows the configured endpoint and Strict Offline policy.'**
  String benchmarkRuntimeNote(String backend);

  /// No description provided for @benchmarkModelsLoadError.
  ///
  /// In en, this message translates to:
  /// **'Error loading models: {error}'**
  String benchmarkModelsLoadError(String error);

  /// No description provided for @benchmarkScenario.
  ///
  /// In en, this message translates to:
  /// **'Benchmark Scenario'**
  String get benchmarkScenario;

  /// No description provided for @benchmarkQuickTest.
  ///
  /// In en, this message translates to:
  /// **'Quick Test'**
  String get benchmarkQuickTest;

  /// No description provided for @benchmarkComplexReasoning.
  ///
  /// In en, this message translates to:
  /// **'Complex Reasoning'**
  String get benchmarkComplexReasoning;

  /// No description provided for @benchmarkCustomPrompt.
  ///
  /// In en, this message translates to:
  /// **'Custom Prompt'**
  String get benchmarkCustomPrompt;

  /// No description provided for @benchmarkCustomPromptHint.
  ///
  /// In en, this message translates to:
  /// **'Enter custom test prompt...'**
  String get benchmarkCustomPromptHint;

  /// No description provided for @benchmarkDefaultCustomPrompt.
  ///
  /// In en, this message translates to:
  /// **'Briefly write a three-word motto for an AI program.'**
  String get benchmarkDefaultCustomPrompt;

  /// No description provided for @benchmarkStart.
  ///
  /// In en, this message translates to:
  /// **'Start Performance Test'**
  String get benchmarkStart;

  /// No description provided for @benchmarkSelectModelFirst.
  ///
  /// In en, this message translates to:
  /// **'Please select or download a model first.'**
  String get benchmarkSelectModelFirst;

  /// No description provided for @benchmarkStatusConnecting.
  ///
  /// In en, this message translates to:
  /// **'Connecting to model...'**
  String get benchmarkStatusConnecting;

  /// No description provided for @benchmarkStatusRunningPrompt.
  ///
  /// In en, this message translates to:
  /// **'Running test prompt (measuring TTFT)...'**
  String get benchmarkStatusRunningPrompt;

  /// No description provided for @benchmarkStatusGenerating.
  ///
  /// In en, this message translates to:
  /// **'Generating tokens...'**
  String get benchmarkStatusGenerating;

  /// No description provided for @benchmarkStatusCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed!'**
  String get benchmarkStatusCompleted;

  /// No description provided for @benchmarkStatusError.
  ///
  /// In en, this message translates to:
  /// **'Error: {error}'**
  String benchmarkStatusError(String error);

  /// No description provided for @benchmarkLiveSpeed.
  ///
  /// In en, this message translates to:
  /// **'Live Speed'**
  String get benchmarkLiveSpeed;

  /// No description provided for @benchmarkApproxLiveTokens.
  ///
  /// In en, this message translates to:
  /// **'Approx. live tokens'**
  String get benchmarkApproxLiveTokens;

  /// No description provided for @benchmarkElapsedTime.
  ///
  /// In en, this message translates to:
  /// **'Elapsed Time'**
  String get benchmarkElapsedTime;

  /// No description provided for @benchmarkTpsValue.
  ///
  /// In en, this message translates to:
  /// **'{rate} t/s'**
  String benchmarkTpsValue(String rate);

  /// No description provided for @benchmarkApproxTokens.
  ///
  /// In en, this message translates to:
  /// **'~{count} tokens'**
  String benchmarkApproxTokens(int count);

  /// No description provided for @benchmarkElapsedSeconds.
  ///
  /// In en, this message translates to:
  /// **'{seconds}s'**
  String benchmarkElapsedSeconds(String seconds);

  /// No description provided for @benchmarkLatestResults.
  ///
  /// In en, this message translates to:
  /// **'Latest Results'**
  String get benchmarkLatestResults;

  /// No description provided for @benchmarkGenerationSpeed.
  ///
  /// In en, this message translates to:
  /// **'Generation Speed'**
  String get benchmarkGenerationSpeed;

  /// No description provided for @benchmarkTimeToFirstToken.
  ///
  /// In en, this message translates to:
  /// **'Time to 1st Token'**
  String get benchmarkTimeToFirstToken;

  /// No description provided for @benchmarkEstimatedOutput.
  ///
  /// In en, this message translates to:
  /// **'Estimated output size'**
  String get benchmarkEstimatedOutput;

  /// No description provided for @benchmarkMeasuredOutput.
  ///
  /// In en, this message translates to:
  /// **'Measured output size'**
  String get benchmarkMeasuredOutput;

  /// No description provided for @benchmarkTotalDuration.
  ///
  /// In en, this message translates to:
  /// **'Total Duration'**
  String get benchmarkTotalDuration;

  /// No description provided for @benchmarkTokenCount.
  ///
  /// In en, this message translates to:
  /// **'{count} tokens'**
  String benchmarkTokenCount(int count);

  /// No description provided for @benchmarkCopyReport.
  ///
  /// In en, this message translates to:
  /// **'Copy compatibility report'**
  String get benchmarkCopyReport;

  /// No description provided for @benchmarkCopyReportNote.
  ///
  /// In en, this message translates to:
  /// **'Copies hardware facts and these speed figures to the clipboard. No prompts or outputs are included and nothing is uploaded; paste it into a GitHub report if you choose.'**
  String get benchmarkCopyReportNote;

  /// No description provided for @benchmarkReportCopied.
  ///
  /// In en, this message translates to:
  /// **'Report copied. Nothing was uploaded; paste it into a GitHub compatibility report if you want to share it.'**
  String get benchmarkReportCopied;

  /// No description provided for @benchmarkReportFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not build the report: {error}'**
  String benchmarkReportFailed(String error);

  /// No description provided for @benchmarkHistoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Benchmark History'**
  String get benchmarkHistoryTitle;

  /// No description provided for @benchmarkNoPastRuns.
  ///
  /// In en, this message translates to:
  /// **'No past runs'**
  String get benchmarkNoPastRuns;

  /// No description provided for @benchmarkHistorySummary.
  ///
  /// In en, this message translates to:
  /// **'{tps} t/s • {ttft}ms TTFT'**
  String benchmarkHistorySummary(String tps, int ttft);

  /// No description provided for @benchmarkHistoryModel.
  ///
  /// In en, this message translates to:
  /// **'Model: {model} ({promptType})'**
  String benchmarkHistoryModel(String model, String promptType);

  /// No description provided for @benchmarkHistoryDate.
  ///
  /// In en, this message translates to:
  /// **'Date: {date}'**
  String benchmarkHistoryDate(String date);

  /// No description provided for @benchmarkHistoryBackendDevice.
  ///
  /// In en, this message translates to:
  /// **'Backend: {backend} · Device: {device}{thermal}'**
  String benchmarkHistoryBackendDevice(
    String backend,
    String device,
    String thermal,
  );

  /// No description provided for @benchmarkHistoryThermalSuffix.
  ///
  /// In en, this message translates to:
  /// **' · Thermal: {state}'**
  String benchmarkHistoryThermalSuffix(String state);

  /// No description provided for @benchmarkTokenCountEstimated.
  ///
  /// In en, this message translates to:
  /// **'Token count is estimated.'**
  String get benchmarkTokenCountEstimated;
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
        'zh',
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
    'that was used.',
  );
}
