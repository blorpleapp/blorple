import Link from 'next/link';
import { BlogArticle } from './blog';
import { FaqList, Prose } from '../page-parts';
import { JsonLd, faqPage } from '../structured-data';
import { GITHUB_REPO } from '../config';

const LMKD_URL = 'https://source.android.com/docs/core/perf/lmkd';
const LLAMA_SERVER_URL =
  'https://github.com/ggml-org/llama.cpp/blob/master/tools/server/README.md';
const LLAMA_3B_CONFIG_URL = 'https://huggingface.co/unsloth/Llama-3.2-3B-Instruct/blob/main/config.json';
const GUARD_URL = `${GITHUB_REPO}/blob/main/lib/services/load_recovery_guard.dart`;
const ESTIMATOR_URL = `${GITHUB_REPO}/blob/main/lib/services/memory_estimator.dart`;

const FAQ = [
  {
    question: 'Why does my local AI app close when I load a model?',
    answer:
      'Android’s low memory killer ended it. The model, its context cache and its working buffers needed more RAM than the phone could give, and Android removes the process without an error message.',
  },
  {
    question: 'Is it the model file or the context size?',
    answer:
      'Often the context size. The context cache grows with every token of context you allow. A model that loads at 2,048 tokens can crash at 32,768 because the cache alone needs more memory than the file.',
  },
  {
    question: 'What should I change first?',
    answer:
      'Lower the context window, then switch the context cache from F16 to Q8_0, then pick a smaller file. Close other apps before you retry.',
  },
  {
    question: 'Does Blorple recover from a load crash?',
    answer:
      'Yes. It writes a note before each native load. If the app dies mid-load, the next load of that model starts with a smaller context, a smaller cache type and the CPU, and tells you what it changed.',
  },
];

function External({ href, children }: { href: string; children: string }) {
  return (
    <a href={href} target="_blank" rel="noopener noreferrer">
      {children}
    </a>
  );
}

