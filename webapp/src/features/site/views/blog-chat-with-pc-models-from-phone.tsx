import Link from 'next/link';
import { BlogArticle } from './blog';
import { CopyCommandBox } from '../copy-command-box';
import { FaqList, Prose } from '../page-parts';
import { JsonLd, faqPage } from '../structured-data';
import { GITHUB_REPO } from '../config';

const GO_DL_URL = 'https://go.dev/dl/';
const PAIRED_DOC_URL = `${GITHUB_REPO}/blob/main/docs/PAIRED_COMPUTER.md`;
const SHARE_GO_URL = `${GITHUB_REPO}/blob/main/bridge/share.go`;
const PAIRED_HOST_URL = `${GITHUB_REPO}/blob/main/lib/services/paired_host.dart`;
const FINDER_URL = `${GITHUB_REPO}/blob/main/lib/services/paired_host_finder.dart`;

const FAQ = [
  {
    question: 'Do I have to expose Ollama or LM Studio to my whole Wi-Fi network?',
    answer:
      'No. Running blorple share-models lets Ollama, LM Studio, llama.cpp, vLLM or Jan stay bound to localhost. Only port 8766 listens on your network, encrypted with TLS and gated by a pairing key.',
  },
  {
    question: 'What happens if my PC goes to sleep while I am chatting?',
    answer:
      'If you picked a fallback model under If it does not answer, Blorple answers that message with the model on your phone and adds a note under the reply. Your next message tries the computer again.',
  },
  {
    question: 'Does scanning the QR code leave a copy of my key in my gallery?',
    answer:
      'No. Blorple reads the QR photo on the phone and deletes the temporary image immediately. The pairing key is saved in encrypted storage on the phone.',
  },
  {
    question: 'Can I reach my home PC models outside my Wi-Fi network?',
    answer:
      'Direct pairing is for the same local network. To connect away from home, use a VPN such as Tailscale and pass its address with blorple share-models --host ADDRESS.',
  },
  {
    question: 'Does Strict Offline Mode block a paired computer on my home Wi-Fi?',
    answer:
      'Yes. A paired computer is another device, so Strict Offline blocks it. If you set a phone fallback model, that local model answers instead.',
  },
];

function External({ href, children }: { href: string; children: string }) {
  return (
    <a href={href} target="_blank" rel="noopener noreferrer">
      {children}
    </a>
  );
}

