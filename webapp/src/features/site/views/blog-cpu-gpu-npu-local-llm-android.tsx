import Link from 'next/link';
import { BlogArticle } from './blog';
import { FaqList, Prose } from '../page-parts';
import { JsonLd, faqPage } from '../structured-data';
import { GITHUB_REPO } from '../config';

const LITERT_URL = 'https://developers.google.com/edge/litert-lm/overview';
const NPU_STUDY_URL = 'https://arxiv.org/html/2605.27435';
const SNAPDRAGON_URL =
  'https://github.com/ggml-org/llama.cpp/tree/master/docs/backend/snapdragon';
const DECISION_URL = `${GITHUB_REPO}/blob/main/docs/GPU_AND_NPU.md`;
const PIXEL_URL = `${GITHUB_REPO}/blob/main/docs/DEVICE_COMPATIBILITY.md`;

const FAQ = [
  {
    question: 'Is the GPU faster than the CPU for a local LLM on Android?',
    answer:
      'For reading a long prompt, often by a lot. For writing the reply, often only a little. In Google’s LiteRT-LM figures for Gemma 4 E2B on a Galaxy S26 Ultra, the GPU read the prompt almost seven times as fast as the CPU and wrote the reply about 11% faster.',
  },
  {
    question: 'Does Blorple use the NPU?',
    answer:
      'Only for LiteRT-LM models that were compiled for your chip, and only if you choose NPU. GGUF models run on the CPU, or on the GPU through Vulkan if you choose it.',
  },
  {
    question: 'Why does my model write nonsense on the GPU?',
    answer:
      'Some phone GPU drivers calculate wrong results without reporting an error. Switch the model back to CPU. The comparison in Blorple asks a question with a known answer first, so a broken driver shows up next to its speed.',
  },
  {
    question: 'What happens if a model does not load on the GPU?',
    answer:
      'From 1.0.69, Blorple loads it on the CPU in the same step, so you still get your answer.',
  },
  {
    question: 'Why does my phone get slower after a few replies?',
    answer:
      'Heat. The phone lowers its clock speed to cool down. Compare the slowest round with the median: a large gap means the phone was slowing down.',
  },
];

function External({ href, children }: { href: string; children: string }) {
  return (
    <a href={href} target="_blank" rel="noopener noreferrer">
      {children}
    </a>
  );
}

