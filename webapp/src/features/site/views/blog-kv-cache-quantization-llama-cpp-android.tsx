import Link from 'next/link';
import { BlogArticle } from './blog';
import { FaqList, Prose } from '../page-parts';
import { JsonLd, faqPage } from '../structured-data';
import { GITHUB_REPO } from '../config';

const LLAMA_SERVER_URL =
  'https://github.com/ggml-org/llama.cpp/blob/master/tools/server/README.md';
const LLAMA_3B_CONFIG_URL = 'https://huggingface.co/unsloth/Llama-3.2-3B-Instruct/blob/main/config.json';
const ESTIMATOR_URL = `${GITHUB_REPO}/blob/main/lib/services/memory_estimator.dart`;
const CHAT_PROVIDER_URL = `${GITHUB_REPO}/blob/main/lib/features/chat/presentation/providers/chat_provider.dart`;

const FAQ = [
  {
    question: 'What does KV cache quantization do in llama.cpp?',
    answer:
      'It stores the context cache in fewer bits. With Q8_0 the cache takes about 53% of its F16 size, and with Q4_0 about 28%. The model weights are not changed.',
  },
  {
    question: 'Which KV cache type should I use on a phone?',
    answer:
      'Start with Q8_0. It nearly halves the cache and is the safe choice. Use Q4_0 only when memory is the problem, and check that answers still look right on your model.',
  },
  {
    question: 'Which llama.cpp flags set the KV cache type?',
    answer:
      'Use -ctk (--cache-type-k) for keys and -ctv (--cache-type-v) for values. Both default to f16. A quantized value cache needs flash attention, set with -fa.',
  },
  {
    question: 'Where do I change it in Blorple?',
    answer:
      'In the context window and KV cache sheet in chat settings. Blorple defaults to Q8_0 and offers F16, Q8_0 and Q4_0. Keys and values use the same type.',
  },
];

function External({ href, children }: { href: string; children: string }) {
  return (
    <a href={href} target="_blank" rel="noopener noreferrer">
      {children}
    </a>
  );
}

