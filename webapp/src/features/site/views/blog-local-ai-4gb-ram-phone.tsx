import Link from 'next/link';
import { BlogArticle } from './blog';
import { FaqList, Prose } from '../page-parts';
import { JsonLd, faqPage } from '../structured-data';
import { GITHUB_REPO } from '../config';

const ESTIMATOR_URL = `${GITHUB_REPO}/blob/main/lib/services/memory_estimator.dart`;
const LLAMA_1B_URL = 'https://huggingface.co/bartowski/Llama-3.2-1B-Instruct-GGUF';
const QWEN_1_5B_URL = 'https://huggingface.co/bartowski/Qwen2.5-1.5B-Instruct-GGUF';
const QWEN_3B_URL = 'https://huggingface.co/bartowski/Qwen2.5-3B-Instruct-GGUF';
const LLAMA_3B_URL = 'https://huggingface.co/bartowski/Llama-3.2-3B-Instruct-GGUF';

const FAQ = [
  {
    question: 'Can a 4 GB RAM phone run a local LLM?',
    answer:
      'Yes, a small one. Models of 1B to 1.5B parameters at Q4_K_M, with a context of 2,048 to 4,096 tokens, fit with room to spare. 3B models sit right at the limit and often fail.',
  },
  {
    question: 'Which model is best for 4 GB of RAM?',
    answer:
      'Start with Llama 3.2 1B Instruct (0.81 GB file). Step up to Qwen2.5 1.5B Instruct (0.99 GB) if the phone reports enough free memory. Both leave space for Android and your other apps.',
  },
  {
    question: 'Why does a 4 GB phone have less than 4 GB to use?',
    answer:
      'Android and its services use a large share before your app starts, and many phones report slightly under 4 GiB of total memory. Blorple budgets 45% to 55% of total RAM for a model, and less if free memory is low.',
  },
  {
    question: 'Should I use a 3B model with a short context?',
    answer:
      'Not on 4 GB. At 2,048 tokens the estimate for Qwen2.5 3B is about 2.1 GiB and for Llama 3.2 3B about 2.25 GiB, which is the whole budget. Pick a 1B or 1.5B model.',
  },
];

function External({ href, children }: { href: string; children: string }) {
  return (
    <a href={href} target="_blank" rel="noopener noreferrer">
      {children}
    </a>
  );
}

