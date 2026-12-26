# Phone Control

Phone Control is a small app that works with Blorple. Give it a task and it uses the apps on your phone: it opens an app, reads the controls on the screen, taps, scrolls and types. The thinking is done by the models you already set up in Blorple.

It is a separate app from GitHub because Google Play does not allow apps to do this. It needs Android 11 or newer and Blorple 1.0.70 or newer, from Google Play or from GitHub.

<p>
  <img src="screenshots/android/phone-control-1-0-0-task.png" width="240" alt="Phone Control asks What should I do, with a button to talk and a field to type the task">
  <img src="screenshots/android/phone-control-1-0-0-work.png" width="240" alt="A task running in the clock app: a glow around the screen, a bar with pause and stop, and a pointer on the button it tapped">
  <img src="screenshots/android/phone-control-1-0-0-wake.png" width="240" alt="Choosing the wake word">
</p>

Videos: [connecting to Blorple](videos/phone-control-1-0-0-connect.mp4), [a task from start to end](videos/phone-control-1-0-0-task.mp4).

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

Tap **Tap to talk** and say what you want, and it starts when you finish speaking. Or type it and tap **Start**, or tap one of the examples. While it works, a glow moves around the edges of the screen. A bar shows each step, and the control it is about to use gets an outline. A small pointer with eyes glides to it and taps, so you always see where it is working.

Your touches are held back during that time, so that you do not get in each other's way. The bar has three small buttons:

- **The cross** stops the task at once. Locking the phone does too.
- **Pause** gives the phone back to you. Do what you want, then tap play. It looks at the screen again and goes on from there.
- **The keyboard** adds an instruction. You can speak it with your keyboard's microphone.

A task ends by itself after 30 rounds or 10 minutes of work.

## Say "Hello Blorple"

You can wake it with your voice from across the room, without touching the phone.

1. Tap **Set up a wake word**. Keep "Hello Blorple" or type another name. Two words work best.
2. Say it five times. It learns how you say it, in any language or accent.
3. Say it, wait for "I'm listening", and then say what you want.

The pointer appears and grows with your voice, and the bar shows what it understood. You have a moment to tap the cross before it begins. If you say the wake word during a task, it pauses, takes your next words as an instruction and goes on.

A few things are done at once, without a model: the time, the battery level, the flashlight, the volume, music (play, pause, next, previous), a timer such as "set a timer for 5 minutes", and an alarm such as "set an alarm for 7 am". It shows and says the answer.

**Reacts** sets how easily it wakes. Choose **Rarely** if the television wakes it, or **Easily** if you have to repeat yourself. **Teach it again** starts over with new recordings.

### With the phone locked

| You say | Phone unlocked | Phone locked |
| --- | --- | --- |
| One of the quick things above | Done | Done |
| Anything else | It starts | It asks you to unlock the phone, then starts by itself |

It never unlocks the phone and never works behind the lock screen. Turn off **Answer when locked** and it stays silent until you have unlocked the phone.

### What it costs

- It listens all the time, but only for the wake word and only on the phone. The sound is compared in memory and dropped. The phone keeps a pattern of your five recordings, not the recordings.
- What you say after the wake word goes to your phone's own speech recognition, which on most phones is Google's and may use the internet.
- Android shows its microphone sign and a notification while it listens. **Turn off** in the notification ends it. It uses some battery.
- It is not a lock. Someone who sounds like you, or a recording of you, can wake it too.
- After a restart it listens again once you have unlocked the phone. If it does not, open the app once.

## Make it easier to follow

- **Read steps aloud** speaks each step, question and result. A task you start with the wake word always speaks its questions and its result.
- **Slower steps** keeps the outline on a control for longer before it is used.
- Questions use large text and full-width buttons, follow Android's text size, and are announced by TalkBack. Moving signs stand still when Android's animations are off.

## Which models work

Any model you can use in Blorple's chat: one on the phone, Ollama, a paired computer, your own API key, your ChatGPT plan, or Claude Agent, Codex, OpenCode and Antigravity through the bridge. These agents are told to answer in text only, and Blorple refuses every tool they ask permission for.

The very small models that fit on a phone are good for opening an app. To find something in one, ask in chat instead ("find a bakery in Maps"): that is a single step. In our tests a 1.5B model often tapped the wrong control when a task took more steps. For those, use a larger model: on a paired computer, through Termux, or online.

## What the model sees

Phone Control sends Blorple your task, the name of the app in front and the text and buttons on its screen. It adds a picture only if you turn on **Send screenshots**. The two apps talk on the phone itself, with a key Blorple makes for each connection. With an online model Blorple passes the request on to that provider. With a model on the phone nothing leaves it. In Strict Offline only models on the phone can be used.

When a task looks something up on the web, your browser opens a DuckDuckGo results page with those words. An app that takes searches itself, such as Maps or YouTube, gets the words directly.

Neither app keeps screenshots or screen text. The steps of the last task stay in memory until the app closes.

## Limits it cannot switch off

These rules are in the app's code, not in the model's instructions:

- **Each app asks first:** only this time, always allow, or don't allow. The model sees nothing of an app before you allow it.
- **Your turn:** permission questions, saved passwords and Google's sign-in and payment sheets. It waits until you have answered them, then goes on.
- **Off limits:** Android settings, installer screens, the Play Store, Blorple and Phone Control themselves, and banking, payment, crypto, password and authenticator apps that it recognises. Nothing in the app can allow these.
- **The phone app** starts as **Never**, because a call costs money and reaches someone at once. You can change that in the list of apps.
- **Passwords, codes and card numbers** are never typed. It hands the step to you, and paying as well.
- **Sending, posting, calling, deleting, submitting and similar buttons** wait for you to tap Allow. The question names the real button and shows the text that was typed.
- **The screen must still be the same.** If it changed after the model looked, the tap does not happen.
- **Text on the screen is marked as data**, so a web page or message cannot simply give orders. If it fools the model anyway, the rules above still hold.

## What can still go wrong

Phone Control recognises risky buttons and apps by their names, in the languages the app supports and a few more. A button with a misleading name, or a bank app with an unusual one, can slip through. Set an app to **Never** to block it for good, and watch what a task does.
