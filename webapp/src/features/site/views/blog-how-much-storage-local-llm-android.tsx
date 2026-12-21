import Link from 'next/link';
import { BlogArticle } from './blog';
import { FaqList, Prose } from '../page-parts';
import { JsonLd, faqPage } from '../structured-data';
import { GITHUB_REPO } from '../config';

const STORAGE_URL = `${GITHUB_REPO}/blob/main/lib/services/model_storage_service.dart`;
const DOWNLOAD_URL = `${GITHUB_REPO}/blob/main/lib/services/model_download_service.dart`;
const LLAMA_3B_URL = 'https://huggingface.co/bartowski/Llama-3.2-3B-Instruct-GGUF';
const QWEN_7B_URL = 'https://huggingface.co/bartowski/Qwen2.5-7B-Instruct-GGUF';
const QWEN_3B_URL = 'https://huggingface.co/bartowski/Qwen2.5-3B-Instruct-GGUF';

const FAQ = [
  {
    question: 'How much storage does a local LLM need on Android?',
    answer:
      'About 0.6 to 0.65 GB per billion parameters at the common Q4_K_M setting. A 1B model is under 1 GB, a 3B model is about 2 GB and a 7B model is about 4.7 GB.',
  },
  {
    question: 'How much free space do I need to download a model?',
    answer:
      'More than the file itself. Blorple refuses a download unless free storage is at least 1.15 times the model size, because it keeps room to verify the file before it is moved into place.',
  },
  {
    question: 'Does importing a GGUF from my downloads folder use double the space?',
    answer:
      'Yes, until you delete the original. Blorple copies the picked file into its own storage so the access permission cannot expire. The copy and the original both count.',
  },
  {
    question: 'Do models disappear when I uninstall the app?',
    answer:
      'Yes. Models live in the app’s private folder, and Android removes that folder with the app. Keep a copy of any GGUF you cannot easily download again.',
  },
];

function External({ href, children }: { href: string; children: string }) {
  return (
    <a href={href} target="_blank" rel="noopener noreferrer">
      {children}
    </a>
  );
}

