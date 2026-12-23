import Link from 'next/link';
import { BlogArticle } from './blog';
import { FaqList, Prose } from '../page-parts';
import { JsonLd, faqPage } from '../structured-data';
import { GITHUB_REPO } from '../config';

const HYDE_URL = 'https://arxiv.org/abs/2212.10496';
const LIGHTRAG_URL = 'https://arxiv.org/html/2410.05779v3';
const NOMIC_EMBED_URL =
  'https://huggingface.co/nomic-ai/nomic-embed-text-v1.5-GGUF';
const RAG_SERVICE_URL = `${GITHUB_REPO}/blob/main/lib/services/rag_service.dart`;
const RAG_MODELS_URL = `${GITHUB_REPO}/blob/main/lib/features/rag/domain/rag_models.dart`;
const CONNECTIONS_URL = `${GITHUB_REPO}/blob/main/lib/services/document_connections_graph.dart`;
const INGESTION_URL = `${GITHUB_REPO}/blob/main/lib/services/document_ingestion_service.dart`;

const FAQ = [
  {
    question: 'Why do I get RAG wrong answers even when the fact is inside my PDF?',
    answer:
      'Usually retrieval missed the right chunk or ranked noisy chunks ahead of it. Check the citation chips under the reply: if the right passage is missing, switch to Hybrid search, verify your embedding model, or turn on Query rewriting or Reranking.',
  },
  {
    question: 'Why are Query rewriting, Sample answer (HyDE) and Reranking off by default?',
    answer:
      'Each one runs an extra chat-model pass before your reply starts, which delays the first token on a phone. All three enforce a 15-second timeout and keep your original query or default order if they time out.',
  },
  {
    question: 'Does Connections send my documents to a remote model?',
    answer:
      'No. Connections runs only with an on-device chat model, pauses while a chat reply is being written, stops when the phone reports high heat, and makes zero model calls at search time.',
  },
  {
    question: 'Why does Blorple 1.0.69 ask to index my older documents again?',
    answer:
      'Blorple 1.0.69 removed the old Cactus engine and moved embeddings to llama.cpp GGUF models, and added Markdown heading and CSV row citations. Tap Index again to rebuild outdated documents cleanly; cancelling leaves no half-indexed files.',
  },
  {
    question: 'How does Blorple handle scanned PDFs that are hard to read?',
    answer:
      'PDFium reads typed pages while on-device OCR reads scanned pages (including mixed typed-and-scanned PDFs, up to 60 pages). Pages with OCR confidence below 70% flag the document as Needs review and show per-page scores.',
  },
];

function External({ href, children }: { href: string; children: string }) {
  return (
    <a href={href} target="_blank" rel="noopener noreferrer">
      {children}
    </a>
  );
}

