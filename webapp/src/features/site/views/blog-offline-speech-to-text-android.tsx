import Link from 'next/link';
import { BlogArticle } from './blog';
import { FaqList, Prose } from '../page-parts';
import { JsonLd, faqPage } from '../structured-data';
import { GITHUB_REPO } from '../config';

const SPEECH_RECOGNIZER_URL =
  'https://developer.android.com/reference/android/speech/SpeechRecognizer';
const WHISPER_URL = 'https://github.com/openai/whisper';
const TRANSCRIPTION_URL = `${GITHUB_REPO}/blob/main/lib/services/audio_transcription_service.dart`;
const AUDIO_PROVIDER_URL = `${GITHUB_REPO}/blob/main/lib/features/chat/presentation/providers/audio_provider.dart`;

const FAQ = [
  {
    question: 'Which speech-to-text works offline on Android?',
    answer:
      'Two things do. On-device speech models in Blorple (Whisper Tiny at 42 MB for English, or Qwen3-ASR 0.6B at 972 MB for 30 languages) transcribe recordings and audio files with no connection once downloaded. Android’s own speech recognizer can dictate live offline too, but only if an offline language pack is installed.',
  },
  {
    question: 'Does Blorple’s microphone button work offline?',
    answer:
      'Not guaranteed. The mic button in chat and Voice Mode hand recognition to Android’s speech service, not Whisper, and Blorple does not force offline-only recognition. Test it in airplane mode. Transcribing a recording with Whisper Tiny or Qwen3-ASR 0.6B in Settings › Audio & Speech is the path that stays on the phone.',
  },
  {
    question: 'Is offline speech to text as accurate as the cloud?',
    answer:
      'We have not measured word error rates, so we will not give a percentage. Whisper Tiny (42 MB, English) is small and fast on phone RAM, while Qwen3-ASR 0.6B (972 MB) covers 30 languages. Both do best on clear speech close to the microphone, and you can tap any line to hear it and edit mistakes.',
  },
  {
    question: 'What languages does offline transcription support?',
    answer:
      'Whisper Tiny (42 MB, LiteRT-LM) is English only. Qwen3-ASR 0.6B (972 MB, llama.cpp) supports 30 languages and automatic detection. Blorple never uses an English-only model for another language. For live dictation, the languages are whatever offline packs your Android speech engine offers.',
  },
];

function External({ href, children }: { href: string; children: string }) {
  return (
    <a href={href} target="_blank" rel="noopener noreferrer">
      {children}
    </a>
  );
}

