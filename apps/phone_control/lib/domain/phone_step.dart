import 'phone_action.dart';
import 'phone_screen.dart';

/// Something a task did that is the same every time, so that it can be done
/// again without a model.
class PhoneStep {
  const PhoneStep(
    this.action, {
    this.say = '',
    this.app = '',
    this.role = '',
    this.title = '',
  });

  /// [action] as a step, or null when it could mean something else next time:
  /// an item of a list, a switch, or words the model made up.
  static PhoneStep? of(
    PhoneAction action,
    PhoneScreen screen, {
    required String task,
    required String say,
  }) {
    // The history keeps this, and never a card number.
    if (hasCardNumber('$say ${action.text} ${action.search}')) return null;
    bool given(String text) => task.toLowerCase().contains(text.toLowerCase());
    if (action.type == PhoneActionType.open) {
      return given(action.search) ? PhoneStep(action, say: say) : null;
    }
    final element = screen.element(action.element);
    if (element == null || element.title.isEmpty) return null;
    if (element.listed || element.checked != null) return null;
    final fits = action.type == PhoneActionType.tap ||
        action.type == PhoneActionType.type && given(action.text);
    if (!fits) return null;
    final step = PhoneStep(
      action,
      say: say,
      app: screen.package,
      role: element.role,
      title: element.isField ? element.field : element.title,
    );
    return step.on(screen) == null ? null : step;
  }

  /// Its number is that of another screen; see [on].
  final PhoneAction action;

  /// What the user was told.
  final String say;
  final String app;
  final String role;
  final String title;

  /// The same action on [screen], or null when its control is not there, or
  /// is there twice.
  PhoneAction? on(PhoneScreen screen) {
    if (screen.package != app) return null;
    final same = [
      for (final e in screen.elements)
        if (e.enabled &&
            !e.listed &&
            e.role == role &&
            (e.isField ? e.field : e.title) == title)
          e.index,
    ];
    return same.length == 1
        ? PhoneAction(
            action.type,
            element: same.single,
            text: action.text,
            enter: action.enter,
          )
        : null;
  }

  /// Whether [screen] is already where this step leads: a tab that is open.
  bool isDoneOn(PhoneScreen screen) =>
      action.type == PhoneActionType.tap &&
      screen.package == app &&
      screen.elements.any((e) => e.selected && e.title == title);

  Map<String, Object?> toJson() => {
        'do': action.type.name,
        if (action.text.isNotEmpty) 'text': action.text,
        if (action.search.isNotEmpty) 'search': action.search,
        if (action.enter) 'enter': true,
        if (say.isNotEmpty) 'say': say,
        if (app.isNotEmpty) ...{'app': app, 'role': role, 'title': title},
      };

  factory PhoneStep.fromJson(Map<String, Object?> json) => PhoneStep(
        PhoneAction(
          PhoneActionType.values.byName(json['do']! as String),
          text: json['text'] as String? ?? '',
          search: json['search'] as String? ?? '',
          enter: json['enter'] == true,
        ),
        say: json['say'] as String? ?? '',
        app: json['app'] as String? ?? '',
        role: json['role'] as String? ?? '',
        title: json['title'] as String? ?? '',
      );
}
