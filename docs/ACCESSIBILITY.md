# Accessibility

What is checked automatically, what is not, and how to add to it.

## Checked by tests (`test/accessibility/`)

Flutter's own guidelines run on shared components and key widgets, in light and dark themes, at normal and 150% text size, on a 360 x 640 screen:

- **Tap target size** (Android guideline, 48 x 48 dp).
- **Labelled tap targets**: every tappable thing has a name a screen reader can say.
- **Text contrast** (WCAG 4.5:1 for normal text).

**Whole screens** run through the same checks, opened through the app's own router on a 400 x 860 screen: chat, Code, the model store, Knowledge Base, Image Studio, the translator, automations, and every settings page. `accessibility_screens_test.dart` checks size, names and that nothing overflows; `accessibility_contrast_test.dart` checks the colours in the light and dark theme. To add a new screen, add its route to `accessibilityRoutes` in `accessibility_harness.dart`.

Shared components covered today: status banners, the empty state, source chips and their sheet's trigger, the model picker, and the tool-permission dialog. Other tests also run widgets at large text scale on a small screen to catch overflow (tool confirmation, model prerequisite dialog, chat top bar, first-model setup page, notes screen).

To cover a new widget, add it to `_surfaces` in `test/accessibility/accessibility_guidelines_test.dart`.

## Built in

- `TapTarget` gives a control that looks smaller a touch area of 48 x 48 dp without changing its look. The app bar, switches, segmented controls, buttons and sliders use it. The actions under a reply sit closer together, at 32 x 48 dp, and get the full 48 x 48 dp when a screen reader is on.
- Sliders and number steppers are one control for a screen reader: it reads the value, and a swipe up or down changes it.
- The guided tour hides the screen behind it from a screen reader, so only the current step is read.
- The thermal notice and other banners are announced as live regions (`AppBanner(liveRegion: true)`).
- Animated icons respect Android's "remove animations" setting and the in-app "Animated icons" switch.
- Source chips have a spoken label ("Source 1: report.pdf, p. 3. Opens the passage.").
- Colours come from the Material 3 theme, so the high-contrast and dynamic-colour themes follow the system.

## Not checked

- **No TalkBack session has been run on a device.** The tests prove labels and sizes exist, not that the reading order and wording make sense when spoken. A person using TalkBack should walk through chat, model download, settings and voice mode before this is claimed as accessible.
- The screen checks see a screen as it opens. What appears after scrolling, in a sheet or with data in the lists is only covered where a shared component is.
- First-run setup, voice mode and the detail pages of a model, a skill or a persona are not among the checked screens.
- Switch Access, Voice Access and external keyboard navigation are untested.
- Right-to-left layouts are untested (no right-to-left language is shipped).
