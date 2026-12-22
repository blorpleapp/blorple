import { BlogArticle } from './blog';
import { FaqList, Phone, Prose } from '../page-parts';
import { JsonLd, faqPage } from '../structured-data';

const REPO = 'https://github.com/blorpleapp/blorple';
const PR_URL = `${REPO}/pull/456`;
const DOC_URL = `${REPO}/blob/main/docs/supabase-backup.md`;
const SQL_URL = `${REPO}/blob/main/assets/blorple_supabase.sql`;
const RELEASES_URL = `${REPO}/releases`;
const PRICING_URL = 'https://supabase.com/pricing';

const FAQ = [
  {
    question: 'Does Blorple run a backup server?',
    answer:
      'No. The app talks to your Supabase project directly. There is no Blorple server in between and no Blorple account.',
  },
  {
    question: 'Do I need Supabase to use Blorple?',
    answer:
      'No. Backup is optional. Without it, your chats stay on the phone and the app works as before.',
  },
  {
    question: 'Is it free?',
    answer:
      'Blorple is free. Supabase has a free plan that is enough to start, with its own limits on space and on idle projects.',
  },
  {
    question: 'Are my models uploaded?',
    answer:
      'No. Model files are not uploaded. The list of installed models is.',
  },
  {
    question: 'Can I get my chats back on a new phone?',
    answer:
      'Yes. Tap Log in on the welcome screen, connect the same project and use the same email and password. Your data comes back first.',
  },
];

