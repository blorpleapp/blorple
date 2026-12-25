import Link from 'next/link';
import { BlogArticle } from './blog';
import { FaqList, Prose } from '../page-parts';
import { JsonLd, faqPage } from '../structured-data';
import { GITHUB_REPO } from '../config';

const WHISPER_URL = 'https://github.com/openai/whisper';
const QWEN_ASR_URL = 'https://huggingface.co/ggml-org/Qwen3-ASR-0.6B-GGUF';
const GOOGLE_RECORDER_URL = 'https://support.google.com/pixelphone/answer/16267698';
const GOOGLE_RECORDER_ML_URL =
  'https://research.google/blog/the-on-device-machine-learning-behind-recorder/';
const TRANSCRIPTS_DOC_URL = `${GITHUB_REPO}/blob/main/docs/TRANSCRIPTS.md`;
const TRANSCRIPTION_SERVICE_URL = `${GITHUB_REPO}/blob/main/lib/services/audio_transcription_service.dart`;
const SEGMENTER_URL = `${GITHUB_REPO}/blob/main/lib/services/speech_segmenter.dart`;
const NOTES_URL = `${GITHUB_REPO}/blob/main/lib/services/transcript_notes.dart`;

const FAQ = [
  {
    question: 'Which model should I choose to transcribe audio offline on Android?',
    answer:
      'Pick Whisper Tiny (English) at 42 MB on LiteRT-LM for English recordings and tight storage. Pick Qwen3-ASR 0.6B at 972 MB on llama.cpp for other languages or automatic language detection.',
  },
  {
    question: 'Does my recording ever leave the phone?',
    answer:
      'No. Blorple decodes and transcribes the audio file on the phone. The network is only used to download a speech model once, or if you run Create notes with a remote chat model after confirming a prompt.',
  },
  {
    question: 'How long can an audio recording be?',
    answer:
      'Up to 4 hours per file. Finished lines save as the job runs, so if you tap Stop or Android closes the app, Continue picks up from the last completed phrase.',
  },
  {
    question: 'Can Blorple name who is speaking in a meeting?',
    answer:
      'No. Guess speaker changes marks lines where voice pitch and tone seem to change, without knowing how many speakers there are or who they are. It is off by default and never edits the text.',
  },
  {
    question: 'What export formats work, and are recordings in backups?',
    answer:
      'You can copy, share, or save plain text (.txt), Markdown (.md), or Subtitles (.srt). Local .pllm backups include transcript text and notes, not the audio files.',
  },
];

function External({ href, children }: { href: string; children: string }) {
  return (
    <a href={href} target="_blank" rel="noopener noreferrer">
      {children}
    </a>
  );
}