export function CpuGpuNpuLocalLlmAndroidPost() {
  return (
    <BlogArticle
      path="/blog/cpu-gpu-npu-local-llm-android"
      kicker="Guide"
      muted="CPU, GPU or NPU for a local LLM on Android: "
      title="which one is faster on your phone?"
      breadcrumb="CPU, GPU or NPU on Android"
      lede="The GPU reads your prompt much faster and writes the reply only a little faster. The CPU works on every phone. The NPU helps less than its name suggests. Here are the numbers, and a five-minute test for your own phone."
      published="2026-12-28"
      schemaTitle="CPU, GPU or NPU for a Local LLM on Android: Which Is Faster?"
      schemaDescription="Measured CPU, GPU and NPU figures for local LLMs on Android phones, why GGUF models default to the CPU, and how to compare the processors on your own phone."
      relatedPaths={[
        '/blog/pixel-10-llama-cpp-benchmark',
        '/blog/litertlm-vs-gguf',
        '/blog/how-we-benchmark-on-real-phones',
        '/blog/best-local-llm-8gb-android',
      ]}
      sources={[
        { label: 'LiteRT-LM overview and benchmarks, Google AI Edge', href: LITERT_URL },
        { label: 'llama.cpp on a Snapdragon NPU, 2026 study (arXiv:2605.27435)', href: NPU_STUDY_URL },
        { label: 'llama.cpp Snapdragon backend documentation', href: SNAPDRAGON_URL },
        { label: 'Blorple: CPU, GPU and NPU decision', href: DECISION_URL },
        { label: 'Blorple: Pixel 10 measurements', href: PIXEL_URL },
      ]}
      ctaTitle="Find out which processor your phone likes."
      ctaBody="Blorple is a free, MIT-licensed Android app with no account. Download a small model, run the comparison, and keep the faster setting."
    >
      <JsonLd data={faqPage(FAQ)} />

      <Prose>
        <p>
          You load a local LLM on your Android phone, find a switch that says
          CPU, GPU and NPU, and pick GPU because it sounds fastest. Sometimes
          that is right. Sometimes the model gets no faster, crashes, or
          answers in nonsense.
        </p>
        <p>
          The switch makes more sense once you split a reply into two jobs. The
          model first <strong>reads</strong> your prompt, then{' '}
          <strong>writes</strong> the answer one token at a time. Processors are
          good at different halves.
        </p>

        <h2>CPU vs GPU: the GPU wins the wait, not the writing</h2>
        <p>
          Google publishes figures for its{' '}
          <External href={LITERT_URL}>LiteRT-LM runtime</External>. This is
          Gemma 4 E2B on a Galaxy S26 Ultra:
        </p>
        <table>
          <thead>
            <tr>
              <th>Processor</th>
              <th>Reads the prompt</th>
              <th>Writes the reply</th>
              <th>First word after</th>
              <th>Memory</th>
            </tr>
          </thead>
          <tbody>
            <tr>
              <td>CPU</td>
              <td>557 tokens/s</td>
              <td>47 tokens/s</td>
              <td>1.8 s</td>
              <td>1,733 MB</td>
            </tr>
            <tr>
              <td>GPU</td>
              <td>3,808 tokens/s</td>
              <td>52 tokens/s</td>
              <td>0.3 s</td>
              <td>676 MB</td>
            </tr>
          </tbody>
        </table>
        <p>
          Reading is almost seven times as fast. Writing gains about 11%. So the
          GPU pays off when the prompt is long: a PDF, a pasted email thread, a
          chat with fifty messages. For &ldquo;write me a birthday text&rdquo;
          you would hardly notice.
        </p>

        <h2>Is the NPU faster? Less than you would think</h2>
        <p>
          The NPU is the part of the chip built for AI, so it should win. A{' '}
          <External href={NPU_STUDY_URL}>2026 study</External> tested llama.cpp
          on the NPU of a Snapdragon 8 Gen 3:
        </p>
        <ul>
          <li>Whole replies were written 1.05 to 1.20 times as fast as on the CPU.</li>
          <li>
            Reading the prompt was slower. The main calculation took 1.27 to
            1.62 times as long.
          </li>
          <li>
            With a 3B model fully on the NPU, the battery drained 22% to 51%
            faster.
          </li>
        </ul>
        <p>
          It also needs a separate library for each chip generation, and{' '}
          <External href={SNAPDRAGON_URL}>llama.cpp&apos;s version</External>{' '}
          covers Snapdragon only. That is why we decided{' '}
          <External href={DECISION_URL}>not to build our own NPU code</External>.
          Google&apos;s runtime can use an NPU when the model file was compiled
          for your exact chip, and Blorple lets you choose that.
        </p>

        <h2>Why GGUF models use the CPU by default</h2>
        <p>
          GGUF files run through llama.cpp. Its route to a phone&apos;s GPU is
          Vulkan, and the quality of Vulkan drivers differs from phone to phone.
          Some crash. Others run fast and write garbage, which is worse, because
          nothing tells you it is broken.
        </p>
        <p>
          The CPU has no such problem, and for small models it is quick enough.
          We measured these on a{' '}
          <External href={PIXEL_URL}>Pixel 10</External>, CPU only:
        </p>
        <table>
          <thead>
            <tr>
              <th>Model (Q4_K_M)</th>
              <th>Tokens per second</th>
            </tr>
          </thead>
          <tbody>
            <tr>
              <td>SmolLM2 360M</td>
              <td>27.6</td>
            </tr>
            <tr>
              <td>Llama 3.2 1B</td>
              <td>19.4</td>
            </tr>
            <tr>
              <td>Qwen3 0.6B</td>
              <td>18.8</td>
            </tr>
            <tr>
              <td>Gemma 3 1B</td>
              <td>18.3</td>
            </tr>
            <tr>
              <td>Qwen3 1.7B</td>
              <td>14.9</td>
            </tr>
          </tbody>
        </table>
        <p>
          All five write faster than most people read. More detail is in the{' '}
          <Link href="/blog/pixel-10-llama-cpp-benchmark">
            Pixel 10 benchmark
          </Link>
          .
        </p>

        <h2>Which one should you pick?</h2>
        <table>
          <thead>
            <tr>
              <th>You have</th>
              <th>Start with</th>
              <th>Why</th>
            </tr>
          </thead>
          <tbody>
            <tr>
              <td>A GGUF model</td>
              <td>CPU</td>
              <td>Works on every 64-bit phone</td>
            </tr>
            <tr>
              <td>A .litertlm model</td>
              <td>GPU</td>
              <td>Shorter wait, and it falls back to the CPU</td>
            </tr>
            <tr>
              <td>A .litertlm model made for your chip</td>
              <td>NPU, then compare</td>
              <td>The result depends on the model and the chip</td>
            </tr>
            <tr>
              <td>Long documents</td>
              <td>GPU, then compare</td>
              <td>Reading is where the GPU is ahead</td>
            </tr>
          </tbody>
        </table>
        <p>
          Not sure which file type you have? See{' '}
          <Link href="/blog/litertlm-vs-gguf">LiteRT-LM vs GGUF</Link>.
        </p>

        <h2>Test CPU vs GPU on your own phone</h2>
        <p>
          Somebody else&apos;s phone can only give you a guess. Blorple 1.0.69
          has a comparison built in:
        </p>
        <ol>
          <li>Download a small model from the Model Store.</li>
          <li>
            Open <strong>Settings</strong>, then{' '}
            <strong>System, Benchmark &amp; Updates</strong>, then{' '}
            <strong>Inference Benchmark</strong>.
          </li>
          <li>
            Tap <strong>Compare CPU and GPU</strong> and leave the app open.
          </li>
        </ol>
        <p>
          It loads the model on each processor and first asks for the capital of
          France. If the answer is wrong, you see that next to the speed. Then it
          runs three rounds and shows the median speed, the slowest round, the
          wait for the first word, memory use and battery temperature. Your chat
          settings are put back afterwards.
        </p>
        <p>
          Look at two things. If the GPU&apos;s first word comes much sooner and
          its answer is right, use the GPU for documents. If the slowest round is
          far below the median, your phone is getting warm, and a smaller model
          will help more than another processor.
        </p>
        <p>
          The result stays on your phone. You can copy it as a report and{' '}
          <External href={`${GITHUB_REPO}/issues/new/choose`}>
            share it with us
          </External>
          ; we would most like to see Snapdragon, Exynos and Dimensity phones.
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
