package app.blorple.control

/** Something small and harmless that needs no model and no unlocked phone. */
sealed interface QuickAction {
    data object Time : QuickAction
    data object Battery : QuickAction
    data class Light(val on: Boolean) : QuickAction
    data class Volume(val up: Boolean) : QuickAction
    data object Mute : QuickAction
    data object Play : QuickAction
    data object Pause : QuickAction
    data object Next : QuickAction
    data object Previous : QuickAction
    data class Timer(val seconds: Int) : QuickAction
    data class Alarm(val hour: Int, val minute: Int) : QuickAction

    companion object {
        /**
         * The action [words] ask for, or null. Every word has to be known, so
         * "set a timer and text Ann" and "what time is it in Tokyo" are left
         * to the model.
         */
        fun of(words: String): QuickAction? {
            val said = Said(words)
            return said.only(TIME) { Time }
                ?: said.only(BATTERY) { Battery }
                ?: said.only(LIGHT, ON) { Light(true) }
                ?: said.only(LIGHT, OFF) { Light(false) }
                ?: said.only(VOLUME, UP) { Volume(true) }
                ?: said.only(VOLUME, DOWN) { Volume(false) }
                ?: said.only(MUTE) { Mute }
                ?: said.only(MUSIC, NEXT) { Next }
                ?: said.only(MUSIC, PREVIOUS) { Previous }
                ?: said.only(MUSIC, PAUSE) { Pause }
                ?: said.only(MUSIC, PLAY) { Play }
                ?: said.timer()
                ?: said.alarm()
        }

        // Words between spaces, or parts of the text in Chinese, Japanese and
        // Korean. A longer one stands before a shorter one it contains.
        private val TIME = listOf(
            "what time is it", "what's the time", "whats the time", "what is the time",
            "qué hora es", "कितने बजे हैं", "कितने बजे है", "क्या समय हुआ है", "टाइम क्या हुआ है",
            "今何時", "いま何時", "何時", "지금 몇 시", "몇 시", "몇시", "现在几点了", "现在几点", "几点了", "几点",
        )
        private val BATTERY = listOf(
            "battery", "batería", "बैटरी", "バッテリー", "電池", "배터리", "电池", "电量",
        )
        private val LIGHT = listOf(
            "flashlight", "flash light", "torch", "linterna", "टॉर्च", "फ्लैशलाइट",
            "懐中電灯", "ライト", "손전등", "플래시", "手电筒", "手电",
        )
        private val ON = listOf(
            "on", "enciende", "prende", "चालू", "ऑन", "जलाओ", "つけて", "オン", "켜", "打开", "开",
        )
        private val OFF = listOf(
            "off", "apaga", "बंद", "ऑफ", "消して", "オフ", "꺼", "关闭", "关掉", "关",
        )
        private val VOLUME = listOf(
            "volume", "volumen", "वॉल्यूम", "आवाज़", "आवाज", "音量", "볼륨", "소리",
        )
        private val UP = listOf(
            "up", "louder", "increase", "raise", "sube", "aumenta", "बढ़ाओ", "बढ़ाएं", "तेज़",
            "上げて", "大きく", "높여", "올려", "키워", "调大", "调高", "大一点",
        )
        private val DOWN = listOf(
            "down", "quieter", "decrease", "lower", "baja", "reduce", "घटाओ", "कम", "धीमी",
            "下げて", "小さく", "낮춰", "내려", "줄여", "调小", "调低", "小一点",
        )
        private val MUTE = listOf(
            "mute", "silencia", "म्यूट", "ミュート", "음소거", "静音",
        )
        private val MUSIC = listOf(
            "music", "song", "track", "música", "canción", "संगीत", "म्यूज़िक", "गाना", "गाने",
            "音楽", "曲", "음악", "노래", "音乐", "歌曲", "首歌", "歌",
        )
        private val NEXT = listOf(
            "next", "skip", "siguiente", "अगला", "次の", "다음", "下一",
        )
        private val PREVIOUS = listOf(
            "previous", "anterior", "पिछला", "前の", "이전", "上一",
        )
        private val PAUSE = listOf(
            "pause", "stop", "pausa", "para", "रोको", "रोकें", "止めて", "停止", "멈춰", "정지", "暂停", "停止播放",
        )
        private val PLAY = listOf(
            "play", "resume", "continue", "reproduce", "reanuda", "चलाओ", "बजाओ", "再生", "재생", "틀어", "继续播放", "播放",
        )
        private val TIMER = listOf(
            "timer", "temporizador", "टाइमर", "タイマー", "타이머", "定时器", "计时器", "倒计时",
        )
        private val ALARM = listOf(
            "alarm", "alarma", "despertador", "अलार्म", "アラーム", "알람", "闹钟",
        )
        private val HOURS = listOf(
            "hours", "hour", "horas", "hora", "घंटे", "घंटा", "時間", "시간", "个小时", "小时",
        )
        private val MINUTES = listOf(
            "minutes", "minute", "min", "minutos", "minuto", "मिनट", "分間", "分", "분", "分钟",
        ).sortedByDescending { it.length }
        private val SECONDS = listOf(
            "seconds", "second", "sec", "segundos", "segundo", "सेकंड", "秒", "초",
        )

        /** Polite and small words that change nothing. */
        private val FILLER = setOf(
            "please", "the", "my", "a", "an", "set", "start", "turn", "switch", "put", "for", "of",
            "to", "at", "it", "is", "this", "how", "much", "whats", "what's", "what", "level", "left",
            "and", "do", "i", "have", "can", "could", "you", "now", "phone",
            "por", "favor", "el", "la", "los", "un", "una", "de", "del", "pon", "ponme", "activa",
            "cuánta", "queda", "me", "y", "mi",
            "का", "की", "को", "के", "करो", "करें", "कर", "दो", "लगाओ", "लगाएं", "सेट", "एक", "कितनी", "है", "बची", "और",
            "कृपया", "लिए", "मेरी",
        )
        private val FILLER_PARTS = listOf(
            "をセットして", "セットして", "ください", "して", "お願い", "残量", "は", "を", "の", "に", "で", "かけて", "ですか",
            "해 주세요", "해주세요", "맞춰", "설정", "주세요", "줘", "해", "을", "를", "좀", "로", "얼마나", "남았어", "잔량",
            "请", "帮我", "设置", "设定", "设", "一个", "把", "的", "还剩", "多少", "剩余", "了", "吧",
        ).sortedByDescending { it.length }

        private val NUMBERS = listOf(
            "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven",
            "twelve",
        ).withIndex().associate { (i, word) -> word to i + 1 } + mapOf(
            "fifteen" to 15, "twenty" to 20, "thirty" to 30, "forty" to 40, "forty-five" to 45,
            "sixty" to 60,
        )
        private val CLOCK = Regex("""(?<!\d)(\d{1,2})(?:[:.](\d{2}))?(?!\d)""")

        private fun isPart(word: String) = word.any { it.code in 0x2E80..0xD7FF }

        /** What was said, from which known words are taken one after the other. */
        private class Said(words: String) {
            private val text = " " + words.lowercase()
                // An hour with "a.m." becomes one word.
                .replace(Regex("""\b([ap])\.\s?m\.?""")) { it.groupValues[1] + "m" }
                .replace(Regex("""(\d)([ap]m)\b"""), "$1 $2")
                .replace('’', '\'')
                .replace(Regex("""[?!,;。？！、，¿¡]|\.(?!\d)"""), " ")
                .split(Regex("""\s+""")).filter { it.isNotEmpty() }
                .joinToString(" ") { NUMBERS[it]?.toString() ?: it } + " "

            private fun String.without(known: List<String>): String? {
                for (word in known) {
                    val at = if (isPart(word)) indexOf(word) else indexOf(" $word ")
                    if (at < 0) continue
                    val end = at + word.length + if (isPart(word)) 0 else 2
                    return replaceRange(at, end, " ")
                }
                return null
            }

            private fun String.saysNothingMore(): Boolean {
                var rest = this
                for (part in FILLER_PARTS) rest = rest.replace(part, " ")
                return rest.split(' ').all { it.isEmpty() || it in FILLER }
            }

            fun only(vararg known: List<String>, action: () -> QuickAction): QuickAction? {
                var rest = text
                for (words in known) rest = rest.without(words) ?: return null
                return if (rest.saysNothingMore()) action() else null
            }

            fun timer(): QuickAction? {
                var rest = text.without(TIMER) ?: return null
                var seconds = 0
                for ((units, length) in listOf(HOURS to 3600, MINUTES to 60, SECONDS to 1)) {
                    for (unit in units) {
                        val end = if (isPart(unit)) "" else """(?=\s)"""
                        val found = Regex("""(?<!\d)(\d{1,4})[\s-]?${Regex.escape(unit)}$end""")
                            .find(rest) ?: continue
                        seconds += found.groupValues[1].toInt() * length
                        rest = rest.replaceRange(found.range, " ")
                        break
                    }
                }
                if (seconds !in 1..86_400 || !rest.saysNothingMore()) return null
                return Timer(seconds)
            }

            /** Only with a clear time: 24 hours, or with "am" or "pm". */
            fun alarm(): QuickAction? {
                val rest = text.without(ALARM) ?: return null
                val time = CLOCK.find(rest) ?: return null
                var hour = time.groupValues[1].toInt()
                val minute = time.groupValues[2].toIntOrNull() ?: 0
                val left = rest.replaceRange(time.range, " ")
                val morning = left.without(listOf("am"))
                val evening = left.without(listOf("pm"))
                if ((morning != null || evening != null) && hour !in 1..12) return null
                if (morning != null) hour %= 12
                if (evening != null) hour = hour % 12 + 12
                if (morning == null && evening == null && hour in 1..12) return null
                if (hour > 23 || minute > 59) return null
                return if ((morning ?: evening ?: left).saysNothingMore()) Alarm(hour, minute) else null
            }
        }
    }
}
