import Link from 'next/link';
import { BlogArticle } from './blog';
import { FaqList, Prose } from '../page-parts';
import { JsonLd, faqPage } from '../structured-data';
import { GITHUB_REPO } from '../config';

const SILLYTAVERN_WI_URL =
  'https://docs.sillytavern.app/usage/core-concepts/worldinfo/';
const CARD_SPEC_V2_URL =
  'https://github.com/malfoyslastname/character-card-spec-v2';
const IMPORTER_URL = `${GITHUB_REPO}/blob/main/lib/features/lorebooks/services/lorebook_importer.dart`;
const ENGINE_URL = `${GITHUB_REPO}/blob/main/lib/features/lorebooks/services/lorebook_trigger_engine.dart`;
const CARD_PARSER_URL = `${GITHUB_REPO}/blob/main/lib/services/character_card_parser.dart`;
const PROMPT_COMPOSER_URL = `${GITHUB_REPO}/blob/main/lib/services/prompt_composer.dart`;

const FAQ = [
  {
    question: 'Do I need Termux to use a SillyTavern lorebook on Android?',
    answer:
      'No. In Blorple 1.0.69 and later, you can import SillyTavern World Info JSON files and Character Card V2 character_book entries directly in the Android app and run them offline with local GGUF or LiteRT-LM models.',
  },
  {
    question: 'How much of the context window can a lorebook use?',
    answer:
      'The default token budget is 25% of the active model context window (1,024 tokens on a 4,096-token context). Under Advanced in the book settings you can adjust it from 5% to 60% in 5% steps.',
  },
  {
    question: 'Are entry titles sent to the model?',
    answer:
      'No. The entry Title (imported from comment or name) is only for organizing entries in the UI. Blorple never sends titles to the model and never scans them during recursion.',
  },
  {
    question: 'What happens if I import a Character Card PNG that contains a lorebook?',
    answer:
      'When you import a Character Card V1/V2 PNG or JSON file under AI Personas, Blorple previews any embedded character_book with its entry count. Tapping Add Persona saves the lorebook and links it to that persona automatically.',
  },
  {
    question: 'Why did my SillyTavern probability, sticky, or depth settings not import?',
    answer:
      'Blorple imports keys, secondary keys, selective logic, always-on status, order, case and whole-word flags, scan depth, budget percent and recursive scan. Probability, insertion position/depth, sticky/cooldown/delay timers, inclusion groups, fixed token_budget and per-entry recursion flags are ignored.',
  },
];

function External({ href, children }: { href: string; children: string }) {
  return (
    <a href={href} target="_blank" rel="noopener noreferrer">
      {children}
    </a>
  );
}