export function HowMuchStorageLocalLlmAndroidPost() {
  return (
    <BlogArticle
      path="/blog/how-much-storage-local-llm-android"
      kicker="Models"
      muted="How much storage does a local LLM need on Android? "
      title="About 0.6 GB per billion parameters."
      breadcrumb="Storage for local LLMs on Android"
      lede="A 1B model is under 1 GB, a 3B model is about 2 GB, a 7B model is about 4.7 GB. Here are the real file sizes by quantization, and the free space you need on top."
      published="2026-12-21"
      schemaTitle="How Much Storage Does a Local LLM Need on Android?"
      schemaDescription="Real GGUF file sizes for 1B, 3B and 7B models at Q4_K_M, Q5_K_M and Q8_0, the free space a download needs, and why imports use double."
      relatedPaths={[
        '/blog/run-gguf-models-on-android',
        '/blog/best-local-llm-8gb-android',
        '/blog/local-ai-4gb-ram-phone',
        '/blog/gguf-vs-cactus-bundles',
      ]}
      sources={[
        { label: 'Llama 3.2 3B Instruct GGUF files (Hugging Face)', href: LLAMA_3B_URL },
        { label: 'Qwen2.5 3B Instruct GGUF files', href: QWEN_3B_URL },
        { label: 'Qwen2.5 7B Instruct GGUF files', href: QWEN_7B_URL },
        { label: 'Blorple model storage service', href: STORAGE_URL },
        { label: 'Blorple model download service', href: DOWNLOAD_URL },
      ]}
      ctaTitle="Check the size before you download."
      ctaBody="Blorple is a free, MIT-licensed Android app with no account. It shows the file size, checks your free space and verifies the download before the model is used."
    >
      <JsonLd data={faqPage(FAQ)} />

      <Prose>
        <p>
          A local model is one big file. At the usual 4-bit setting it takes
          about 0.6 to 0.65 GB for every billion parameters, so you can guess
          the size from the name. The exact numbers below come from the public
          GGUF files on Hugging Face.
        </p>

        <h2>How big is a model at Q4_K_M?</h2>
      </Prose>

      <div className="table-wrap">
        <table className="data-table">
          <caption className="visually-hidden">
            GGUF file sizes at Q4_K_M for common phone-sized models.
          </caption>
          <thead>
            <tr>
              <th scope="col">Model</th>
              <th scope="col">File at Q4_K_M</th>
              <th scope="col">Roughly</th>
            </tr>
          </thead>
          <tbody>
            <tr>
              <th scope="row">Llama 3.2 1B Instruct</th>
              <td>0.81 GB</td>
              <td>Under 1 GB</td>
            </tr>
            <tr>
              <th scope="row">Qwen2.5 1.5B Instruct</th>
              <td>0.99 GB</td>
              <td>1 GB</td>
            </tr>
            <tr>
              <th scope="row">Qwen2.5 3B Instruct</th>
              <td>1.93 GB</td>
              <td>2 GB</td>
            </tr>
            <tr>
              <th scope="row">Llama 3.2 3B Instruct</th>
              <td>2.02 GB</td>
              <td>2 GB</td>
            </tr>
            <tr>
              <th scope="row">Phi-3.5 mini Instruct</th>
              <td>2.39 GB</td>
              <td>2.4 GB</td>
            </tr>
            <tr>
              <th scope="row">Qwen2.5 7B Instruct</th>
              <td>4.68 GB</td>
              <td>4.7 GB</td>
            </tr>
          </tbody>
        </table>
      </div>

      <Prose>
        <h2>How much does the quantization change the size?</h2>
        <p>
          The same model comes in many sizes. Here is Llama 3.2 3B Instruct, a
          typical case. Lower bits shrink the file and cost some quality;
          higher bits grow it.
        </p>
      </Prose>

      <div className="table-wrap">
        <table className="data-table">
          <caption className="visually-hidden">
            Llama 3.2 3B Instruct file size by quantization.
          </caption>
          <thead>
            <tr>
              <th scope="col">Quantization</th>
              <th scope="col">File size</th>
              <th scope="col">Compared with Q4_K_M</th>
            </tr>
          </thead>
          <tbody>
            <tr>
              <th scope="row">IQ4_XS</th>
              <td>1.83 GB</td>
              <td>9% smaller</td>
            </tr>
            <tr>
              <th scope="row">Q4_K_M</th>
              <td>2.02 GB</td>
              <td>Baseline</td>
            </tr>
            <tr>
              <th scope="row">Q5_K_M</th>
              <td>2.32 GB</td>
              <td>15% larger</td>
            </tr>
            <tr>
              <th scope="row">Q6_K</th>
              <td>2.64 GB</td>
              <td>31% larger</td>
            </tr>
            <tr>
              <th scope="row">Q8_0</th>
              <td>3.42 GB</td>
              <td>69% larger</td>
            </tr>
          </tbody>
        </table>
      </div>

      <Prose>
        <p>
          Sizes are from the{' '}
          <External href={LLAMA_3B_URL}>bartowski GGUF repository</External>{' '}
          for Llama 3.2 3B. The other rows come from the matching repositories,
          such as <External href={QWEN_3B_URL}>Qwen2.5 3B</External> and{' '}
          <External href={QWEN_7B_URL}>Qwen2.5 7B</External>. Vision models
          need a second file, the projector, so budget a little extra for them.
        </p>

        <h2>How much free space do I need?</h2>
        <p>
          More than the model. Blorple checks free storage before a download
          starts and stops unless you have at least 1.15 times the model size,
          because it keeps room to verify the file before it moves it into
          place. For a 4.68 GB model, that is about 5.4 GB free.
        </p>
        <p>
          Importing a file you already have costs more than you might expect.
          Blorple copies the picked GGUF into its own storage, so the original
          and the copy both take space until you delete the original. The{' '}
          <External href={STORAGE_URL}>storage service</External> does this
          so the file permission cannot expire in the middle of a chat.
        </p>

        <h2>How many models fit in 10 GB?</h2>
        <p>
          Five 3B models at Q4_K_M, or two 7B models. Most people use one small
          model for quick questions and one bigger one for harder work, which
          is about 7 GB together. The app itself is small: the v1.0.68 arm64
          APK is 82 MiB.
        </p>

        <h2>Where do the files live?</h2>
        <p>
          Models sit in the app&apos;s private folder. Deleting a model in the
          app frees its space right away. Uninstalling Blorple removes every
          model with it, so keep a copy of anything you cannot download again.
          If RAM is your real limit, not storage, read{' '}
          <Link href="/blog/local-ai-4gb-ram-phone">
            local AI on a 4 GB RAM phone
          </Link>
          . To load your own file, see{' '}
          <Link href="/blog/run-gguf-models-on-android">
            how to run GGUF models on Android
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