export function ChatWithPcModelsFromPhonePost() {
  return (
    <BlogArticle
      path="/blog/chat-with-pc-models-from-phone"
      kicker="Guide"
      muted="Use a local LLM from your phone: "
      title="pair your PC with a QR code."
      breadcrumb="Use PC local LLMs from your phone"
      lede="Use a local LLM from your phone or connect your phone to LM Studio, Ollama, llama.cpp, vLLM or Jan in Blorple 1.0.69 and later. Scan an encrypted QR code, find servers on Wi-Fi, and fall back to an on-device model when the PC is off."
      published="2026-12-28"
      schemaTitle="Use a Local LLM From Your Phone: Pair PC Models With a QR Code"
      schemaDescription="Connect an Android phone to LM Studio, Ollama, llama.cpp, vLLM or Jan in Blorple 1.0.69+: encrypted blorple share-models QR pairing, network discovery, and phone fallback."
      relatedPaths={[
        '/blog/use-pc-ollama-lm-studio-from-android',
        '/blog/ollama-tailscale-android',
        '/blog/ollama-for-android',
        '/blog/local-openai-api-android',
      ]}
      sources={[
        { label: 'Blorple Paired Computer documentation', href: PAIRED_DOC_URL },
        { label: 'Bridge share-models source (bridge/share.go)', href: SHARE_GO_URL },
        { label: 'Paired host TLS pinning and silence checks', href: PAIRED_HOST_URL },
        { label: 'Local network server finder source', href: FINDER_URL },
        { label: 'Go downloads (for building bridge on Windows/macOS)', href: GO_DL_URL },
      ]}
      ctaTitle="Chat with desktop models from the couch."
      ctaBody="Blorple is a free, MIT-licensed Android app with no account. Pair your computer over encrypted local TLS and keep a small phone model ready for when it sleeps."
    >
      <JsonLd data={faqPage(FAQ)} />

      <Prose>
        <p>
          To use a local LLM from your phone without typing IP addresses or
          sending plain HTTP across Wi-Fi, open{' '}
          <strong>Settings › Providers › Computers</strong> in Blorple 1.0.69
          and later. Run <code>blorple share-models</code> on your computer,
          scan the QR code on your phone, and chat with Ollama, LM Studio,{' '}
          <code>llama.cpp</code>, vLLM or Jan over an encrypted local link.
        </p>
        <p>
          Our{' '}
          <Link href="/blog/use-pc-ollama-lm-studio-from-android">
            earlier PC Ollama and LM Studio guide
          </Link>{' '}
          covers typing manual server URLs. Blorple 1.0.69 adds three things on
          top of that: encrypted QR pairing, one-tap discovery when you want to
          connect your phone to LM Studio or Ollama directly, and automatic
          fallback to a phone model when your computer is off.
        </p>

        <h2>Two ways to connect your phone to LM Studio or Ollama</h2>
        <p>
          You can pair with a code through <code>blorple share-models</code> or
          connect directly to an open server on your Wi-Fi. The security trade
          off is straightforward:
        </p>
      </Prose>

      <div className="table-wrap">
        <table className="data-table">
          <caption className="visually-hidden">
            Encrypted QR pairing vs plain LAN server connection in Blorple
            1.0.69.
          </caption>
          <thead>
            <tr>
              <th scope="col">Detail</th>
              <th scope="col">With a code (share-models)</th>
              <th scope="col">Without a code (plain server)</th>
            </tr>
          </thead>
          <tbody>
            <tr>
              <th scope="row">Needs on PC</th>
              <td><code>blorple share-models</code> running</td>
              <td>Model server open on your network</td>
            </tr>
            <tr>
              <th scope="row">Encryption</th>
              <td>TLS 1.2+ with pinned certificate fingerprint</td>
              <td>Plain HTTP, not encrypted</td>
            </tr>
            <tr>
              <th scope="row">Who can connect</th>
              <td>Phones with the pairing key only</td>
              <td>Anyone on the Wi-Fi unless the server requires a key</td>
            </tr>
            <tr>
              <th scope="row">Model server bind</th>
              <td>Stays closed on <code>127.0.0.1</code></td>
              <td>Must listen on <code>0.0.0.0</code></td>
            </tr>
          </tbody>
        </table>
      </div>

      <Prose>
        <h2>Encrypted QR pairing with blorple share-models</h2>
        <p>
          Start your model server on the computer, then run one command.{' '}
          <External href={SHARE_GO_URL}>share-models</External> checks localhost
          ports for Ollama (11434), LM Studio (1234), <code>llama.cpp</code>{' '}
          (8080), vLLM (8000) and Jan (1337), opens encrypted port{' '}
          <code>8766</code> with a generated key and self-signed P-256
          certificate, and prints a QR code plus a <code>blorple://models</code>{' '}
          link.
        </p>
      </Prose>

      <CopyCommandBox command="blorple share-models" title="Share local PC models over TLS" />

      <Prose>
        <ol>
          <li>
            On your phone, open{' '}
            <strong>Settings › Providers › Computers</strong> and tap{' '}
            <strong>Scan a code</strong> (or copy the link and tap{' '}
            <strong>Paste a link</strong>).
          </li>
          <li>
            Blorple decodes the photo on the phone, deletes the temporary photo
            immediately, shows the address and certificate fingerprint, and asks
            you to confirm <strong>Pair</strong>.
          </li>
          <li>
            Keep the terminal running while you chat. Press <code>Ctrl+C</code>{' '}
            to stop sharing.
          </li>
        </ol>
        <p>
          Useful flags in <External href={PAIRED_DOC_URL}>PAIRED_COMPUTER.md</External>:
          <code>--url ADDRESS</code> for a custom server port,{' '}
          <code>--host ADDRESS</code> if your PC has multiple interfaces or a
          Tailscale IP, <code>--port N</code> if 8766 is taken,{' '}
          <code>--name NAME</code> for the label shown in Blorple, and{' '}
          <code>--new-key</code> to rotate the key and cut off lost phones.
        </p>
        <p>
          On Linux, the Blorple setup script installs <code>blorple</code>. On
          Windows and macOS, build it from the repository&apos;s{' '}
          <code>bridge/</code> folder with{' '}
          <External href={GO_DL_URL}>Go</External> (<code>go build -o blorple .</code>,
          or <code>blorple.exe</code> on Windows, and allow private network
          access when Windows asks). On macOS, the binary only shares models;
          Code mode needs Linux, Termux or Windows.
        </p>

        <h2>Automatic finding without a code</h2>
        <p>
          If you do not want to run <code>blorple share-models</code>, let your
          model server listen on your home network first: set{' '}
          <code>OLLAMA_HOST=0.0.0.0</code> for Ollama, turn on{' '}
          <strong>Serve on local network</strong> in LM Studio, or pass{' '}
          <code>--host 0.0.0.0</code> to <code>llama-server</code>. Then tap{' '}
          <strong>Find on this network</strong> in Computers.
        </p>
        <p>
          <External href={FINDER_URL}>PairedHostFinder</External> probes the six
          model ports across private <code>/24</code> neighbours on your Wi-Fi
          only when you tap it, sending no user data. Because plain servers use
          unencrypted HTTP, others on the same Wi-Fi could read messages; keep
          this mode for home networks, not public Wi-Fi.
        </p>
        <p>
          <strong>Find on this network</strong> also helps after a router hands
          your PC a new IP: if the computer runs <code>share-models</code>,
          Blorple recognizes its certificate fingerprint and updates the saved
          address without pairing again.
        </p>

        <h2>What happens when your PC is off or loading a big model</h2>
        <p>
          Tap any paired computer in <strong>Computers</strong> and set{' '}
          <strong>If it does not answer</strong> to either a downloaded phone
          model or <strong>Show a message</strong>:
        </p>
        <ul>
          <li>
            <strong>Phone fallback:</strong> if the computer is off, asleep or
            blocked by Strict Offline Mode, Blorple answers that single turn on
            your phone and prints a note under the reply naming the computer and
            the phone model used. The next message still tries the computer
            first. Image messages only fall back to a phone model with vision
            support.
          </li>
          <li>
            <strong>Show a message:</strong> Blorple reports that the computer
            did not answer, keeping any words already streamed in chat.
          </li>
          <li>
            <strong>Slow model loads stay alive:</strong> per{' '}
            <External href={PAIRED_HOST_URL}>PairedHostInferenceService</External>,
            after 20 seconds of silence Blorple checks whether the computer
            still answers its model list (4-second timeout) and only falls back
            when that check fails too.
          </li>
        </ul>

        <h2>Security boundaries and real limits</h2>
        <ul>
          <li>
            <strong>Pinned certificate before any data moves:</strong> the QR
            code carries the SHA-256 certificate fingerprint. Blorple verifies
            it before sending the key or any prompt; if another device takes the
            same IP, Blorple refuses and asks you to pair again.
          </li>
          <li>
            <strong>Narrow proxy surface:</strong> <code>share-models</code>{' '}
            forwards only four routes (<code>/v1/models</code>,{' '}
            <code>/v1/chat/completions</code>, <code>/v1/completions</code>,{' '}
            <code>/v1/embeddings</code>), rejects browser <code>Origin</code>{' '}
            headers, caps bodies at 64 MB, and rate-limits 20 wrong keys in 10
            minutes. Anyone with a photo of the QR code can use those models
            until <code>--new-key</code>, but cannot read PC files or run other
            programs.
          </li>
          <li>
            <strong>Link safety and audit log:</strong> opening a{' '}
            <code>blorple://models</code> link from a web page never pairs
            silently; it only accepts local-network addresses and shows a{' '}
            <strong>Pair</strong> confirmation sheet. Connections appear in the
            Network audit log as <em>Paired computer</em> and{' '}
            <em>Looking for computers</em>.
          </li>
          <li>
            <strong>Same network and capabilities:</strong> remote access needs
            a VPN such as Tailscale (see our{' '}
            <Link href="/blog/ollama-tailscale-android">
              Ollama and Tailscale guide
            </Link>
            ). Because <code>/v1/models</code> does not declare vision or tool
            support reliably, toggle <strong>Vision support</strong> and{' '}
            <strong>Tool support</strong> inside the computer&apos;s settings if
            needed.
          </li>
        </ul>
        <p>
          For setting up Ollama itself or exposing your phone&apos;s own model
          instead, see <Link href="/blog/ollama-for-android">Ollama for Android</Link>{' '}
          and our{' '}
          <Link href="/blog/local-openai-api-android">
            local OpenAI API server guide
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