export function SillyTavernLorebookAndroidPost() {
  return (
    <BlogArticle
      path="/blog/sillytavern-lorebook-android"
      kicker="Guide"
      muted="SillyTavern lorebooks on Android: "
      title="offline World Info without Termux."
      breadcrumb="SillyTavern lorebooks on Android"
      lede="Use a SillyTavern lorebook on Android offline in Blorple 1.0.69 and later without running Termux. Import World Info JSON files or Character Card V2 books, set a context budget, and see which SillyTavern fields carry over."
      published="2026-12-28"
      schemaTitle="SillyTavern Lorebook on Android: Offline World Info & Character Card Import"
      schemaDescription="Run SillyTavern lorebooks offline on Android in Blorple 1.0.69+: keywords, secondary logic, always-on entries, 25% token budget, JSON and character card import, ignored fields and small-model tips."
      relatedPaths={[
        '/blog/run-gguf-models-on-android',
        '/blog/best-local-llm-8gb-android',
        '/blog/skill-md-local-ai-android',
        '/blog/best-offline-ai-chat-apps-android',
      ]}
      sources={[
        { label: 'SillyTavern World Info documentation', href: SILLYTAVERN_WI_URL },
        { label: 'Character Card V2 specification', href: CARD_SPEC_V2_URL },
        { label: 'Blorple LorebookImporter source', href: IMPORTER_URL },
        { label: 'Blorple LorebookTriggerEngine source', href: ENGINE_URL },
        { label: 'Blorple CharacterCardParser source', href: CARD_PARSER_URL },
        { label: 'Blorple PromptComposer source', href: PROMPT_COMPOSER_URL },
      ]}
      ctaTitle="Bring your world files to your phone."
      ctaBody="Blorple is a free, MIT-licensed Android app with no account. Import your SillyTavern JSON or character card and chat offline."
    >
      <JsonLd data={faqPage(FAQ)} />

      <Prose>
        <p>
          If you run a SillyTavern lorebook on Android through Termux just to
          keep a story world, role-play setting or project glossary consistent,
          Blorple 1.0.69 and later now reads those files directly in the app.
          You import a SillyTavern World Info JSON or a Character Card V2 file
          once, and entries trigger offline on your phone with no local web
          server to keep alive.
        </p>
        <p>
          A lorebook is a list of short background facts that stay out of your
          prompt until one of their keywords appears in recent messages. Instead
          of stuffing ten pages of setting notes into a system prompt and
          choking a phone model&apos;s memory, you inject only the facts that
          matter on the current turn.
        </p>

        <h2>What a lorebook does in a local chat</h2>
        <p>
          In{' '}
          <External href={SILLYTAVERN_WI_URL}>
            SillyTavern&apos;s World Info model
          </External>
          , every entry pairs trigger keywords with a short block of text. On
          each turn, the app scans recent chat messages, collects matching
          entries within a token cap, and drops them into the prompt.
        </p>
        <p>
          In Blorple, lorebooks live in{' '}
          <strong>Settings › Prompts &amp; Templates › Lorebooks</strong>. You
          can link one or more books to any AI Persona under{' '}
          <strong>Linked lorebooks</strong>, and you can override which books
          are active for a single chat from the chat three-dot menu under{' '}
          <strong>Lorebooks</strong>. Per-chat switches win over persona
          links.
        </p>
        <p>
          Matched entries are injected under a{' '}
          <code>Background facts</code> block in Blorple&apos;s per-turn context
          rather than mutating the leading system prompt (see{' '}
          <External href={PROMPT_COMPOSER_URL}>PromptComposer</External>). That
          keeps the stable system prompt intact so <code>llama.cpp</code> and
          LiteRT-LM prefix caches still hit between turns.
        </p>

        <h2>How keywords, secondary keys and always-on entries work</h2>
        <p>
          <External href={ENGINE_URL}>Blorple&apos;s trigger engine</External>{' '}
          checks each enabled entry against the most recent messages. By
          default, a book scans the last <strong>2 messages</strong> (adjustable
          from 0 to 20 under <strong>Advanced</strong> in the book editor;
          imported entries can also carry a per-entry scan depth).
        </p>
        <ul>
          <li>
            <strong>Primary keys (Keys):</strong> comma-separated words or
            phrases. Matching is case-insensitive substring matching by default.
            Under an entry&apos;s <strong>Advanced</strong> drawer you can turn
            on <strong>Case sensitive</strong> or{' '}
            <strong>Match whole words</strong>.
          </li>
          <li>
            <strong>Regex keys:</strong> keys written as{' '}
            <code>/pattern/flags</code> (supporting <code>i</code>,{' '}
            <code>m</code>, <code>s</code>, <code>u</code>, <code>g</code>,{' '}
            <code>x</code>) compile as regular expressions, preserving commas
            inside quantifiers like <code>/foo&#123;1,3&#125;/i</code>. To block
            catastrophic backtracking in untrusted files, patterns over 200
            characters, backreferences, stacked quantifiers and nested
            quantifiers such as <code>(a+)+</code> or <code>(a|aa)+</code> are
            skipped, and regex scanning is capped at the most recent 4,000
            characters.
          </li>
          <li>
            <strong>Always-on entries (Always on):</strong> bypass keyword
            checks and trigger on every turn as long as the entry is enabled and
            fits in the token budget.
          </li>
          <li>
            <strong>Recursive scan:</strong> off by default. Turn on{' '}
            <strong>Recursive scan</strong> in book settings and matched entry
            text is scanned to trigger other entries in recursive books, capped
            at <strong>2 steps</strong>. Entry titles are never scanned or sent
            to the model.
          </li>
        </ul>
        <p>
          When an entry also lists <strong>Secondary keys</strong>, it first
          needs a primary key match and then evaluates{' '}
          <strong>Secondary logic</strong> using the four SillyTavern modes:
        </p>
      </Prose>

      <div className="table-wrap">
        <table className="data-table">
          <caption className="visually-hidden">
            Secondary key logic modes supported by Blorple lorebooks.
          </caption>
          <thead>
            <tr>
              <th scope="col">Secondary logic</th>
              <th scope="col">SillyTavern code</th>
              <th scope="col">When the entry triggers (after a primary key hits)</th>
            </tr>
          </thead>
          <tbody>
            <tr>
              <th scope="row">AND ANY</th>
              <td><code>0</code> (default)</td>
              <td>At least one secondary key also matches</td>
            </tr>
            <tr>
              <th scope="row">NOT ALL</th>
              <td><code>1</code></td>
              <td>Not every secondary key is present</td>
            </tr>
            <tr>
              <th scope="row">NOT ANY</th>
              <td><code>2</code></td>
              <td>None of the secondary keys appear</td>
            </tr>
            <tr>
              <th scope="row">AND ALL</th>
              <td><code>3</code></td>
              <td>Every secondary key matches</td>
            </tr>
          </tbody>
        </table>
      </div>

      <Prose>
        <h2>How much of the context a lorebook can use</h2>
        <p>
          By default, active lorebooks may use up to <strong>25%</strong> of the
          active model&apos;s context window. Under <strong>Advanced</strong> in
          the book editor, the <strong>Token budget</strong> slider runs from{' '}
          <strong>5% to 60%</strong> in 5% steps (imported values are clamped
          between 1% and 100%). If multiple lorebooks are active in the same
          chat, the highest percentage among them sets the shared budget.
        </p>
        <p>
          With a 4,096-token context window, 25% gives
          lorebooks <strong>1,024 tokens</strong>. On a 2,048-token context,
          25% is <strong>512 tokens</strong>.
        </p>
        <p>
          When triggered entries exceed the budget, Blorple fills space in two
          passes: <strong>Always on</strong> entries first (sorted by higher{' '}
          <strong>Order</strong>), then keyword-triggered entries sorted by
          higher <strong>Order</strong> (default 100, slider 0 to 1000). Any
          entry that does not fit in the remaining budget is skipped. Chosen
          entries are then placed into the prompt in <strong>ascending</strong>{' '}
          order so higher-order entries sit later in the block, closer to your
          latest message.
        </p>

        <h2>How to import a SillyTavern lorebook on Android</h2>
        <p>
          Blorple reads both standalone SillyTavern World Info JSON files and
          the <code>character_book</code> embedded inside a{' '}
          <External href={CARD_SPEC_V2_URL}>Character Card V2</External> file.
          Both paths run completely offline with no network calls.
        </p>
        <ol>
          <li>
            <strong>Standalone SillyTavern JSON:</strong> open{' '}
            <strong>Settings › Prompts &amp; Templates › Lorebooks</strong>, tap
            the download icon (<strong>Import lorebook</strong>), and pick your{' '}
            <code>.json</code> file. Blorple accepts both SillyTavern&apos;s
            numbered object map and V2&apos;s array format for{' '}
            <code>entries</code>.
          </li>
          <li>
            <strong>Book inside a Character Card:</strong> open{' '}
            <strong>Settings › Prompts &amp; Templates › AI Personas</strong>,
            tap the download icon (<strong>Import Character Card</strong>), and
            pick a <code>.png</code> (reading base64 <code>chara</code> or{' '}
            <code>ccv3</code> chunks) or <code>.json</code> card. If the card
            contains a non-empty <code>character_book</code>, the preview lists
            its name and entry count. Tap <strong>Add Persona</strong> to save
            both and link the lorebook to that persona.
          </li>
        </ol>
        <p>
          Strict offline safety limits apply on import (see{' '}
          <External href={IMPORTER_URL}>LorebookImporter</External> and{' '}
          <External href={CARD_PARSER_URL}>CharacterCardParser</External>):
          lorebook JSON files up to <strong>2 MB</strong>, at most{' '}
          <strong>1,000 entries</strong> per book, at most{' '}
          <strong>8,000 characters</strong> per entry, book names truncated to
          100 characters, and character cards up to <strong>8 MB</strong>.
        </p>

        <h2>Which SillyTavern fields are imported and which are ignored</h2>
        <p>
          SillyTavern has dozens of World Info controls built for desktop setups.
          Checking <External href={IMPORTER_URL}>LorebookImporter</External>{' '}
          shows the exact split between what Blorple uses and what it skips on
          import.
        </p>
      </Prose>

      <div className="table-wrap">
        <table className="data-table">
          <caption className="visually-hidden">
            SillyTavern World Info and Character Card V2 fields imported vs
            ignored in Blorple 1.0.69.
          </caption>
          <thead>
            <tr>
              <th scope="col">Status in Blorple 1.0.69</th>
              <th scope="col">SillyTavern / Character Card V2 fields</th>
            </tr>
          </thead>
          <tbody>
            <tr>
              <th scope="row">Imported and active</th>
              <td>
                Book: <code>name</code>, <code>entries</code> (map or array),{' '}
                <code>scan_depth</code> / <code>scanDepth</code>,{' '}
                <code>budget_percent</code> / <code>budgetPercent</code>,{' '}
                <code>recursive_scanning</code> / <code>recursive</code>.
                Entry: <code>key</code> / <code>keys</code>,{' '}
                <code>keysecondary</code> / <code>secondary_keys</code>{' '}
                (dropped if <code>selective</code> is <code>false</code>),{' '}
                <code>selectiveLogic</code>, <code>content</code>,{' '}
                <code>comment</code> / <code>name</code> (UI title only),{' '}
                <code>disable</code> / <code>enabled</code>,{' '}
                <code>constant</code>, <code>order</code> /{' '}
                <code>insertion_order</code>, <code>caseSensitive</code> /{' '}
                <code>case_sensitive</code>, <code>matchWholeWords</code> /{' '}
                <code>match_whole_words</code>, <code>scanDepth</code> /{' '}
                <code>scan_depth</code>.
              </td>
            </tr>
            <tr>
              <th scope="row">Ignored on import</th>
              <td>
                <code>probability</code> and <code>useProbability</code>;{' '}
                <code>position</code>, <code>depth</code>, <code>role</code>{' '}
                and <code>outletName</code> (all matched entries go into the
                per-turn Background facts block in ascending order); fixed
                integer <code>token_budget</code> (Blorple uses percentage
                budgeting instead); <code>sticky</code>, <code>cooldown</code>{' '}
                and <code>delay</code> timers; inclusion{' '}
                <code>group</code>, <code>groupOverride</code>,{' '}
                <code>groupWeight</code> and <code>useGroupScoring</code>;
                per-entry recursion flags (<code>excludeRecursion</code>,{' '}
                <code>preventRecursion</code>, <code>delayUntilRecursion</code>);
                separate V2 <code>priority</code>; <code>extensions</code>,{' '}
                <code>vectorized</code>, <code>characterFilter</code> and
                extra match-source toggles.
              </td>
            </tr>
          </tbody>
        </table>
      </div>

      <Prose>
        <p>
          One extra detail from{' '}
          <External href={CARD_PARSER_URL}>CharacterCardParser</External>:
          Blorple replaces <code>&#123;&#123;char&#125;&#125;</code> inside a
          character card&apos;s persona prompt and first message, while lorebook
          entry text is injected as plain text without SillyTavern macro
          expansion (such as <code>&#123;&#123;user&#125;&#125;</code> or{' '}
          <code>&#123;&#123;random:...&#125;&#125;</code>).
        </p>

        <h2>How to write good entries for a small model with a short context</h2>
        <p>
          A desktop 70B model with a 32K context forgives bloated lore entries.
          A 1B to 4B phone model on a 2,048 or 4,096 context does not (see our{' '}
          <Link href="/blog/best-local-llm-8gb-android">
            8 GB Android model guide
          </Link>{' '}
          and{' '}
          <Link href="/blog/run-gguf-models-on-android">
            GGUF Android setup guide
          </Link>
          ). Six habits keep small models accurate:
        </p>
        <ul>
          <li>
            <strong>Keep each entry to 50 to 150 words:</strong> Blorple accepts
            up to 8,000 characters per entry, which is roughly 2,000 tokens and
            will exceed a 1,024-token budget on its own. Short entries let three
            or four facts trigger together.
          </li>
          <li>
            <strong>Write plain facts, not prose:</strong> names, rules,
            locations and relationships in two to four direct sentences beat a
            wall of backstory.
          </li>
          <li>
            <strong>Turn on Match whole words for short keys:</strong> without
            it, a key like <code>sol</code> fires on <code>solar</code> and{' '}
            <code>cat</code> fires on <code>catalog</code>.
          </li>
          <li>
            <strong>Split wide topics with Secondary keys:</strong> instead of
            one huge entry for a city or software module, give two smaller
            entries the same primary key and narrow each with{' '}
            <strong>AND ANY</strong> or <strong>NOT ANY</strong> secondary
            keys.
          </li>
          <li>
            <strong>Spend Always on sparingly:</strong> constant entries take
            tokens before any keyword entry runs. Reserve them for core rules
            needed on every turn, and give essential rules a higher{' '}
            <strong>Order</strong> than flavor notes so they survive tight
            budgets.
          </li>
          <li>
            <strong>Keep Scan depth low and write real names:</strong> the
            default depth of 2 messages stops old scenes from cluttering the
            current turn, and writing actual names avoids unexpanded{' '}
            <code>&#123;&#123;char&#125;&#125;</code> or{' '}
            <code>&#123;&#123;user&#125;&#125;</code> macros.
          </li>
        </ul>
        <p>
          If you want reusable task instructions rather than world facts, pair
          lorebooks with{' '}
          <Link href="/blog/skill-md-local-ai-android">
            SKILL.md agent skills
          </Link>
          , or compare how offline Android chat apps handle local models in our{' '}
          <Link href="/blog/best-offline-ai-chat-apps-android">
            Android offline AI chat app guide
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