export function TranscribeAudioOfflineAndroidPost() {
  return (
    <BlogArticle
      path="/blog/transcribe-audio-offline-android"
      kicker="Guide"
      muted="Transcribe audio offline on Android: "
      title="Whisper Tiny, Qwen3-ASR and real timestamps."
      breadcrumb="Transcribe audio offline on Android"
      lede="Transcribe lectures, interviews and meetings offline on Android in Blorple 1.0.69 and later. Pick a 42 MB English model or a 972 MB multilingual model, tap any line to hear it, and export TXT, Markdown or SRT."
      published="2026-12-25"
      schemaTitle="Transcribe Audio Offline on Android: Whisper Tiny, Qwen3-ASR & Timestamps"
      schemaDescription="How to transcribe audio offline on Android with Blorple 1.0.69 and later: Whisper Tiny (42 MB) vs Qwen3-ASR (972 MB), pause-based timestamps, editing, notes, SRT export and limits."
      relatedPaths={[
        '/blog/offline-speech-to-text-android',
        '/blog/whisper-offline-voice-android',
        '/blog/local-rag-pdf-android',
        '/blog/how-much-storage-local-llm-android',
      ]}
      sources={[
        { label: 'OpenAI Whisper repository', href: WHISPER_URL },
        { label: 'Qwen3-ASR 0.6B GGUF on Hugging Face', href: QWEN_ASR_URL },
        { label: 'Google: Recorder transcription languages', href: GOOGLE_RECORDER_URL },
        { label: 'Google Research: how Recorder works', href: GOOGLE_RECORDER_ML_URL },
        { label: 'Blorple Transcripts documentation', href: TRANSCRIPTS_DOC_URL },
        { label: 'Blorple AudioTranscriptionService source', href: TRANSCRIPTION_SERVICE_URL },
        { label: 'Blorple speech segmenter source', href: SEGMENTER_URL },
        { label: 'Blorple TranscriptNotes source', href: NOTES_URL },
      ]}
      ctaTitle="Keep every recording on your phone."
      ctaBody="Blorple is a free, MIT-licensed Android app with no account. Download a speech model once on Wi-Fi, then transcribe recordings anywhere."
    >
      <JsonLd data={faqPage(FAQ)} />

      <Prose>
        <p>
          You can transcribe audio offline on Android without uploading a
          lecture, interview or meeting to a cloud service. In Blorple 1.0.69
          and later, recordings and audio files turn into timestamped,
          searchable text on the phone, using a 42 MB English model or a 972 MB
          multilingual model.
        </p>
        <p>
          Once the speech model is downloaded, the audio never leaves your
          device. Tap any line to play that moment, fix a word, generate a
          summary with action items, or save the transcript as TXT, Markdown or
          SRT subtitles.
        </p>

        <h2>Which model should you pick to transcribe audio offline on Android?</h2>
        <p>
          Blorple 1.0.69 offers two on-device speech models, both fetched from
          Hugging Face at pinned commits and verified with SHA-256 before use.
          Pick by language and free storage.
        </p>
      </Prose>

      <div className="table-wrap">
        <table className="data-table">
          <caption className="visually-hidden">
            Comparison of the two offline speech models in Blorple 1.0.69.
          </caption>
          <thead>
            <tr>
              <th scope="col">Model</th>
              <th scope="col">Download</th>
              <th scope="col">Languages</th>
              <th scope="col">Runtime</th>
              <th scope="col">Best for</th>
            </tr>
          </thead>
          <tbody>
            <tr>
              <th scope="row">Whisper Tiny (English)</th>
              <td>42 MB</td>
              <td>English only</td>
              <td>LiteRT-LM</td>
              <td>English recordings and phones with tight storage or RAM</td>
            </tr>
            <tr>
              <th scope="row">Qwen3-ASR 0.6B</th>
              <td>972 MB</td>
              <td>English and many others</td>
              <td>llama.cpp</td>
              <td>Other languages or automatic language detection</td>
            </tr>
          </tbody>
        </table>
      </div>

      <Prose>
        <p>
          <External href={WHISPER_URL}>OpenAI Whisper</External> tiny English
          is a 39-million-parameter model; Blorple bundles its quantized
          LiteRT-LM file and tokenizer at 42 MB total. If you transcribed
          recordings in an older Blorple version, download one of these two
          again, because the previous speech engine is gone.
        </p>
        <p>
          <External href={QWEN_ASR_URL}>Qwen3-ASR 0.6B GGUF</External> runs on{' '}
          <code>llama.cpp</code> as an 8-bit model plus its audio projector (972
          MB total). Its Hugging Face card lists 30 languages and 22 Chinese
          dialects with automatic detection. Blorple never feeds a non-English
          selection into an English-only model: if no installed model fits your
          chosen language, the app says so and suggests one that does. See the{' '}
          <Link href="/blog/how-much-storage-local-llm-android">
            Android local AI storage guide
          </Link>{' '}
          if you also keep chat models on the phone.
        </p>

        <h2>How Blorple gets real timestamps without the model guessing</h2>
        <p>
          Small speech models are poor at saying when words happened, and many
          invent text during silence. Blorple does not ask the model for times.
        </p>
        <p>
          Instead,{' '}
          <External href={SEGMENTER_URL}>the speech segmenter</External> decodes
          the audio to 16 kHz mono WAV on the phone, tracks background noise,
          listens for pauses, and splits speech into pieces of at most 15
          seconds (cutting long unbroken runs at the quietest moment between 8
          and 15 seconds). Each piece is recognized on its own, and the time
          shown is where that piece starts in the audio.
        </p>
        <ul>
          <li>
            <strong>Phrase times:</strong> timestamps mark the start of each
            phrase, not every word.
          </li>
          <li>
            <strong>Silence skipped:</strong> quiet stretches are not sent to
            the model, preventing invented text.
          </li>
          <li>
            <strong>Loop guard:</strong> if a model repeats the same one to four
            words more than six times in a row, Blorple collapses them to one.
          </li>
          <li>
            <strong>Noisy audio:</strong> music or loud background noise hides
            pauses, so pieces run longer.
          </li>
          <li>
            <strong>Not understood:</strong> any piece the model fails to read
            is marked <strong>Not understood</strong> so you can tap, listen and
            type it yourself.
          </li>
        </ul>

        <h2>Record, transcribe, correct a line and export</h2>
        <ol>
          <li>
            Open <strong>Settings › Audio &amp; Speech</strong>.
          </li>
          <li>
            Pick <strong>Spoken language</strong>: choose{' '}
            <strong>Detect automatically</strong> or lock English, Spanish,
            Chinese, Japanese, Korean, Hindi, German or French.
          </li>
          <li>
            Check <strong>Speech model</strong>. The first time you run,
            Blorple offers to download the selected model.
          </li>
          <li>
            Tap <strong>Record</strong> (with pause, resume and rename) or pick
            an existing audio file, then tap <strong>Transcribe</strong>.
          </li>
          <li>
            Watch lines stream in. Tap any line to play from that timestamp, and
            jump back or forward 10 seconds from the player bar.
          </li>
        </ol>
        <p>
          Tap the search icon to filter with <strong>Search in the text</strong>.
          To fix a word or fill in a <strong>Not understood</strong> line, tap
          the edit icon (<strong>Edit text</strong>), tap the line, type the
          fix, and tap the check icon when finished. The three-dot menu also
          offers <strong>Transcribe again</strong> with another model, warning
          first that manual edits will be lost.
        </p>
        <p>
          From the same menu, <strong>Copy</strong>, <strong>Share</strong>, or{' '}
          <strong>Save as a file</strong> in three formats: plain{' '}
          <strong>Text</strong> (<code>.txt</code> with <code>[MM:SS]</code>{' '}
          times), <strong>Markdown</strong> (<code>.md</code> with title, notes
          and bold times), or <strong>Subtitles (SRT)</strong> (<code>.srt</code>{' '}
          with start and end times).
        </p>

        <h2>Stop, resume and memory limits on long files</h2>
        <p>
          Long recordings take time on a phone, so{' '}
          <External href={TRANSCRIPTION_SERVICE_URL}>
            AudioTranscriptionService
          </External>{' '}
          and <External href={TRANSCRIPTS_DOC_URL}>docs/TRANSCRIPTS.md</External>{' '}
          treat each job as resumable:
        </p>
        <ul>
          <li>
            <strong>4-hour limit:</strong> files over 4 hours are rejected up
            front.
          </li>
          <li>
            <strong>Leave the screen:</strong> a keep-alive notification shows
            progress (such as <code>08:20 of 45:00</code>) while you use the
            rest of Blorple. Only one recording transcribes at a time.
          </li>
          <li>
            <strong>Stop and continue:</strong> completed lines save every 10
            seconds and on stop. If you tap Stop, Android kills the app, or the
            model fails three pieces in a row, your text stays and{' '}
            <strong>Continue</strong> resumes from the last finished phrase.
          </li>
          <li>
            <strong>Chat model memory:</strong> if free RAM cannot hold both a
            chat model and the speech model, Blorple unloads the chat model
            automatically. It never interrupts a reply that is currently
            writing; let it finish, then tap <strong>Continue</strong>.
          </li>
          <li>
            <strong>Decoder limit:</strong> Blorple uses Android&apos;s own
            audio decoder, so rare formats may not open.
          </li>
        </ul>

        <h2>Summary, action items, Knowledge Base and speaker changes</h2>
        <p>
          <strong>Create notes</strong> asks your selected chat model for a
          summary and <strong>Action items</strong> with timestamps. In{' '}
          <External href={NOTES_URL}>TranscriptNotes</External>, long
          transcripts are read in parts of at most 1,400 estimated tokens,
          summarized in order, and joined. Every timestamp in the notes is
          checked against the transcript, and invented times are removed. Review
          the notes before relying on them, because small models can still miss
          details, and tap the notes card to edit them. If your selected chat
          model does not run on the phone, Blorple asks before sending the text.
        </p>
        <p>
          <strong>Add to knowledge</strong> indexes the Markdown transcript into
          Knowledge Base so you can ask questions across recordings in chat. A
          citation from a transcript includes an{' '}
          <strong>Open the recording at [time]</strong> button that jumps
          straight to that spot in the audio. See the{' '}
          <Link href="/blog/local-rag-pdf-android">
            local document RAG guide
          </Link>{' '}
          for how local retrieval works.
        </p>
        <p>
          <strong>Guess speaker changes</strong> (off by default in the menu)
          compares voice pitch and frequency bands across consecutive phrases
          and marks where the voice sounds different. It is a guess without
          speaker counts or names, and it misses more often with similar voices,
          short answers, laughter or overlapping speech. Turning it on or hiding
          it never alters the text.
        </p>

        <h2>What stays on the phone vs Google Recorder and cloud tools</h2>
        <p>
          Recordings are copied into Blorple&apos;s local app storage and never
          uploaded. Two details matter in daily use: local <code>.pllm</code>{' '}
          backups save transcript text and notes without the audio files, and
          live chat dictation plus Voice Mode still use Android&apos;s system
          speech service rather than Whisper Tiny or Qwen3-ASR (see{' '}
          <Link href="/blog/offline-speech-to-text-android">
            offline speech to text vs live dictation
          </Link>{' '}
          and the{' '}
          <Link href="/blog/whisper-offline-voice-android">
            Whisper voice guide
          </Link>
          ).
        </p>
      </Prose>

      <div className="table-wrap">
        <table className="data-table">
          <caption className="visually-hidden">
            Blorple 1.0.69 compared with Google Pixel Recorder and cloud
            transcription services.
          </caption>
          <thead>
            <tr>
              <th scope="col">Option</th>
              <th scope="col">Offline</th>
              <th scope="col">Android devices</th>
              <th scope="col">Audio stays on phone</th>
              <th scope="col">Exports and notes</th>
            </tr>
          </thead>
          <tbody>
            <tr>
              <th scope="row">Blorple 1.0.69+</th>
              <td>Yes, after model download</td>
              <td>Any 64-bit Android phone (arm64-v8a)</td>
              <td>Yes (notes ask before using remote chat models)</td>
              <td>TXT, Markdown, SRT, local notes and Knowledge Base</td>
            </tr>
            <tr>
              <th scope="row">
                <External href={GOOGLE_RECORDER_URL}>
                  Google Recorder
                </External>
              </th>
              <td>Yes, for listed languages</td>
              <td>Google Pixel phones only</td>
              <td>Yes for core on-device transcription</td>
              <td>Built into Pixel Recorder; features vary by Pixel model</td>
            </tr>
            <tr>
              <th scope="row">Cloud services</th>
              <td>No, needs internet upload</td>
              <td>Any phone</td>
              <td>No, uploaded to third-party servers</td>
              <td>Depends on provider and plan</td>
            </tr>
          </tbody>
        </table>
      </div>

      <Prose>
        <p>
          If you own a Pixel, try Google Recorder first. It{' '}
          <External href={GOOGLE_RECORDER_ML_URL}>
            transcribes on the phone
          </External>{' '}
          and is already installed. Its{' '}
          <External href={GOOGLE_RECORDER_URL}>language list</External> depends
          on the model: English, French, German and Japanese on Pixel 3 to 5a,
          plus Mandarin Chinese, Hindi, Italian and Spanish on Pixel 6 and
          later. If you use a non-Pixel Android phone, need SRT files, want
          to import recordings from other apps, or want local Knowledge Base
          search with no account, Blorple keeps the whole pipeline on your
          handset.
        </p>
        <p>
          Install the free MIT-licensed APK from the{' '}
          <Link href="/download">download page</Link>, download your speech
          model on Wi-Fi, and switch on{' '}
          <Link href="/blog/strict-offline-is-not-airplane-mode">
            Strict Offline Mode
          </Link>{' '}
          before recording.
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
