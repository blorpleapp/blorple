# Phone Control

Phone Control is a small app that works with Blorple. Give it a task and it uses the apps on your phone: it opens an app, reads the controls on the screen, taps, scrolls and types. The thinking is done by the models you already set up in Blorple.

It is a separate app from GitHub because Google Play does not allow apps to do this. It needs Android 11 or newer and Blorple 1.0.70 or newer, from Google Play or from GitHub.

## Install it

1. Download `blorple-phone-control-<version>.apk` from [the Phone Control release](https://github.com/blorpleapp/blorple/releases/tag/phone-control) and open it.
2. If Android asks, allow your browser to install apps.

Once a day the app looks for a new version on GitHub and offers it at the top of the page. It checks the download against the checksum GitHub publishes, and Android only accepts an update signed with the same key. **Check for updates** in Options turns this off.

## Turn it on

1. Open Phone Control, read what it does and tap **Turn on**.
2. Tap **Connect**. Blorple opens and asks once whether this app may use your models. Tap **Allow**.
3. Tap **Open Android settings**, choose **Phone control** and switch it on. Then come back.

If the switch is grey, Android is holding it back because the app did not come from a store. Go back, tap **Is the switch greyed out?** and follow the steps there: the three dots at the top of the App info page, then **Allow restricted settings**.

To switch it off, use **Turn off phone control** on the same page. To take the models away from it, remove it under **Connected apps** in Blorple's Settings > Providers.

## Run a task

Tap **Tap to talk** and say what you want, and it starts when you finish speaking. Or type it and tap **Start**, or tap one of the examples. A bar at the edge of the screen shows each step, and the control it is about to use gets an outline.

- **Stop** ends the task. Locking the phone does too.
- **Touching the screen** pauses it.
- **The keyboard button** adds an instruction while it works. You can speak it with your keyboard's microphone.

A task ends by itself after 30 rounds or 10 minutes of work.

## Make it easier to follow

- **Read steps aloud** speaks each step, question and result.
- **Slower steps** keeps the outline on a control for longer before it is used.
- Questions use large text and full-width buttons, follow Android's text size, and are announced by TalkBack. Moving signs stand still when Android's animations are off.

## Which models work

Any model you can use in Blorple's chat: one on the phone, Ollama, a paired computer, your own API key, your ChatGPT plan, or Claude Agent, Codex, OpenCode and Antigravity through the bridge. These agents are told to answer in text only, and Blorple refuses every tool they ask permission for.

The very small models that fit on a phone are good for opening an app. To find something in one, ask in chat instead ("find a bakery in Maps"): that is a single step. In our tests a 1.5B model often tapped the wrong control when a task took more steps. For those, use a larger model: on a paired computer, through Termux, or online.

## What the model sees

Phone Control sends Blorple your task, the name of the app in front and the text and buttons on its screen. It adds a picture only if you turn on **Send screenshots**. The two apps talk on the phone itself, with a key Blorple makes for each connection. With an online model Blorple passes the request on to that provider. With a model on the phone nothing leaves it. In Strict Offline only models on the phone can be used.

Neither app keeps screenshots or screen text. The steps of the last task stay in memory until the app closes.

## Limits it cannot switch off

These rules are in the app's code, not in the model's instructions:

- **Each app asks first:** only this time, always allow, or don't allow. The model sees nothing of an app before you allow it.
- **Off limits:** Android settings, permission and installer screens, the Play Store, Blorple and Phone Control themselves, and banking, payment, crypto, password and authenticator apps that it recognises.
- **Passwords, codes and card numbers** are never typed. It hands the step to you, and paying as well.
- **Sending, posting, calling, deleting, submitting and similar buttons** wait for you to tap Allow. The question names the real button and shows the text that was typed.
- **The screen must still be the same.** If it changed after the model looked, the tap does not happen.
- **Text on the screen is marked as data**, so a web page or message cannot simply give orders. If it fools the model anyway, the rules above still hold.

## What can still go wrong

Phone Control recognises risky buttons and apps by their names, in the languages the app supports and a few more. A button with a misleading name, or a bank app with an unusual one, can slip through. Set an app to **Never** to block it for good, and watch what a task does.