export function LocalLlmCrashesLoadingModelAndroidPost() {
  return (
    <BlogArticle
      path="/blog/local-llm-crashes-loading-model-android"
      kicker="Models"
      muted="Why a local AI app crashes when it loads a model: "
      title="it is usually the context, not the file."
      breadcrumb="Local LLM crashes when loading a model"
      lede="The app closes, no error, and you are back on the home screen. Android ran out of memory and killed it. The cause is usually the context cache, and there is a fix order that works."
      published="2026-12-21"
      schemaTitle="Why Local LLM Apps Crash When Loading a Model on Android"
      schemaDescription="A local LLM app that closes while loading a model ran out of RAM. The three memory costs, the context cache math, a fix order, and how Blorple recovers."
      relatedPaths={[
        '/blog/kv-cache-quantization-llama-cpp-android',
        '/blog/local-ai-4gb-ram-phone',
        '/blog/best-local-llm-8gb-android',
        '/blog/run-gguf-models-on-android',
      ]}
      sources={[
        { label: 'Android low memory killer daemon (lmkd)', href: LMKD_URL },
        { label: 'llama.cpp server options', href: LLAMA_SERVER_URL },
        { label: 'Llama 3.2 3B model config', href: LLAMA_3B_CONFIG_URL },
        { label: 'Blorple load recovery guard', href: GUARD_URL },
        { label: 'Blorple memory estimator', href: ESTIMATOR_URL },
      ]}
      ctaTitle="Load big models without the crash."
      ctaBody="Blorple is a free, MIT-licensed Android app with no account. It estimates memory before a model loads and lowers its own limits after a crash."
    >
      <JsonLd data={faqPage(FAQ)} />

      <Prose>
        <p>
          You tap a model, the progress bar moves, and the app vanishes. No
          message. That is how Android handles a process that asks for too much
          memory: the{' '}
          <External href={LMKD_URL}>low memory killer daemon</External> ends it
          to protect the phone. Your app did not hit a bug. It hit a limit.
        </p>

        <h2>What three things use RAM when a model loads?</h2>
      </Prose>

      <div className="table-wrap">
        <table className="data-table">
          <caption className="visually-hidden">
            The three memory costs of loading a local model.
          </caption>
          <thead>
            <tr>
              <th scope="col">Cost</th>
              <th scope="col">What sets it</th>
              <th scope="col">Llama 3.2 3B, Q4_K_M, 8,192 tokens</th>
            </tr>
          </thead>
          <tbody>
            <tr>
              <th scope="row">Weights</th>
              <td>The model file</td>
              <td>1.88 GiB</td>
            </tr>
            <tr>
              <th scope="row">Context cache (KV)</th>
              <td>Layers, KV heads, head size, context length, cache type</td>
              <td>0.88 GiB at F16</td>
            </tr>
            <tr>
              <th scope="row">Compute buffer</th>
              <td>Vocabulary size and batch size</td>
              <td>About 0.25 GiB</td>
            </tr>
            <tr>
              <th scope="row">Total</th>
              <td></td>
              <td>About 3.0 GiB</td>
            </tr>
          </tbody>
        </table>
      </div>

      <Prose>
        <p>
          The cache numbers follow from the model&apos;s published config: 28
          layers, 8 key-value heads and a head size of 128, which is{' '}
          <External href={LLAMA_3B_CONFIG_URL}>in its config.json</External>.
          Each token of context adds 112 KiB at F16, so 8,192 tokens is 896
          MiB. The formula is the one Blorple&apos;s{' '}
          <External href={ESTIMATOR_URL}>memory estimator</External> uses before
          a load.
        </p>

        <h2>Why does a bigger context crash a model that fits?</h2>
        <p>
          The cache is a multiplier, and it scales with context. If you set no
          context, llama.cpp&apos;s own tools{' '}
          <External href={LLAMA_SERVER_URL}>default to the length stored in the model</External>.
          Llama 3.2 3B declares 131,072 tokens, and at 112 KiB each that is 14
          GiB of cache for a model whose file is 2 GB. A phone with 6 GB of RAM
          cannot do it, and Android ends the process.
        </p>
        <p>
          That is why the same file loads at 4,096 tokens and dies at 32,768.
          The file did not change. The cache did.
        </p>

        <h2>What do I change first?</h2>
        <ol>
          <li>
            <strong>Lower the context window.</strong> Go to 4,096 tokens. Most
            chats never need more.
          </li>
          <li>
            <strong>Quantize the cache.</strong> Q8_0 stores the cache in about
            53% of the F16 space, and Q4_0 in about 28%. See{' '}
            <Link href="/blog/kv-cache-quantization-llama-cpp-android">
              KV cache quantization on a phone
            </Link>
            .
          </li>
          <li>
            <strong>Pick a smaller file.</strong> Q4_K_M instead of Q8_0 saves
            about 40% of the weights.
          </li>
          <li>
            <strong>Close other apps.</strong> A browser with many tabs holds a
            lot of RAM that the model could use.
          </li>
          <li>
            <strong>Try the CPU.</strong> Some GPU drivers crash on large
            allocations, and the CPU path avoids them at a speed cost.
          </li>
        </ol>

        <h2>What does Blorple do after a crash?</h2>
        <p>
          Before every native load, Blorple writes a small note to disk. If the
          app is killed in the middle, the note is still there on the next
          start. The next load of that model steps down: context to the next
          lower of 16,384, 8,192, 4,096, 2,048 and 1,024; cache type from F16 to
          Q8_0 to Q4_0; and the device to the CPU. It remembers the safe limit
          for that model and shows a message saying what it lowered. The code
          is in the{' '}
          <External href={GUARD_URL}>load recovery guard</External>.
        </p>
        <p>
          Blorple&apos;s context sheet also compares the estimate with your
          phone&apos;s memory and labels the result: fits comfortably, tight
          fit, high memory risk or exceeds safe RAM. Your phone&apos;s RAM size
          decides what is realistic; the{' '}
          <Link href="/blog/local-ai-4gb-ram-phone">4 GB phone guide</Link> and
          the <Link href="/blog/best-local-llm-8gb-android">8 GB model list</Link>{' '}
          show which models fit.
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