export function OfflineSpeechToTextAndroidPost() {
  return (
    <BlogArticle
      path="/blog/offline-speech-to-text-android"
      kicker="Voice"
      muted="Which speech to text works offline on Android? "
      title="Two paths, and one needs a test."
      breadcrumb="Offline speech to text on Android"
      lede="On-device speech models transcribe recordings offline with phrase times and editing. Live dictation uses Android's speech service, which works offline only with an offline pack."
      published="2026-12-21"
      modified="2026-12-25"
      schemaTitle="Offline Speech to Text on Android: What Really Works"
      schemaDescription="Transcribe recordings offline with Whisper Tiny (42 MB) or Qwen3-ASR 0.6B (972 MB), or use Android dictation with an offline pack. Plus a 60-second test."
      relatedPaths={[
        '/blog/transcribe-audio-offline-android',
        '/blog/whisper-offline-voice-android',
        '/blog/offline-translator-android',
        '/blog/airplane-mode-ai-android-2026',
      ]}
      sources={[
        { label: 'Android SpeechRecognizer API reference', href: SPEECH_RECOGNIZER_URL },
        { label: 'OpenAI Whisper repository', href: WHISPER_URL },
        { label: 'Blorple audio transcription service', href: TRANSCRIPTION_URL },
        { label: 'Blorple live speech provider', href: AUDIO_PROVIDER_URL },
      ]}
      ctaTitle="Transcribe on your own phone."
      ctaBody="Blorple is a free, MIT-licensed Android app with no account. Download Whisper Tiny (42 MB) or Qwen3-ASR 0.6B (972 MB) once on Wi-Fi, then transcribe recordings offline."
    >
      <JsonLd data={faqPage(FAQ)} />

      <Prose>
        <p>
          Offline speech to text on Android comes in two kinds, and they fail in
          different ways. Transcribing a recording with an on-device speech
          model (Whisper Tiny at 42 MB for English, or Qwen3-ASR 0.6B at 972 MB
          for 30 languages) works with no connection once downloaded. Live
          dictation, where you speak and words appear, uses Android&apos;s
          speech service, and that only works offline if your phone has an
          offline language pack.
        </p>
        <p>
          People mix the two up, and then dictation fails on a plane. Here is
          how to tell which one you are using.
        </p>

        <h2>Which offline speech to text options does Android have?</h2>
      </Prose>

      <div className="table-wrap">
        <table className="data-table">
          <caption className="visually-hidden">
            Offline speech to text paths on Android and what each needs.
          </caption>
          <thead>
            <tr>
              <th scope="col">Path</th>
              <th scope="col">Works offline?</th>
              <th scope="col">Good for</th>
              <th scope="col">Catch</th>
            </tr>
          </thead>
          <tbody>
            <tr>
              <th scope="row">
                Whisper Tiny (42 MB) or Qwen3-ASR 0.6B (972 MB) in Blorple
              </th>
              <td>Yes, after a one-time SHA-256-verified download</td>
              <td>
                Voice memos and audio files, with phrase times, editing and
                TXT/MD/SRT export
              </td>
              <td>
                Not live. Whisper Tiny is English only; noisy rooms hurt
                accuracy
              </td>
            </tr>
            <tr>
              <th scope="row">Android speech service (chat mic, Voice Mode)</th>
              <td>Only with an offline language pack installed</td>
              <td>Dictating into a text box as you speak</td>
              <td>Depends on your phone&apos;s speech engine, so test it</td>
            </tr>
          </tbody>
        </table>
      </div>

      <Prose>
        <h2>How does on-device transcription work in Blorple?</h2>
        <p>
          Blorple 1.0.69 gives you two SHA-256-verified speech models in{' '}
          <strong>Settings › Audio &amp; Speech</strong>:{' '}
          <External href={WHISPER_URL}>Whisper Tiny</External> (English, 42 MB,
          LiteRT-LM) and Qwen3-ASR 0.6B (972 MB, 30 languages,{' '}
          <code>llama.cpp</code>). Download one on Wi-Fi, then record in the app
          or pick an audio file without sending sound off the phone.
        </p>
        <p>
          Blorple splits speech at pauses into pieces of at most 15 seconds so
          every phrase gets the time it was said. Tap any line to hear that
          moment, search the transcript, or tap <strong>Edit text</strong> to
          correct words or fill in a <strong>Not understood</strong> line. You
          can also export TXT, Markdown, or SRT subtitles, generate notes, or
          turn on optional <strong>Guess speaker changes</strong> (which marks
          voice shifts without naming speakers). See the full{' '}
          <Link href="/blog/transcribe-audio-offline-android">
            offline audio transcription guide
          </Link>{' '}
          for model details and limits.
        </p>

        <h2>Does live dictation work without internet?</h2>
        <p>
          It can. Android&apos;s{' '}
          <External href={SPEECH_RECOGNIZER_URL}>SpeechRecognizer</External>{' '}
          is the system service apps call for dictation. Its reference page
          says to ask for offline recognition with{' '}
          <code>RecognizerIntent.EXTRA_PREFER_OFFLINE</code>, and it marks the
          older on-device recognizer methods as deprecated. The word to notice
          is &ldquo;prefer&rdquo;: it is a request, not a guarantee.
        </p>
        <p>
          Blorple&apos;s microphone button and Voice Mode use that system
          service and do not force offline-only recognition. So dictation in
          Blorple is offline when your phone&apos;s speech engine has an
          offline pack, and not otherwise. We have not tested every phone
          maker&apos;s engine.
        </p>

        <h2>How do I test offline dictation in 60 seconds?</h2>
        <ol>
          <li>Turn on airplane mode, then turn Wi-Fi off if it came back on.</li>
          <li>Open a chat and tap the microphone.</li>
          <li>Say one short sentence.</li>
          <li>
            If words appear, your engine works offline. If it hangs or shows an
            error, open Android&apos;s voice input settings and download an
            offline language pack for your language, then test again.
          </li>
        </ol>

        <h2>Which one should I use?</h2>
        <ul>
          <li>
            <strong>You have a recording or a file:</strong> use Whisper Tiny
            (English, 42 MB) or Qwen3-ASR 0.6B (972 MB, 30 languages) in
            Settings › Audio &amp; Speech. It stays on the phone by design.
          </li>
          <li>
            <strong>You want to talk to the chat on a plane:</strong> install
            the offline pack first and run the test above.
          </li>
          <li>
            <strong>You need word-perfect output:</strong> tap any line to
            check it by ear and edit it directly. We have not measured accuracy
            on phones, so we will not promise a figure.
          </li>
        </ul>
        <p>
          For timestamps, editing, notes and SRT export, see{' '}
          <Link href="/blog/transcribe-audio-offline-android">
            transcribe audio offline on Android
          </Link>
          . The setup walkthrough for both voice paths is in the{' '}
          <Link href="/blog/whisper-offline-voice-android">
            Whisper and offline voice guide
          </Link>
          . For text in other languages, see the{' '}
          <Link href="/blog/offline-translator-android">
            offline translator guide
          </Link>
          .
        </p>

        <h2>Frequently asked questions</h2>
      </Prose>

      <FaqList
        items={FAQ.map((item) => ({
          question: item.question,
          answer: <p>{item.answer}</p>,
        }))}
      />
    </BlogArticle>
  );
}
