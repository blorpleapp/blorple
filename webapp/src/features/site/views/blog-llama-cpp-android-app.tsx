import Link from 'next/link';
import { BlogArticle } from './blog';
import { FaqList, Prose } from '../page-parts';
import { JsonLd, faqPage } from '../structured-data';

const ANDROID_DOC_URL =
  'https://github.com/ggml-org/llama.cpp/blob/master/docs/android.md';
const LLAMA_CPP_URL = 'https://github.com/ggml-org/llama.cpp';
const ARM_AI_CHAT_URL =
  'https://play.google.com/store/apps/details?id=com.arm.aichat';

const FAQ = [
  {
    question: 'Can llama.cpp run on Android?',
    answer:
      'Yes. The llama.cpp project documents two routes: an Android Studio sample app in examples/llama.android, and a command-line build inside Termux. Neither gives you a finished chat app on its own.',
  },
  {
    question: 'Is there a llama.cpp app for Android?',
    answer:
      'Yes, several. The llama.cpp Android guide points to Arm AI Chat on Google Play. Blorple is another: a free, MIT-licensed app that runs GGUF models with llama.cpp and also connects to Ollama, LM Studio and other servers.',
  },
  {
    question: 'Do I need Termux to run llama.cpp on my phone?',
    answer:
      'Only if you want the command line. An app that bundles llama.cpp needs no Termux, no compiler and no build step.',
  },
  {
    question: 'How fast is llama.cpp on a phone?',
    answer:
      'It depends on the phone, the model size and the quantization. We measured one device in our Pixel 10 write-up, and we do not claim that number holds for other phones.',
  },
];

function External({ href, children }: { href: string; children: string }) {
  return (
    <a href={href} target="_blank" rel="noopener noreferrer">
      {children}
    </a>
  );
}

export function LlamaCppAndroidAppPost() {
  return (
    <BlogArticle
      path="/blog/llama-cpp-android-app"
      kicker="Guide"
      muted="llama.cpp on Android: "
      title="build it yourself, or use an app."
      breadcrumb="llama.cpp on Android"
      lede="llama.cpp runs on Android two ways: build it from source, or use an app that already bundles it. Here is what each route costs you, from the project's own Android guide."
      published="2026-12-21"
      schemaTitle="llama.cpp on Android: Build It Yourself or Use an App"
      schemaDescription="How to run llama.cpp on an Android phone: the Android Studio sample, a Termux command-line build, or an app that bundles llama.cpp like Blorple."
      relatedPaths={[
        '/blog/pixel-10-llama-cpp-benchmark',
        '/blog/run-gguf-models-on-android',
        '/blog/best-local-llm-8gb-android',
        '/blog/ollama-for-android',
      ]}
      sources={[
        { label: 'llama.cpp Android guide', href: ANDROID_DOC_URL },
        { label: 'llama.cpp repository', href: LLAMA_CPP_URL },
        { label: 'Arm AI Chat on Google Play', href: ARM_AI_CHAT_URL },
      ]}
      ctaTitle="Run llama.cpp on your phone without building it."
      ctaBody="Blorple is a free, MIT-licensed Android app with no account. Load a GGUF model and chat offline, or connect to Ollama and LM Studio."
    >
      <JsonLd data={faqPage(FAQ)} />

      <Prose>
        <p>
          llama.cpp runs on Android, but it ships as source code, not as an
          app. The project&apos;s own{' '}
          <External href={ANDROID_DOC_URL}>Android guide</External> describes
          two routes, and then points to a finished app for everyone who just
          wants to chat.
        </p>

        <h2>What are the ways to run llama.cpp on Android?</h2>
      </Prose>

      <div className="table-wrap">
        <table className="data-table">
          <caption className="visually-hidden">
            Ways to run llama.cpp on an Android phone.
          </caption>
          <thead>
            <tr>
              <th scope="col">Route</th>
              <th scope="col">What you do</th>
              <th scope="col">What you get</th>
            </tr>
          </thead>
          <tbody>
            <tr>
              <th scope="row">Android Studio sample</th>
              <td>
                Import <code>examples/llama.android</code>, sync Gradle, build
              </td>
              <td>A minimal chat app and a library to build your own</td>
            </tr>
            <tr>
              <th scope="row">Termux command line</th>
              <td>Install git and cmake, build with CMake, download a GGUF</td>
              <td>The llama.cpp command-line tools on the phone</td>
            </tr>
            <tr>
              <th scope="row">An app that bundles it</th>
              <td>Install, download a model, chat</td>
              <td>A finished chat screen, with no build step</td>
            </tr>
          </tbody>
        </table>
      </div>

      <Prose>
        <h2>Do I need to build llama.cpp to use it on my phone?</h2>
        <p>
          No. Building is for developers who want the command line or want to
          embed llama.cpp in their own app. The Termux route needs a terminal,
          a compiler toolchain and patience on a phone keyboard. The Android
          Studio route needs a computer and a USB cable.
        </p>
        <p>
          If you only want to run a GGUF model, an app is the shorter path.
          The llama.cpp guide itself recommends{' '}
          <External href={ARM_AI_CHAT_URL}>Arm AI Chat</External> for a
          production-ready experience.
        </p>

        <h2>Where does Blorple fit?</h2>
        <p>
          Blorple is one of those apps. It runs GGUF models through llama.cpp,
          with no account and no sign-in, and it also runs LiteRT-LM models
          and connects to Ollama, LM Studio and OpenAI-compatible servers. That
          makes it a good fit if you want local models and a server in one
          place. If you only want the plainest llama.cpp front end, Arm AI Chat
          is also a fair choice.
        </p>
        <p>
          To load your own file, read{' '}
          <Link href="/blog/run-gguf-models-on-android">
            how to run GGUF models on Android
          </Link>
          . To see what fits, read{' '}
          <Link href="/blog/best-local-llm-8gb-android">
            the 8 GB model guide
          </Link>
          .
        </p>

        <h2>How fast is llama.cpp on a phone?</h2>
        <p>
          It depends on the chip, the model and the quantization. We timed one
          phone and wrote down the method in the{' '}
          <Link href="/blog/pixel-10-llama-cpp-benchmark">
            Pixel 10 llama.cpp benchmark
          </Link>
          . Treat that as one data point. We have not run the same test on
          other phones, so we will not give a general speed.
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