export function BetterRagAnswersAndroidPost() {
  return (
    <BlogArticle
      path="/blog/better-rag-answers-android"
      kicker="Guide"
      muted="Fix RAG wrong answers on Android: "
      title="every Knowledge Base setting explained."
      breadcrumb="Better offline document search on Android"
      lede="When you chat with documents offline on Android and get RAG wrong answers or empty replies, the retrieval step usually missed the right passage. Here is which Knowledge Base setting in Blorple 1.0.69 fixes each failure, and what it costs."
      published="2026-12-28"
      schemaTitle="Fix RAG Wrong Answers on Android: Offline Document Search Settings"
      schemaDescription="Why offline document chat misses passages in Blorple 1.0.69+, and when to use Hybrid search, Query rewriting, HyDE, 15-second Reranking, Connections, Memories, re-indexing and OCR review."
      relatedPaths={[
        '/blog/local-rag-pdf-android',
        '/blog/embeddinggemma-2-android',
        '/blog/how-much-storage-local-llm-android',
        '/blog/best-local-llm-8gb-android',
      ]}
      sources={[
        { label: 'HyDE paper: Precise Zero-Shot Dense Retrieval (arXiv:2212.10496)', href: HYDE_URL },
        { label: 'LightRAG paper (arXiv:2410.05779v3)', href: LIGHTRAG_URL },
        { label: 'Nomic Embed Text v1.5 GGUF on Hugging Face', href: NOMIC_EMBED_URL },
        { label: 'Blorple RAGService source', href: RAG_SERVICE_URL },
        { label: 'Blorple embedding models and RAG options', href: RAG_MODELS_URL },
        { label: 'Blorple DocumentConnectionsGraph source', href: CONNECTIONS_URL },
        { label: 'Blorple DocumentIngestionService source', href: INGESTION_URL },
      ]}
      ctaTitle="Find the exact passage before your model answers."
      ctaBody="Blorple is a free, MIT-licensed Android app with no account. Import PDFs, Markdown or CSV files, inspect citations, and tune retrieval offline."
    >
      <JsonLd data={faqPage(FAQ)} />

      <Prose>
        <p>
          When you chat with documents offline on Android and get RAG wrong
          answers or an empty reply, the chat model is rarely the first problem.
          In most cases, retrieval either missed the right chunk, ranked noisy
          passages above it, or indexed poor text from a scan or an old
          embedding format.
        </p>
        <p>
          Our{' '}
          <Link href="/blog/local-rag-pdf-android">
            offline PDF chat setup guide
          </Link>{' '}
          covers importing your first file. Blorple 1.0.69 adds retrieval tools
          inside <strong>Knowledge Base</strong> (under{' '}
          <strong>Retrieval setup</strong> and <strong>Search options</strong>)
          so you can fix each failure mode without turning on slow steps you do
          not need.
        </p>

        <h2>First check: is the chat using your documents at all?</h2>
        <p>
          Documents are off in a new chat. Open the <strong>⋯</strong> menu,
          choose <strong>Chat settings</strong>, turn on{' '}
          <strong>Knowledge Base (RAG)</strong> and tap{' '}
          <strong>Apply Changes</strong>. A small model that never saw your file
          will still answer, and the answer will be made up. If a reply has no{' '}
          <strong>Sources</strong> row above it, no document was used.
        </p>
        <p>
          We tried it with a short cabin guide and Qwen3 0.6B. With the switch
          off, the model placed the cabin&apos;s water valve in a cockpit. With
          it on, the same model answered &quot;under the kitchen sink&quot; and
          linked the passage.
        </p>

        <h2>Symptom to setting: how to fix RAG wrong answers</h2>
        <p>
          Start by tapping the citation chips under a bad reply to see what
          passages the model actually received, then match your symptom to one
          setting in the table below:
        </p>
      </Prose>

      <div className="table-wrap">
        <table className="data-table">
          <caption className="visually-hidden">
            Mapping document search symptoms to Blorple 1.0.69 Knowledge Base
            settings and their costs.
          </caption>
          <thead>
            <tr>
              <th scope="col">Symptom</th>
              <th scope="col">Setting in Knowledge Base</th>
              <th scope="col">Cost</th>
            </tr>
          </thead>
          <tbody>
            <tr>
              <th scope="row">Misses wording variations or exact terms</th>
              <td><strong>Hybrid</strong> retrieval + GGUF embedding model</td>
              <td>36 to 319 MB model download; slightly slower indexing</td>
            </tr>
            <tr>
              <th scope="row">Casual question misses technical phrasing</th>
              <td><strong>Query rewriting</strong> (off by default)</td>
              <td>One extra model call before reply starts (15s cap)</td>
            </tr>
            <tr>
              <th scope="row">Question looks nothing like the answer text</th>
              <td><strong>Sample answer (HyDE)</strong> under Query rewriting</td>
              <td>Extra model call + embed pass (15s cap; skipped on exact numbers/IDs)</td>
            </tr>
            <tr>
              <th scope="row">Right chunk is found, but buried below noise</th>
              <td><strong>Reranking</strong> (off by default)</td>
              <td>Model sorts up to 12 chunks before reply (15s cap, keeps normal order on timeout)</td>
            </tr>
            <tr>
              <th scope="row">Answer spans two files that share no query words</th>
              <td><strong>Connections</strong> (off by default)</td>
              <td>Background on-device extraction; 0 model calls at search time</td>
            </tr>
            <tr>
              <th scope="row">Need saved chat facts alongside files</th>
              <td><strong>Search sources</strong>: Documents, Memories or Both</td>
              <td>Memories share top-K slots when set to Both</td>
            </tr>
            <tr>
              <th scope="row">Switched embedder, upgraded from old format, or missing headings/rows</th>
              <td><strong>Index again</strong> / <strong>Re-index documents</strong></td>
              <td>One-time rebuild per outdated file (cancellable, atomic)</td>
            </tr>
            <tr>
              <th scope="row">Garbled quote from a scanned PDF</th>
              <td>Check <strong>Needs review</strong> badge and OCR page scores</td>
              <td>OCR is slower than typed PDFs; rescan or verify pages under 70%</td>
            </tr>
          </tbody>
        </table>
      </div>

      <Prose>
        <h2>How to chat with documents offline on Android using Hybrid search</h2>
        <p>
          Keyword search (BM25) catches exact part numbers, names and codes,
          while vector search catches meaning. <strong>Hybrid</strong> mode
          combines both using Reciprocal Rank Fusion and MMR diversity so neither
          blind spot ruins a query.
        </p>
        <p>
          In Blorple 1.0.69, the old Cactus engine is gone and all local
          embeddings run on <code>llama.cpp</code> with SHA-256 verification and
          automatic 60-second idle unload (see{' '}
          <External href={RAG_MODELS_URL}>rag_models.dart</External>):
        </p>
        <ul>
          <li>
            <strong>BGE Small EN v1.5 (36 MB, default):</strong> English,
            384 dimensions, 512-token limit.
          </li>
          <li>
            <strong>
              <External href={NOMIC_EMBED_URL}>Nomic Embed Text v1.5</External>{' '}
              (140 MB):
            </strong>{' '}
            English, 768 dimensions, 2,048-token limit in Blorple.
          </li>
          <li>
            <strong>EmbeddingGemma 300M (319 MB):</strong> multilingual, 768
            dimensions, 2,048-token limit (see our{' '}
            <Link href="/blog/embeddinggemma-2-android">
              EmbeddingGemma Android notes
            </Link>
            ).
          </li>
        </ul>
        <p>
          If an embedding model is missing or fails to run,{' '}
          <External href={RAG_SERVICE_URL}>RAGService</External> falls back to
          keyword search and displays a clear notice instead of failing
          silently.
        </p>

        <h2>Query rewriting, Sample answer (HyDE) and 15-second Reranking</h2>
        <p>
          All three model-assisted search stages start <strong>off</strong>{' '}
          because each runs your chat model before the answer begins streaming:
        </p>
        <ul>
          <li>
            <strong>Query rewriting:</strong> turns your question into a short
            search query with close synonyms (96-token cap), searches with it,
            and also searches your original words before fusing both lists via
            RRF so exact terms are never lost.
          </li>
          <li>
            <strong>Sample answer (HyDE):</strong> based on the{' '}
            <External href={HYDE_URL}>HyDE paper (arXiv:2212.10496)</External>,
            the model drafts a 2 to 3 sentence hypothetical reference excerpt
            (160-token cap) to search the vector index alongside your original
            query. Blorple automatically skips HyDE whenever your question
            contains digits, quotes or identifiers so invented text cannot pull
            retrieval away from exact values.
          </li>
          <li>
            <strong>Reranking:</strong> fetches up to 12 candidate chunks and
            asks your chat model for a JSON ranking so the most relevant chunks
            move to the top. If reranking exceeds its{' '}
            <strong>15-second limit</strong> or returns malformed JSON, Blorple
            keeps the normal order.
          </li>
        </ul>

        <h2>Connections between documents and Memories in search</h2>
        <p>
          <strong>Connections</strong> follows the chunk-backed graph idea from{' '}
          <External href={LIGHTRAG_URL}>LightRAG (arXiv:2410.05779v3)</External>.
          In <External href={CONNECTIONS_URL}>DocumentConnectionsGraph</External>,
          an on-device chat model reads unprocessed chunks in the background and
          extracts up to 8 verbatim <code>subject | relation | object</code>{' '}
          facts per chunk (capped at 20,000 edges). At query time, Blorple walks
          up to 2 hops with zero model calls to surface related passages that
          share no words with your question. Extraction pauses while a chat
          reply is generating, stops when the phone gets hot, and never uses a
          remote model.
        </p>
        <p>
          Under <strong>Search sources</strong>, pick{' '}
          <strong>Documents</strong> (default), <strong>Memories</strong> or{' '}
          <strong>Both</strong>. Memories are indexed only when included and
          always appear as <code>Saved memory</code> (<code>[Memory N]</code>),
          never disguised as a document citation.
        </p>

        <h2>Re-indexing and scanned PDF confidence</h2>
        <p>
          Blorple 1.0.69 reads PDFs with Chrome&apos;s open-source PDFium
          engine, labels Markdown citations with their heading path and CSV
          citations with row ranges, and runs on-device OCR on scanned pages
          (including mixed typed-and-scanned PDFs, up to 60 pages; see{' '}
          <External href={INGESTION_URL}>DocumentIngestionService</External>).
          Any scanned page whose OCR confidence falls below <strong>70%</strong>{' '}
          marks the document <strong>Needs review</strong> and lists per-page
          scores when you tap the file.
        </p>
        <p>
          When you switch embedding models or upgrade from old Cactus indexes,
          Knowledge Base shows how many files need updating and offers{' '}
          <strong>Index again</strong>. Indexing runs in cancellable batches and
          replaces each document atomically, so cancelling never leaves a
          half-indexed file behind. For choosing a phone chat model and checking
          free space first, see{' '}
          <Link href="/blog/best-local-llm-8gb-android">
            best local LLMs for 8 GB phones
          </Link>{' '}
          and{' '}
          <Link href="/blog/how-much-storage-local-llm-android">
            Android local AI storage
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
