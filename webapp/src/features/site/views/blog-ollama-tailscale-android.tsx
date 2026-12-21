import Link from 'next/link';
import { BlogArticle } from './blog';
import { FaqList, Prose } from '../page-parts';
import { JsonLd, faqPage } from '../structured-data';
import { GITHUB_REPO } from '../config';

const TAILSCALE_IP_URL = 'https://tailscale.com/docs/concepts/tailscale-ip-addresses';
const TAILSCALE_VPN_URL = 'https://tailscale.com/docs/reference/faq/other-vpns';
const OLLAMA_FAQ_URL = 'https://docs.ollama.com/faq';
const NETWORK_POLICY_URL = `${GITHUB_REPO}/blob/main/lib/services/network_policy_service.dart`;

const FAQ = [
  {
    question: 'Can I use Ollama on Android when I am away from home?',
    answer:
      'Yes. Install Tailscale on the computer that runs Ollama and on your phone, sign in to the same account, and use the computer’s 100.x address in your Android app. The address stays the same on home Wi-Fi, office Wi-Fi and mobile data.',
  },
  {
    question: 'Do I need to open a port on my router?',
    answer:
      'No, and you should not. Ollama has no login of its own, so a forwarded port lets anyone who finds it use your GPU. Tailscale only lets devices on your own account reach the port.',
  },
  {
    question: 'Why can I not run Tailscale next to my other VPN on Android?',
    answer:
      'Android allows one active VPN at a time, and Tailscale runs as one. Tailscale’s own documentation says iOS and Android enforce this limit. Turn the other VPN off while you chat with your server.',
  },
  {
    question: 'Does Blorple allow plain http to a Tailscale address?',
    answer:
      'Yes. Blorple permits plain http only for this phone, private network ranges and Tailscale (100.64.0.0/10 and .ts.net names). Public addresses need https. Strict Offline mode blocks all of them, so turn it off first.',
  },
];

function External({ href, children }: { href: string; children: string }) {
  return (
    <a href={href} target="_blank" rel="noopener noreferrer">
      {children}
    </a>
  );
}

