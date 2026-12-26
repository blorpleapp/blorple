package app.blorple.control

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class QuickActionTest {
    private fun check(vararg cases: Pair<String, QuickAction>) {
        for ((words, action) in cases) assertEquals(words, action, QuickAction.of(words))
    }

    @Test
    fun understandsShortCommands() = check(
        "What time is it?" to QuickAction.Time,
        "What’s the time" to QuickAction.Time,
        "how much battery is left" to QuickAction.Battery,
        "Turn on the flashlight" to QuickAction.Light(true),
        "turn the torch off please" to QuickAction.Light(false),
        "volume up" to QuickAction.Volume(true),
        "Turn down the volume" to QuickAction.Volume(false),
        "mute" to QuickAction.Mute,
        "next song" to QuickAction.Next,
        "Pause the music." to QuickAction.Pause,
        "play music" to QuickAction.Play,
        "Set a 10-minute timer" to QuickAction.Timer(600),
        "set a timer for five minutes" to QuickAction.Timer(300),
        "timer 1 hour and 30 minutes" to QuickAction.Timer(5400),
        "set an alarm for 7:30 a.m." to QuickAction.Alarm(7, 30),
        "set an alarm for 7pm" to QuickAction.Alarm(19, 0),
        "alarm at 12 am" to QuickAction.Alarm(0, 0),
        "alarm 18:05" to QuickAction.Alarm(18, 5),
    )

    @Test
    fun understandsOtherLanguages() = check(
        "¿Qué hora es?" to QuickAction.Time,
        "Enciende la linterna" to QuickAction.Light(true),
        "Pon un temporizador de 10 minutos" to QuickAction.Timer(600),
        "sube el volumen" to QuickAction.Volume(true),
        "टॉर्च चालू करो" to QuickAction.Light(true),
        "10 मिनट का टाइमर लगाओ" to QuickAction.Timer(600),
        "今何時ですか" to QuickAction.Time,
        "ライトをつけて" to QuickAction.Light(true),
        "10分のタイマーをセットして" to QuickAction.Timer(600),
        "1時間30分のタイマー" to QuickAction.Timer(5400),
        "지금 몇 시" to QuickAction.Time,
        "손전등 꺼 줘" to QuickAction.Light(false),
        "10분 타이머 맞춰 줘" to QuickAction.Timer(600),
        "现在几点了" to QuickAction.Time,
        "打开手电筒" to QuickAction.Light(true),
        "设置一个10分钟的定时器" to QuickAction.Timer(600),
        "音量调大" to QuickAction.Volume(true),
        "下一首歌" to QuickAction.Next,
    )

    @Test
    fun leavesEverythingElseToTheModel() {
        for (words in listOf(
            "",
            "what time is it in Tokyo",
            "set a timer for 10 minutes and text Ann",
            "set a timer",
            "play music on YouTube",
            "turn off the alarm",
            // Morning or evening is a guess the user should not have to check.
            "set an alarm for 7",
            "alarm at 25:00",
            "open the battery settings",
            "text Ann that the torch is on",
            "send 100 to Ann",
        )) assertNull(words, QuickAction.of(words))
    }
}
