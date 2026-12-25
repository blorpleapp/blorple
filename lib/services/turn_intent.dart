/// Decides, before a reply is generated, what the turn actually needs.
///
/// Small on-device models call a tool whenever one is offered and think for
/// as long as they are allowed to. Instead of hoping the prompt holds them
/// back, the app only offers the tools a message asks for, skips document and
/// memory lookups for small talk, and lets the model reason only when the
/// request calls for it.
library;

import 'inference_service.dart';

class TurnIntent {
  const TurnIntent({
    required this.chitChat,
    required this.needsReasoning,
    required this.tools,
    required this.wantsDocuments,
    required this.wantsWeb,
    this.forcedTool,
  });

  /// Greetings, thanks and other small talk: no tools, no lookups, no
  /// thinking.
  final bool chitChat;

  /// Maths, code, analysis or a long request that benefits from reasoning.
  final bool needsReasoning;

  /// Tool ids the message points at.
  final Set<String> tools;

  /// The message refers to the user's own documents or files.
  final bool wantsDocuments;

  /// The message asks for something current or factual that a web search
  /// would help with.
  final bool wantsWeb;

  /// A tool the request unambiguously needs (an arithmetic expression, a
  /// timer, an alarm). Small models often answer these from memory and get
  /// them wrong, so the first step must call this tool.
  final String? forcedTool;
}

class TurnIntentClassifier {
  const TurnIntentClassifier();

  static final RegExp _chitChat = RegExp(
    r"^\s*(hi|hii+|hello+|hey+|yo|hola|namaste|good\s+(morning|afternoon|evening|night)|"
    r"how\s+are\s+you|how'?s\s+it\s+going|what'?s\s+up|sup|thanks?|thank\s+you|thx|ty|"
    r"ok(ay)?|cool|nice|great|awesome|got\s+it|sure|bye|goodbye|see\s+you|good\s+job|"
    r"lol|haha+|who\s+are\s+you|what'?s\s+your\s+name|what\s+can\s+you\s+do)"
    r"[\s!.?,:;)(*\-]*(there|buddy|friend|bro|man|pocket\s*llm|again|so\s+much|a\s+lot)?[\s!.?,:;)(*\-]*$",
    caseSensitive: false,
  );

  static final RegExp _reasoning = RegExp(
    r'\b(why|how\s+(does|do|would|can|to)|explain|prove|proof|solve|derive|'
    r'step[\s-]+by[\s-]+step|compare|comparison|analy[sz]e|analysis|debug|'
    r'refactor|algorithm|optimi[sz]e|plan|strategy|reason|equation|integral|'
    r'derivative|probability|puzzle|riddle|logic|trade-?offs?|pros\s+and\s+cons|'
    r'difference\s+between|write\s+(a|an|the)\s+(function|program|script|class|essay|report))\b',
    caseSensitive: false,
  );

  static final RegExp _code = RegExp(
      r'```|\b(def|class|function|import|SELECT|const|var|let)\b|[{};]\s*$',
      multiLine: true);

  static final RegExp _thisDevice =
      RegExp(r'\b(my|this) (phone|device|battery)\b', caseSensitive: false);