export function SupabaseBackupPost() {
  return (
    <BlogArticle
      path="/blog/backup-ai-chats-android-supabase"
      kicker="News"
      muted="Coming to Blorple. "
      title="Back up your AI chats to your own Supabase."
      breadcrumb="Supabase backup"
      lede="Lose the phone, lose the chats: that is the price of keeping AI local. Blorple's coming Supabase backup copies everything into a database that you own, and brings it back on your next phone."
      published="2026-12-22"
      schemaTitle="Back Up AI Chats on Android to Your Own Supabase Project"
      schemaDescription="How Blorple's Supabase backup works: setup, what is stored, how restore works on a new phone, and what is and is not encrypted."
      relatedPaths={[
        '/blog/check-claude-code-codex-usage-limits-android',
        '/blog/blorple-1-0-68',
        '/blog/best-offline-ai-chat-apps-android',
      ]}
      sources={[
        { label: 'GitHub: Supabase backup guide', href: DOC_URL },
        { label: 'GitHub: the SQL the app runs', href: SQL_URL },
        { label: 'GitHub: the backup change', href: PR_URL },
        { label: 'Supabase: plans and limits', href: PRICING_URL },
      ]}
      ctaTitle="Keep your AI chats yours."
      ctaBody="Blorple is a free, MIT-licensed Android app that runs models on your phone or connects to the ones you choose. No account."
    >
      <JsonLd data={faqPage(FAQ)} />
      <Prose>
        <p>
          It is <strong>not in the current release, 1.0.68</strong>. The code is
          merged and ships with the next one. Watch{' '}
          <a href={RELEASES_URL} target="_blank" rel="noopener noreferrer">
            GitHub releases
          </a>
          .
        </p>

        <h2>How it works</h2>
        <p>
          <a href="https://supabase.com" target="_blank" rel="noopener noreferrer">
            Supabase
          </a>{' '}
          is a hosted Postgres database with sign-in and file storage. You make
          a project, and Blorple sends your data straight to it. There is no
          Blorple server in between.
        </p>
      </Prose>

      <figure className="article-figure">
        <Phone
          src="supabase-connect"
          alt="Blorple's Supabase backup screen asking whether you have a Supabase project"
        />
        <figcaption>Settings, then Supabase backup.</figcaption>
      </figure>

      <Prose>
        <h2>Set it up in four steps</h2>
        <ol>
          <li>Create a project in the Supabase dashboard.</li>
          <li>
            In Blorple, open <strong>Settings &gt; Supabase backup</strong> and
            tap <strong>Yes, connect it</strong>.
          </li>
          <li>Pick automatic setup or set it up by hand.</li>
          <li>
            Sign up with an email and a password. That account exists only in
            your project.
          </li>
        </ol>
        <p>
          <strong>Automatic:</strong> paste the project URL and a Supabase
          access token. Blorple creates the tables, reads the publishable key and
          forgets the token.
        </p>
        <p>
          <strong>By hand:</strong> copy the SQL, run it in your project&apos;s
          SQL editor, then paste the URL and the publishable key. Secret and{' '}
          <code>service_role</code> keys are refused, because they open the whole
          project.
        </p>
      </Prose>

      <figure className="article-figure">
        <Phone
          src="supabase-by-hand"
          alt="Setting up the backup by hand with a project URL, a publishable key and a button that copies the SQL"
        />
        <figcaption>By hand, if you would rather not paste a token.</figcaption>
      </figure>

      <Prose>
        <h2>What gets backed up</h2>
        <p>
          Every table starts with <code>blorple_</code>, so you can open the
          table editor and read your own data.
        </p>
        <table>
          <thead>
            <tr>
              <th>You get</th>
              <th>Details</th>
            </tr>
          </thead>
          <tbody>
            <tr>
              <td>Chats and Code sessions</td>
              <td>Messages, model, tokens per second</td>
            </tr>
            <tr>
              <td>Documents and files</td>
              <td>Knowledge base text, pictures and recordings</td>
            </tr>
            <tr>
              <td>Your setup</td>
              <td>
                Profile, settings, personas, prompts, skills, projects,
                automations, memories, notes, model list
              </td>
            </tr>
            <tr>
              <td>Keys and tokens</td>
              <td>Encrypted on the phone first</td>
            </tr>
            <tr>
              <td>History of what happened</td>
              <td>
                Each reply attempt with timing and failure reason, plus error and
                activity logs
              </td>
            </tr>
          </tbody>
        </table>
        <p>
          Model files stay off the server, and so do your ChatGPT sign-in and
          connector sign-ins.
        </p>

        <h2>When it backs up</h2>
        <p>
          With automatic backup on, a change is sent about 15 seconds after you
          stop making changes, while Blorple is running. There is also a{' '}
          <strong>Back up now</strong> button.
        </p>
      </Prose>

      <figure className="article-figure">
        <Phone
          src="supabase-backed-up"
          alt="The backup status screen showing the last backup time, a Back up now button and an automatic backup switch"
        />
        <figcaption>
          Rendered from the app with sample data, not a real account.
        </figcaption>
      </figure>

      <Prose>
        <h2>Moving to a new phone</h2>
        <p>
          Tap <strong>Log in</strong> on the welcome screen, connect the same
          project and use the same email and password. Your data comes back, then
          new changes are backed up.
        </p>
        <ul>
          <li>Two phones on one account stay in step.</li>
          <li>If both changed the same chat, both versions are kept.</li>
          <li>
            If many items vanish from a phone at once, Blorple asks before
            deleting them from the backup.
          </li>
          <li>Signing out leaves your chats on the phone.</li>
        </ul>

        <h2>What is encrypted and what is not</h2>
        <p>
          Read this part before you decide. <strong>Chats are stored as normal
          text</strong> so you can read and search them. Anyone with access to
          your Supabase dashboard can read them too.
        </p>
        <p>
          API keys and connection tokens are encrypted on the phone with
          AES-256-GCM, using a key locked with your account password. That
          password also goes to your project when you log in, so this protects
          against someone who reads the database, not against someone who
          controls the project.
        </p>
        <p>
          Every table has row level security: each account can read only its own
          rows. Files go to a private storage bucket. Strict Offline Mode sends
          nothing at all.
        </p>

        <h2>What the free plan gives you</h2>
        <p>
          At the time of writing, Supabase&apos;s free plan has 500 MB of
          database space and 1 GB of files, with 50 MB per file, and pauses a
          project after about a week without use. Open the dashboard to start it
          again. Check{' '}
          <a href={PRICING_URL} target="_blank" rel="noopener noreferrer">
            Supabase&apos;s current limits
          </a>
          .
        </p>

        <h2>Questions people ask</h2>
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