export function OllamaTailscaleAndroidPost() {
  return (
    <BlogArticle
      path="/blog/ollama-tailscale-android"
      kicker="Servers"
      muted="Ollama on Android from anywhere: "
      title="Tailscale takes ten minutes."
      breadcrumb="Ollama with Tailscale on Android"
      lede="Ollama on your PC works on home Wi-Fi only until you add Tailscale. Install it on both devices, bind Ollama to the Tailscale address, and your phone reaches the same models from any network."
      published="2026-12-21"
      schemaTitle="Ollama on Android From Anywhere With Tailscale"
      schemaDescription="Use Ollama on your computer from an Android phone away from home. Tailscale setup, OLLAMA_HOST, the 100.x address, and what breaks."
      relatedPaths={[
        '/blog/use-pc-ollama-lm-studio-from-android',
        '/blog/ollama-for-android',
        '/blog/strict-offline-is-not-airplane-mode',
        '/blog/local-openai-api-android',
      ]}
      sources={[
        { label: 'Tailscale IP addresses', href: TAILSCALE_IP_URL },
        { label: 'Tailscale and other VPNs', href: TAILSCALE_VPN_URL },
        { label: 'Ollama FAQ', href: OLLAMA_FAQ_URL },
        { label: 'Blorple network policy', href: NETWORK_POLICY_URL },
      ]}
      ctaTitle="Your home GPU, on your phone."
      ctaBody="Blorple is a free, MIT-licensed Android app with no account. Add your Tailscale address as an Ollama host and switch between server models and on-device models from one picker."
    >
      <JsonLd data={faqPage(FAQ)} />

      <Prose>
        <p>
          Ollama on your computer is fast, and your phone cannot reach it once
          you leave the house. Tailscale fixes that without opening your
          router. Both devices join one private network, and the phone talks to
          the computer by a fixed <code>100.x</code> address wherever it is.
        </p>

        <h2>What do I need on each device?</h2>
      </Prose>

      <div className="table-wrap">
        <table className="data-table">
          <caption className="visually-hidden">
            What each device needs for Ollama over Tailscale.
          </caption>
          <thead>
            <tr>
              <th scope="col">Device</th>
              <th scope="col">Install</th>
              <th scope="col">Setting</th>
            </tr>
          </thead>
          <tbody>
            <tr>
              <th scope="row">Computer</th>
              <td>Ollama and Tailscale</td>
              <td>
                <code>OLLAMA_HOST</code> set so Ollama listens on the Tailscale
                address
              </td>
            </tr>
            <tr>
              <th scope="row">Android phone</th>
              <td>Tailscale and Blorple</td>
              <td>Ollama host set to the computer&apos;s Tailscale address</td>
            </tr>
          </tbody>
        </table>
      </div>

      <Prose>
        <h2>How do I set up Ollama over Tailscale?</h2>
        <ol>
          <li>
            Install Tailscale on the computer and on the phone, and sign in to
            the same account on both.
          </li>
          <li>
            Find the computer&apos;s address. Run <code>tailscale ip -4</code>{' '}
            on it, or read it in the Tailscale admin page. It starts with{' '}
            <code>100.</code>. The machine also gets a name that ends in{' '}
            <code>.ts.net</code>, which you can use instead of the number.
          </li>
          <li>
            Make Ollama listen on that address. By default it only listens on{' '}
            <code>127.0.0.1:11434</code>, which hides it from every other
            device, as the <External href={OLLAMA_FAQ_URL}>Ollama FAQ</External>{' '}
            explains. Set <code>OLLAMA_HOST</code> and restart Ollama. Use{' '}
            <code>OLLAMA_HOST=0.0.0.0:11434</code> to listen on every network
            card, or your <code>100.x</code> address with port{' '}
            <code>11434</code> so only the tailnet can reach it.
          </li>
          <li>
            On the phone, open a browser and visit{' '}
            <code>http://100.x.y.z:11434</code>. The page says &quot;Ollama is
            running&quot;. If it does not load, the computer is asleep, the
            address is wrong or the firewall blocks port <code>11434</code>.
          </li>
          <li>
            In Blorple, open <strong>Set up a model › Connect Local Ollama</strong>,
            enter the same address, and save. Your models appear in the model
            picker.
          </li>
        </ol>

        <h2>Why Tailscale and not a port forward?</h2>
        <p>
          Ollama has no password. If you forward port <code>11434</code> on
          your router, anyone who scans the internet and finds it can run
          prompts on your hardware. Tailscale only lets your own devices reach
          the port, and the address does not change when the phone moves from
          Wi-Fi to mobile data. The{' '}
          <External href={TAILSCALE_IP_URL}>Tailscale docs</External> say the{' '}
          <code>100.x</code> address stays the same when a device changes
          network.
        </p>

        <h2>What breaks when I leave home?</h2>
        <ul>
          <li>
            <strong>Another VPN.</strong> Android runs one VPN at a time, and{' '}
            <External href={TAILSCALE_VPN_URL}>
              Tailscale says so in its FAQ
            </External>
            . Turn the other VPN off while you use your server.
          </li>
          <li>
            <strong>Strict Offline mode.</strong> It blocks every address that
            is not on the phone, Tailscale included. Switch it off for server
            chats, and back on when you return to on-device models.
          </li>
          <li>
            <strong>A sleeping computer.</strong> The server has to be on. Keep
            the machine awake, and give Ollama a long{' '}
            <code>OLLAMA_KEEP_ALIVE</code> (or <code>-1</code> for never) so the
            model does not unload between messages and reload on your next one.
          </li>
          <li>
            <strong>An address clash.</strong> Tailscale uses{' '}
            <code>100.64.0.0/10</code>. If your internet provider or another
            VPN uses the same range, routes collide.
          </li>
        </ul>

        <h2>Which addresses does Blorple allow over plain http?</h2>
        <p>
          Blorple allows plain <code>http://</code> only for this phone,
          private ranges and Tailscale: <code>10.0.0.0/8</code>,{' '}
          <code>172.16.0.0/12</code>, <code>192.168.0.0/16</code>,{' '}
          <code>100.64.0.0/10</code>, plus <code>.local</code>,{' '}
          <code>.lan</code>, <code>.home.arpa</code> and <code>.ts.net</code>{' '}
          names. A public address needs https. The rule is in{' '}
          <External href={NETWORK_POLICY_URL}>the open source code</External>.
          For the LAN-only version of this setup, and LM Studio, read{' '}
          <Link href="/blog/use-pc-ollama-lm-studio-from-android">
            use your PC&apos;s Ollama or LM Studio from Android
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