  static final Map<String, RegExp> _toolPatterns = {
    'calculator': RegExp(
      r'\d\s*[-+*/x×÷^%]\s*\d|\b(calculate|calculation|compute|sum of|square root|sqrt|percent(age)? of|how much is|what is \d)\b',
      caseSensitive: false,
    ),
    'system_info': RegExp(
      r'\b(my (phone|device)|device (info|spec)|ram|storage|cpu|processor|battery|android version|specs?)\b',
      caseSensitive: false,
    ),
    'device_telemetry': RegExp(
      r'\b(battery|temperature|thermal|ram|memory usage|storage|network|wi-?fi|signal)\b',
      caseSensitive: false,
    ),
    // This tool only writes a note, so a question about notes must not offer it.
    'notes': RegExp(
      r'\b(jot|write (this|it|that) down|save (this|that)|note (this|that|it|down)|'
      r'(make|create|write|start|take|new)\s+(\w+\s+){0,3}notes?|'
      r'(add|save|put|keep)\b[^.?!\n]{0,80}\bnotes?)\b|^\s*note\s*:',
      caseSensitive: false,
    ),
    'reminders': RegExp(r'\b(remind|reminder|notify me|alert me)\b',
        caseSensitive: false),
    'clipboard': RegExp(r'\b(copy|clipboard)\b', caseSensitive: false),
    'read_clipboard':
        RegExp(r'\b(clipboard|what i copied|paste)\b', caseSensitive: false),
    'draft_email': RegExp(r'\b(e-?mail|mail to)\b', caseSensitive: false),
    'open_url': RegExp(
        r'\b(open|visit|go to)\b.*\b(https?://|www\.|\.com|website|link|url)',
        caseSensitive: false),
    'list_calendar_events': RegExp(
      r'\b(calendar|schedule|agenda|meetings?|events?|appointments?|what.*(today|tomorrow|this week))\b',
      caseSensitive: false,
    ),
    'create_calendar_event': RegExp(
      r'\b(calendar|schedule|add (an? )?(event|meeting|appointment)|set up a meeting|'
      // "Book a dentist appointment", not "a book about the sea".
      r'book (it|this|me|us|in)|book ((an?|the|my) )?(\w+ )?'
      r'(appointment|call|dentist|doctor|event|meeting|room|session|slot|table|time|visit))\b',
      caseSensitive: false,
    ),
    'create_automation': RegExp(
      r'\b(automat\w*|monitor|keep (an )?eye on|watch (this|that|the|my|for)|'
      r'(tell|notify|alert) me (when|if)|every (day|morning|week|hour|\d+ ?h(ours?)?))\b',
      caseSensitive: false,
    ),
    'create_project': RegExp(
      r'\b(create|new|start|set ?up|make)\b.{0,30}\bproject\b',
      caseSensitive: false,
    ),
    'search_contacts': RegExp(
      r"\b(contacts?|phone number|number of|'s number|email address of|call\b)",
      caseSensitive: false,
    ),
    'draft_sms': RegExp(
        r'\b(sms|text message|text (him|her|them|mom|dad)|message (him|her|them))\b',
        caseSensitive: false),
    'send_sms': RegExp(r'\b(send (an? )?(sms|text))\b', caseSensitive: false),
    'read_sms': RegExp(
        r'\b(my (sms|texts|messages)|read (my )?(sms|texts|messages)|inbox)\b',
        caseSensitive: false),
    'set_timer': RegExp(r'\b(timer|countdown)\b', caseSensitive: false),
    'set_alarm': RegExp(r'\b(alarm|wake me)\b', caseSensitive: false),
    'search_maps': RegExp(
        r'\b(map|maps|directions|navigate|near me|nearby|route to|where is)\b',
        caseSensitive: false),
    'dial_number': RegExp(r'\b(call|dial|ring)\b', caseSensitive: false),
    'open_app': RegExp(
        r'\b(open|launch)\s+(up\s+)?(the\s+)?[\w ]{2,30}|'
        r'\bplay\b.+\b(on|in)\s+\w+',
        caseSensitive: false),
    'local_rag_search': RegExp(
      r'\b(my (documents?|files?|pdfs?|notes)|the (document|pdf|file)|knowledge base|in the (doc|pdf|file))\b',
      caseSensitive: false,
    ),
    'handoff_persona': RegExp(
        r'\b(delegate|hand ?off|ask the .* (persona|assistant))\b',
        caseSensitive: false),
    'wikipedia_search': RegExp(r'\b(wikipedia|wiki)\b', caseSensitive: false),
    'arxiv_search': RegExp(r'\b(arxiv|papers?|preprints?|research on)\b',
        caseSensitive: false),
    'fetch_url': RegExp(
        r'https?://\S+|\b(read|summari[sz]e|open) (this|that|the) (page|link|article|url)\b',
        caseSensitive: false),
  };