export function KvCacheQuantizationLlamaCppAndroidPost() {
  return (
    <BlogArticle
      path="/blog/kv-cache-quantization-llama-cpp-android"
      kicker="Models"
      muted="KV cache quantization in llama.cpp: "
      title="Q8_0 halves it, Q4_0 quarters it."
      breadcrumb="KV cache quantization on Android"
      lede="The KV cache is the memory a long chat adds on top of the model. Storing it as Q8_0 cuts it to 53% of F16, and Q4_0 to 28%. Here are the numbers for real models and the flags."
      published="2026-12-21"
      schemaTitle="KV Cache Quantization in llama.cpp: Q8_0 vs Q4_0 on a Phone"
      schemaDescription="What the llama.cpp KV cache is, how much memory F16, Q8_0 and Q4_0 use per model and context length, the -ctk and -ctv flags, and the Blorple setting."
      relatedPaths={[
        '/blog/local-llm-crashes-loading-model-android',
        '/blog/local-ai-4gb-ram-phone',
        '/blog/llama-cpp-android-app',
        '/blog/best-local-llm-8gb-android',
      ]}
      sources={[
        { label: 'llama.cpp server options (cache types, flash attention)', href: LLAMA_SERVER_URL },
        { label: 'Llama 3.2 3B model config', href: LLAMA_3B_CONFIG_URL },
        { label: 'Blorple memory estimator', href: ESTIMATOR_URL },
        { label: 'Blorple chat provider (KV cache setting)', href: CHAT_PROVIDER_URL },
      ]}
      ctaTitle="Set the cache once and forget it."
      ctaBody="Blorple is a free, MIT-licensed Android app with no account. Its context sheet shows the memory a setting will use before you load the model."
    >
      <JsonLd data={faqPage(FAQ)} />

      <Prose>
        <p>
          A model has two memory costs: its weights, which are fixed, and its
          KV cache, which grows with every token of the chat. On a phone the
          second one decides how long a conversation can get. Quantizing the
          cache is the cheapest way to shrink it.
        </p>

        <h2>How big is the KV cache?</h2>
        <p>
          Per token, it stores one key and one value for every layer and
          every key-value head. The formula is{' '}
          <code>2 × layers × KV heads × head size × bytes per value</code>.
          Llama 3.2 3B has 28 layers, 8 KV heads and a head size of 128,
          according to its{' '}
          <External href={LLAMA_3B_CONFIG_URL}>config</External>. At F16 (2
          bytes per value) that is 112 KiB for each token of context.
        </p>
      </Prose>

      <div className="table-wrap">
        <table className="data-table">
          <caption className="visually-hidden">
            KV cache size for Llama 3.2 3B by cache type and context length.
          </caption>
          <thead>
            <tr>
              <th scope="col">Context</th>
              <th scope="col">F16</th>
              <th scope="col">Q8_0</th>
              <th scope="col">Q4_0</th>
            </tr>
          </thead>
          <tbody>
            <tr>
              <th scope="row">4,096 tokens</th>
              <td>448 MiB</td>
              <td>238 MiB</td>
              <td>126 MiB</td>
            </tr>
            <tr>
              <th scope="row">8,192 tokens</th>
              <td>896 MiB</td>
              <td>476 MiB</td>
              <td>252 MiB</td>
            </tr>
            <tr>
              <th scope="row">32,768 tokens</th>
              <td>3.5 GiB</td>
              <td>1.9 GiB</td>
              <td>0.98 GiB</td>
            </tr>
          </tbody>
        </table>
      </div>

      <Prose>
        <p>
          Q8_0 stores 32 values in 34 bytes and Q4_0 in 18 bytes, against 64
          bytes at F16. That is where 53% and 28% come from. The same math is
          in Blorple&apos;s{' '}
          <External href={ESTIMATOR_URL}>memory estimator</External>.
        </p>
        <p>
          Models differ a lot. Qwen2.5 7B has only 4 KV heads, so its cache is
          56 KiB per token, half of Llama 3.2 3B. Qwen2.5 3B has 2 KV heads and
          costs 36 KiB per token. When you compare models for a small phone,
          look at the KV heads as well as the file size.
        </p>

        <h2>Which flags set it in llama.cpp?</h2>
        <p>
          The{' '}
          <External href={LLAMA_SERVER_URL}>llama.cpp server options</External>{' '}
          list the cache types. Keys use <code>-ctk</code> (
          <code>--cache-type-k</code>) and values use <code>-ctv</code> (
          <code>--cache-type-v</code>). The default for both is{' '}
          <code>f16</code>, and the allowed types include <code>q8_0</code> and{' '}
          <code>q4_0</code>. A quantized value cache needs flash attention,
          which is the <code>-fa</code> option, and its default is{' '}
          <code>auto</code>. A command that quantizes both caches looks like
          this:
        </p>
        <pre>
          <code>
            llama-server -m model.gguf -c 8192 -ctk q8_0 -ctv q8_0 -fa on
          </code>
        </pre>

        <h2>Q8_0 or Q4_0?</h2>
        <p>
          Use Q8_0 first. It nearly halves the cache and is the common safe
          choice, and it is Blorple&apos;s default. Q4_0 saves another half but
          rounds more, and how much that hurts depends on the model. Move to
          Q4_0 when memory is the only thing between you and a longer chat, and
          read a long answer or two to check it still holds together.
        </p>

        <h2>Where is the setting in Blorple?</h2>
        <p>
          Open chat settings and the context window and KV cache sheet. It
          offers F16, Q8_0 and Q4_0, defaults to Q8_0 and applies the same type
          to keys and values, as the{' '}
          <External href={CHAT_PROVIDER_URL}>chat provider code</External>{' '}
          shows. The sheet shows the memory the combination will need on your
          phone. If a load crashes, Blorple steps the cache down on its own, as
          described in{' '}
          <Link href="/blog/local-llm-crashes-loading-model-android">
            why local AI apps crash when loading a model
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