export function LocalAi4gbRamPhonePost() {
  return (
    <BlogArticle
      path="/blog/local-ai-4gb-ram-phone"
      kicker="Models"
      muted="Local AI on a 4 GB RAM phone: "
      title="stay at 1.5B parameters or below."
      breadcrumb="Local AI on a 4 GB RAM phone"
      lede="A 4 GB phone can run a local LLM if you pick a 1B or 1.5B model and keep the context short. Here are the memory numbers for four common models, and where 3B stops fitting."
      published="2026-12-21"
      schemaTitle="Local AI on a 4 GB RAM Phone: Which Models Fit"
      schemaDescription="Which local LLMs fit a 4 GB RAM Android phone. Estimated RAM for Llama 3.2 1B, Qwen2.5 1.5B and 3B and Llama 3.2 3B, and the budget Android leaves you."
      relatedPaths={[
        '/blog/best-local-llm-8gb-android',
        '/blog/how-much-storage-local-llm-android',
        '/blog/local-llm-crashes-loading-model-android',
        '/blog/run-gguf-models-on-android',
      ]}
      sources={[
        { label: 'Llama 3.2 1B Instruct GGUF files', href: LLAMA_1B_URL },
        { label: 'Qwen2.5 1.5B Instruct GGUF files', href: QWEN_1_5B_URL },
        { label: 'Qwen2.5 3B Instruct GGUF files', href: QWEN_3B_URL },
        { label: 'Llama 3.2 3B Instruct GGUF files', href: LLAMA_3B_URL },
        { label: 'Blorple memory estimator', href: ESTIMATOR_URL },
      ]}
      ctaTitle="Run a small model on a small phone."
      ctaBody="Blorple is a free, MIT-licensed Android app with no account. It labels each model as fitting, tight or too big for your phone before you download it."
    >
      <JsonLd data={faqPage(FAQ)} />

      <Prose>
        <p>
          A 4 GB phone is not a 4 GB budget. Android and its services take a
          big share before your app starts, so the model has about half of the
          total at most. That is enough for a 1B or 1.5B model, and not enough
          for a comfortable 3B.
        </p>

        <h2>How much RAM can a local model use on a 4 GB phone?</h2>
        <p>
          Blorple sorts phones into memory tiers and gives a model a share of
          total RAM, capped by what is free right now. The two tiers that a
          &quot;4 GB&quot; phone can land in are:
        </p>
      </Prose>

      <div className="table-wrap">
        <table className="data-table">
          <caption className="visually-hidden">
            Blorple memory tiers that apply to a 4 GB phone.
          </caption>
          <thead>
            <tr>
              <th scope="col">Tier</th>
              <th scope="col">Total RAM</th>
              <th scope="col">Share of RAM for a model</th>
              <th scope="col">Suggested context</th>
            </tr>
          </thead>
          <tbody>
            <tr>
              <th scope="row">Constrained</th>
              <td>Under 4 GiB</td>
              <td>45%</td>
              <td>2,048 tokens</td>
            </tr>
            <tr>
              <th scope="row">Entry</th>
              <td>4 to 6 GiB</td>
              <td>55%</td>
              <td>4,096 tokens</td>
            </tr>
          </tbody>
        </table>
      </div>

      <Prose>
        <p>
          Many phones sold as 4 GB report a little under 4 GiB to the system,
          which puts them in Constrained. A phone that reports 3.7 GiB gets a
          budget of about 1.67 GiB. A phone that reports a full 4 GiB gets 2.2
          GiB. The{' '}
          <External href={ESTIMATOR_URL}>formula is open source</External>.
        </p>

        <h2>Which models fit a 4 GB phone?</h2>
        <p>
          The estimate is weights plus context cache plus compute buffer, at a
          2,048-token context with a Q8_0 cache. File sizes are from the public
          GGUF repositories.
        </p>
      </Prose>

      <div className="table-wrap">
        <table className="data-table">
          <caption className="visually-hidden">
            Estimated RAM for four models on a 4 GB phone.
          </caption>
          <thead>
            <tr>
              <th scope="col">Model (Q4_K_M)</th>
              <th scope="col">File</th>
              <th scope="col">Estimated RAM</th>
              <th scope="col">Budget 2.2 GiB</th>
              <th scope="col">Budget 1.67 GiB</th>
            </tr>
          </thead>
          <tbody>
            <tr>
              <th scope="row">Llama 3.2 1B</th>
              <td>0.81 GB</td>
              <td>1.04 GiB</td>
              <td>Fits comfortably</td>
              <td>Fits comfortably</td>
            </tr>
            <tr>
              <th scope="row">Qwen2.5 1.5B</th>
              <td>0.99 GB</td>
              <td>1.24 GiB</td>
              <td>Fits comfortably</td>
              <td>Tight fit</td>
            </tr>
            <tr>
              <th scope="row">Qwen2.5 3B</th>
              <td>1.93 GB</td>
              <td>2.13 GiB</td>
              <td>High memory risk</td>
              <td>Exceeds safe RAM</td>
            </tr>
            <tr>
              <th scope="row">Llama 3.2 3B</th>
              <td>2.02 GB</td>
              <td>2.25 GiB</td>
              <td>High memory risk</td>
              <td>Exceeds safe RAM</td>
            </tr>
          </tbody>
        </table>
      </div>

      <Prose>
        <p>
          Two things stand out. First, the compute buffer is a fixed 0.25 to
          0.29 GiB for these models, because their vocabularies are large (128k
          to 152k tokens). That is a quarter of the total for a 1B model.
          Second, the context cache is small here. Qwen2.5 uses only 2
          key-value heads, so its cache is 28 to 36 KiB per token, against 112
          KiB for Llama 3.2 3B. Choose models with few key-value heads when
          memory is tight.
        </p>

        <h2>How do I get the most out of a 4 GB phone?</h2>
        <ul>
          <li>
            <strong>Stay at 2,048 to 4,096 tokens.</strong> Short chats do not
            need more, and every token costs cache memory.
          </li>
          <li>
            <strong>Keep the Q8_0 cache.</strong> It halves the cache against F16
            for almost no loss. See{' '}
            <Link href="/blog/kv-cache-quantization-llama-cpp-android">
              KV cache quantization
            </Link>
            .
          </li>
          <li>
            <strong>Close everything else.</strong> Free memory counts as much as
            total memory in the budget.
          </li>
          <li>
            <strong>Use a server for heavy work.</strong> Connect to Ollama or LM
            Studio on a computer and keep the phone as the screen. The{' '}
            <Link href="/blog/ollama-tailscale-android">Tailscale guide</Link>{' '}
            covers that setup.
          </li>
        </ul>
        <p>
          If a model closes the app while loading anyway, read{' '}
          <Link href="/blog/local-llm-crashes-loading-model-android">
            why local AI apps crash when they load a model
          </Link>
          . For the next step up in RAM, see the{' '}
          <Link href="/blog/best-local-llm-8gb-android">8 GB model list</Link>.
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