  static final RegExp _web = RegExp(
    r'\b(latest|news|today|tonight|this (week|month|year)|current(ly)?|right now|'
    r'recent(ly)?|update|price|cost|stock|weather|forecast|score|result|released?|'
    r'launch(ed)?|who (is|was|won)|when (is|was|did)|where (is|can)|search|look up|'
    r'google|find (out|info)|20[2-3]\d|version)\b',
    caseSensitive: false,
  );

  static final RegExp _affirmation = RegExp(
    r'^\s*(yes|yeah|yep|sure|ok(ay)?|go ahead|do it|please do|proceed|confirm(ed)?|sounds good)\b',
    caseSensitive: false,
  );

  static final RegExp _arithmetic = RegExp(
    r'\d[\d,.]*\s*([-+*/×÷^]|\bx\b|\btimes\b|\bdivided by\b|\bplus\b|\bminus\b)\s*\(?\d',
    caseSensitive: false,
  );
  static final RegExp _timerRequest = RegExp(
    r'\b(set|start)\b.*\btimer\b|\btimer for\b',
    caseSensitive: false,
  );
  static final RegExp _alarmRequest = RegExp(
    r'\b(set|create|add)\b.*\balarm\b|\bwake me (up )?at\b',
    caseSensitive: false,
  );

  // A plain request to make one, not a question about how.
  static final RegExp _automationRequest = RegExp(
    r'\b(set ?up|create|make|add|schedule|start)\b.{0,30}\bautomation\b',
    caseSensitive: false,
  );
  static final RegExp _projectRequest = RegExp(
    r'\b(set ?up|create|make|add|start)\s+(me\s+)?((a|an)\s+)?(new\s+)?project\b'
    r'(?!\s+(plan|proposal|folder|structure|idea))',
    caseSensitive: false,
  );

  /// "Open YouTube and play…", "play jazz on Spotify": a short name, then the
  /// end or what to do there. Not "open a file" or "open the window".
  static final RegExp _openAppRequest = RegExp(
    r'^\s*((hey|please|pls|can you|could you|would you)\W+)*'
    r'((open|launch)\s+(up\s+)?(?!(an?|my|your|this|that|the|it|up|source|https?|www)\b)'
    r'[\w.&+\-]+(\s+(?!and\b|to\b|for\b)[\w.&+\-]+)?(\s+app)?\s*([.!?]|$|,|\b(and|to|for)\b)|'
    r'play\s+.{2,80}\s(on|in)\s+(?!(an?|my|the|this|that)\b)\w+(\s\w+)?\s*[.!?]?\s*$)',
    caseSensitive: false,
  );
  static final RegExp _moreThanOpening = RegExp(
    r'\b(and|to|for|then)\b|,|^\s*((please|pls|can you|could you)\W+)*play\b',
    caseSensitive: false,
  );
  static final RegExp _howQuestion = RegExp(
    r'^\s*(how|what|why|where|when|which|is|are|does|do i)\b',
    caseSensitive: false,
  );

  static final RegExp _automationWord =
      RegExp(r'\bautomat', caseSensitive: false);

  static final RegExp _aboutToday = RegExp(
    r'\b(now|today|tonight|tomorrow|yesterday|current(ly)?|date|days?|weeks?|'
    r'months?|years?|ago|until|left|next|upcoming|overdue|due|old|time is it)\b',
    caseSensitive: false,
  );

  static final RegExp _nonLatin = RegExp(r'[^\x00-\x7FÀ-ɏ]');

  /// Classifies [message]. When it is a short "yes, do it" reply,
  /// [previousUserMessage] supplies the request it confirms.
  /// Whether answering [message] can depend on today's date or the time. A
  /// small model that is given the clock answers "When does it run?" with it,
  /// even when the document has the answer.
  static bool dependsOnToday(String message) =>
      _aboutToday.hasMatch(message) || _nonLatin.hasMatch(message);

