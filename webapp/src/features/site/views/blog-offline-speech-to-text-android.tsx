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
      'Two things do. A Whisper model that runs on the phone transcribes recordings and audio files with no connection once it is downloaded. Android’s own speech recognizer can dictate offline too, but only if an offline language pack is installed, and whether it works depends on your phone.',
  },
  {
    question: 'Does Blorple’s microphone button work offline?',
    answer:
      'Not guaranteed. The mic button in chat and Voice Mode hand recognition to Android’s speech service, and Blorple does not force offline-only recognition. Test it in airplane mode. Transcribing a recording with Whisper Tiny in Audio Workspace is the path that stays on the phone.',
  },
  {
    question: 'Is offline speech to text as accurate as the cloud?',
    answer:
      'We have not measured word error rates, so we will not give a percentage. Whisper Tiny is the smallest Whisper model. It is fast and small enough for phone RAM, and it does best on clear speech close to the microphone.',
  },
  {
    question: 'What languages does offline transcription support?',
    answer:
      'Audio Workspace in Blorple lets you pick Auto Detect or lock one of eight languages: English, Spanish, Chinese, Japanese, Korean, Hindi, German or French. For live dictation, the languages are whatever offline packs your Android speech engine offers.',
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
      lede="Whisper on the phone transcribes recordings with no connection. Live dictation uses Android's speech service, which only works offline if you set it up. Here is how to tell which one you have."
      published="2026-12-21"
      schemaTitle="Offline Speech to Text on Android: What Works With No Internet"
      schemaDescription="Which speech to text works offline on Android: Whisper Tiny for recordings and files, Android's speech recognizer for live dictation, and how to check yours in airplane mode."
      relatedPaths={[
        '/blog/whisper-offline-voice-android',
        '/blog/offline-translator-android',
        '/blog/airplane-mode-ai-android-2026',
        '/blog/strict-offline-is-not-airplane-mode',
      ]}
      sources={[
        { label: 'Android SpeechRecognizer API reference', href: SPEECH_RECOGNIZER_URL },
        { label: 'OpenAI Whisper repository', href: WHISPER_URL },
        { label: 'Blorple Whisper transcription service', href: TRANSCRIPTION_URL },
        { label: 'Blorple live speech provider', href: AUDIO_PROVIDER_URL },
      ]}
      ctaTitle="Transcribe on your own phone."
      ctaBody="Blorple is a free, MIT-licensed Android app with no account. Download Whisper Tiny once on Wi-Fi, then transcribe recordings with the network off."
    >
      <JsonLd data={faqPage(FAQ)} />

      <Prose>
        <p>
          Offline speech to text on Android comes in two kinds, and they fail in
          different ways. Transcribing a recording with a Whisper model on the
          phone works with no connection once the model is downloaded. Live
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
              <th scope="row">Whisper Tiny in Blorple Audio Workspace</th>
              <td>Yes, after a one-time download</td>
              <td>Voice memos and audio files (.wav, .mp3, .m4a, .aac, .flac)</td>
              <td>Not live. Smallest Whisper model, so noisy rooms hurt</td>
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
        <h2>How does Whisper transcribe offline on a phone?</h2>
        <p>
          <External href={WHISPER_URL}>Whisper</External> is OpenAI&apos;s
          open speech model. Blorple runs the <code>whisper-tiny</code> bundle
          on the phone, inside the app&apos;s own storage. You download it once
          from the Audio Workspace while on Wi-Fi. After that, a recording is
          transcribed without leaving the device.
        </p>
        <p>
          You can record a voice note in the app or pick a file, then choose
          Auto Detect or one of eight languages. The result is a plain text
          transcript you can copy or paste into a local chat to summarize. It
          has no speaker labels.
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
            <strong>You have a recording or a file:</strong> use Whisper Tiny in
            Audio Workspace. It stays on the phone by design.
          </li>
          <li>
            <strong>You want to talk to the chat on a plane:</strong> install
            the offline pack first and run the test above.
          </li>
          <li>
            <strong>You need word-perfect output:</strong> check the transcript
            by ear. We have not measured accuracy on phones, so we will not
            promise a figure.
          </li>
        </ul>
        <p>
          The longer walkthrough, with the setup steps, is in the{' '}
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
