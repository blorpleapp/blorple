# Phone control

Give Blorple a task and it uses the apps on your phone: it opens an app, reads the controls on the screen, taps, scrolls and types. It needs Android 11 or newer and is only in the app from GitHub. Google Play does not allow apps to do this.

## Turn it on

1. In chat, tap **+**, then **Phone**. It is also in Settings.
2. Read what it does and tap **Turn on**.
3. Tap **Open Android settings**, choose **Phone control** and switch it on. Then come back to Blorple.

If the switch is grey, Android is holding it back because the app did not come from a store. Go back to Blorple, tap **Is the switch greyed out?** and follow the steps there: the three dots at the top of the App info page, then **Allow restricted settings**.

To switch it off, use **Turn off phone control** on the same page.

## Run a task

Tap **Tap to talk** and say what you want, and it starts when you finish speaking. Or type it and tap **Start**, or tap one of the examples. A bar at the edge of the screen shows each step, and the control Blorple is about to use gets an outline.

- **Stop** ends the task. Locking the phone does too.
- **Touching the screen** pauses it.
- **The keyboard button** adds an instruction while it works. You can speak it with your keyboard's microphone.

A task ends by itself after 30 rounds or 10 minutes of work.

## Make it easier to follow

- **Read steps aloud** speaks each step, question and result.
- **Slower steps** keeps the outline on a control for longer before it is used.
- Questions use large text and full-width buttons, follow Android's text size, and are announced by TalkBack. Moving signs stand still when Android's animations are off.

## Which models work

Any model you can use in chat: one on the phone, Ollama, a paired computer, your own API key, your ChatGPT plan, or Claude Agent, Codex, OpenCode and Antigravity through the bridge. These agents are told to answer in text only, and Blorple refuses every tool they ask permission for.

The very small models that fit on a phone are good for opening an app. To find something in one, ask in chat instead ("find a bakery in Maps"): that is a single step. In our tests a 1.5B model often tapped the wrong control when a task took more steps. For those, use a larger model: on a paired computer, through Termux, or online.

## What the model sees

Blorple sends your task, the name of the app in front and the text and buttons on its screen. It adds a picture only if you turn on **Send screenshots**. With an online model this leaves your phone and goes to that provider. With a model on the phone it does not. In Strict Offline only models on the phone can be used.

Blorple keeps no screenshots and no screen text. The steps of the last task stay in memory until the app closes.

## Limits it cannot switch off

These rules are in the app's code, not in the model's instructions:

- **Each app asks first:** only this time, always allow, or don't allow. The model sees nothing of an app before you allow it.
- **Off limits:** Android settings, permission and installer screens, the Play Store, Blorple itself, and banking, payment, crypto, password and authenticator apps that Blorple recognises.
- **Passwords, codes and card numbers** are never typed. Blorple hands the step to you, and paying as well.
- **Sending, posting, calling, deleting, submitting and similar buttons** wait for you to tap Allow. The question names the real button and shows the text that was typed.
- **The screen must still be the same.** If it changed after the model looked, the tap does not happen.
- **Text on the screen is marked as data**, so a web page or message cannot simply give orders. If it fools the model anyway, the rules above still hold.

## What can still go wrong

Blorple recognises risky buttons and apps by their names, in the languages the app supports and a few more. A button with a misleading name, or a bank app with an unusual one, can slip through. Set an app to **Never** to block it for good, and watch what a task does.