  /// The message asks to open an app and nothing else.
  static bool onlyOpensAnApp(String message) =>
      _openAppRequest.hasMatch(message) && !_moreThanOpening.hasMatch(message);

  TurnIntent classify(String message, {String? previousUserMessage}) {
    final text = message.trim();
    var source = text;
    if (_affirmation.hasMatch(text) &&
        text.split(RegExp(r'\s+')).length <= 6 &&
        previousUserMessage != null) {
      source = '$previousUserMessage\n$text';
    }

    // Scripts the patterns do not cover: do not hide anything.
    if (_nonLatin.allMatches(text).length > text.length / 3) {
      return TurnIntent(
        chitChat: false,
        needsReasoning: text.length > 160,
        tools: _toolPatterns.keys.toSet(),
        wantsDocuments: true,
        wantsWeb: true,
      );
    }

    final chitChat = source == text && _chitChat.hasMatch(text);
    if (chitChat) {
      return const TurnIntent(
        chitChat: true,
        needsReasoning: false,
        tools: {},
        wantsDocuments: false,
        wantsWeb: false,
      );
    }

    final tools = <String>{
      for (final entry in _toolPatterns.entries)
        if (entry.value.hasMatch(source)) entry.key,
    };
    // "According to my document, which Android version…" asks the document, not
    // the phone.
    if (tools.contains('local_rag_search') && !_thisDevice.hasMatch(source)) {
      tools.removeAll(const {'system_info', 'device_telemetry'});
    }
    // "When does the pump run every morning?" asks something. It does not ask
    // for an automation.
    if (_howQuestion.hasMatch(source) && !_automationWord.hasMatch(source)) {
      tools.remove('create_automation');
    }
    final wantsWeb = _web.hasMatch(source) ||
        (source.contains('?') && source.split(RegExp(r'\s+')).length >= 4);
    String? forcedTool;
    if (_timerRequest.hasMatch(text)) {
      forcedTool = 'set_timer';
    } else if (_alarmRequest.hasMatch(text)) {
      forcedTool = 'set_alarm';
    } else if (_arithmetic.hasMatch(text) && text.length <= 160) {
      forcedTool = 'calculator';
    } else if (!_howQuestion.hasMatch(text) && !_code.hasMatch(text)) {
      if (_automationRequest.hasMatch(text)) {
        forcedTool = 'create_automation';
      } else if (_projectRequest.hasMatch(text)) {
        forcedTool = 'create_project';
      } else if (text.length <= 160 && _openAppRequest.hasMatch(text)) {
        forcedTool = 'open_app';
      }
    }
    if (forcedTool != null) tools.add(forcedTool);
    return TurnIntent(
      forcedTool: forcedTool,
      chitChat: false,
      needsReasoning: _reasoning.hasMatch(source) ||
          _code.hasMatch(source) ||
          source.length > 220,
      tools: tools,
      wantsDocuments: tools.contains('local_rag_search') ||
          source.split(RegExp(r'\s+')).length >= 3,
      wantsWeb: wantsWeb,
    );
  }
}

/// [messages] without earlier turns that asked the same as the last one.
///
/// Someone who asks again with their documents switched on wants the documents
/// read. A small model copies its earlier answer instead, and the copy then
/// carries a source.
List<ChatRequestMessage> withoutEarlierAsks(List<ChatRequestMessage> messages) {
  String key(ChatRequestMessage message) =>
      message.content.trim().toLowerCase();
  final last = messages.lastIndexWhere((message) => message.role == 'user');
  if (last < 0) return messages;
  final asked = key(messages[last]);
  final kept = <ChatRequestMessage>[];
  var dropping = false;
  for (final (index, message) in messages.indexed) {
    if (message.role == 'user') {
      dropping = index != last && key(message) == asked;
    }
    if (!dropping) kept.add(message);
  }
  return kept;
}
