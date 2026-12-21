import Link from 'next/link';
import { BlogArticle } from './blog';
import { FaqList, Prose } from '../page-parts';
import { JsonLd, faqPage } from '../structured-data';

const OLLAMA_DOWNLOAD_URL = 'https://ollama.com/download';
const OLLAMA_REPO_URL = 'https://github.com/ollama/ollama';
const TERMUX_URL = 'https://termux.dev/en/';

const FAQ = [
  {
    question: 'Is there an Ollama app for Android?',
    answer:
      'Not from Ollama. Its download page lists macOS, Linux and Windows. You can still use Ollama from an Android phone in two ways: run a community build inside Termux, or run Ollama on a computer and connect to it over your network.',
  },
  {
    question: 'Can I run Ollama on my phone without a computer?',
    answer:
      'Yes, through Termux, but it is a community route, not an official one. For most phones, loading a GGUF model directly in Blorple needs no second background program and is simpler.',
  },
  {
    question: 'Can I use Ollama on my PC from my Android phone?',
    answer:
      'Yes. Ollama listens on 127.0.0.1:11434 by default, which hides it from other devices, so you have to expose it on your network first. Then add the computer’s address in Blorple as an Ollama host. Only do this on a network you trust.',
  },
  {
    question: 'Which way is best?',
    answer:
      'Use a built-in GGUF model if the model fits your phone. Use Ollama on a computer when the model is too big for the phone. Use Termux only if you already depend on Ollama Modelfiles or want other command-line tools to share the model.',
  },
];

function External({ href, children }: { href: string; children: string }) {
  return (
    <a href={href} target="_blank" rel="noopener noreferrer">
      {children}
    </a>
  );
}

export function OllamaForAndroidPost() {
  return (
    <BlogArticle
      path="/blog/ollama-for-android"
      kicker="Servers"
      muted="Ollama for Android: "
      title="there is no app, but three ways in."
      breadcrumb="Ollama for Android"
      lede="Ollama has no Android app. You can run a community build in Termux, use Ollama on your computer from the phone, or skip it and run a GGUF model in Blorple. Here is how to choose."
      published="2026-12-21"
      schemaTitle="Ollama for Android: No App, Three Ways to Use It"
      schemaDescription="Ollama has no official Android app. Three ways to use Ollama on an Android phone: Termux, your computer over Wi-Fi, or a built-in GGUF model in Blorple."
      relatedPaths={[
        '/blog/ollama-on-android-termux',
        '/blog/use-pc-ollama-lm-studio-from-android',
        '/blog/run-gguf-models-on-android',
        '/blog/best-local-llm-8gb-android',
      ]}
      sources={[
        { label: 'Ollama download page', href: OLLAMA_DOWNLOAD_URL },
        { label: 'Ollama repository', href: OLLAMA_REPO_URL },
        { label: 'Termux', href: TERMUX_URL },
      ]}
      ctaTitle="Use Ollama from your phone, or skip it."
      ctaBody="Blorple is a free, MIT-licensed Android app with no account. It connects to Ollama, LM Studio or any OpenAI-compatible server, and runs GGUF models on the phone itself."
    >
      <JsonLd data={faqPage(FAQ)} />

      <Prose>
        <p>
          There is no Ollama app for Android. The{' '}
          <External href={OLLAMA_DOWNLOAD_URL}>Ollama download page</External>{' '}
          lists macOS, Linux and Windows, and nothing else. People still run
          Ollama with an Android phone, in three ways.
        </p>

        <h2>Which way of using Ollama on Android fits you?</h2>
      </Prose>

      <div className="table-wrap">
        <table className="data-table">
          <caption className="visually-hidden">
            Three ways to use Ollama with an Android phone.
          </caption>
          <thead>
            <tr>
              <th scope="col">Way</th>
              <th scope="col">Where the model runs</th>
              <th scope="col">Pick it when</th>
              <th scope="col">Catch</th>
            </tr>
          </thead>
          <tbody>
            <tr>
              <th scope="row">Ollama on your computer</th>
              <td>Your PC or Mac</td>
              <td>The model is too big for the phone</td>
              <td>Needs the same network, and the computer on</td>
            </tr>
            <tr>
              <th scope="row">Ollama in Termux</th>
              <td>The phone</td>
              <td>You rely on Modelfiles or share one model across tools</td>
              <td>Community build, extra background process</td>
            </tr>
            <tr>
              <th scope="row">GGUF model in Blorple</th>
              <td>The phone</td>
              <td>You want the simplest setup, offline</td>
              <td>The model has to fit your phone&apos;s RAM</td>
            </tr>
          </tbody>
        </table>
      </div>

      <Prose>
        <h2>How do I use Ollama on my computer from Android?</h2>
        <p>
          This is the way for big models. Ollama binds to{' '}
          <code>127.0.0.1:11434</code> by default, so your phone cannot see it
          until you expose it on your network. Then you add the computer&apos;s
          address in Blorple as an Ollama host. The full steps, including the
          firewall and Tailscale options, are in{' '}
          <Link href="/blog/use-pc-ollama-lm-studio-from-android">
            use your PC&apos;s Ollama or LM Studio from Android
          </Link>
          . Only expose the port on a network you trust.
        </p>

        <h2>Can Ollama run inside Termux?</h2>
        <p>
          Yes. <External href={TERMUX_URL}>Termux</External> is a terminal and
          Linux environment for Android, and community builds of Ollama run in
          it. Keep the server on <code>127.0.0.1:11434</code> and point Blorple
          at that address. Because it is a community build, expect to fix
          things yourself. The{' '}
          <Link href="/blog/ollama-on-android-termux">
            Termux Ollama guide
          </Link>{' '}
          has the four connection steps.
        </p>

        <h2>Do I need Ollama at all?</h2>
        <p>
          Often not. Blorple loads GGUF files straight into the app with
          llama.cpp, so there is no server and no second program to keep
          alive. If the model fits, this is the simplest of the three. Check{' '}
          <Link href="/blog/best-local-llm-8gb-android">
            which models fit an 8 GB phone
          </Link>{' '}
          and <Link href="/blog/run-gguf-models-on-android">how to load a GGUF file</Link>.
        </p>
        <p>
          We have not benchmarked Ollama in Termux against Blorple&apos;s
          built-in runtime, so we will not claim one is faster.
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
