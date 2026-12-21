import Link from 'next/link';
import { BlogArticle } from './blog';
import { FaqList, Prose } from '../page-parts';
import { JsonLd, faqPage } from '../structured-data';
import { GITHUB_REPO } from '../config';

const SPEC_URL = 'https://agentskills.io/specification';
const PARSER_URL = `${GITHUB_REPO}/blob/main/lib/services/skill_markdown_parser.dart`;
const TOOLS_URL = `${GITHUB_REPO}/blob/main/lib/services/tool_calling_service.dart`;

const FAQ = [
  {
    question: 'What is a SKILL.md file?',
    answer:
      'A Markdown file with a short header. The header holds a name and a description, and the body holds instructions for one kind of task. An AI app shows the model the name and description, and loads the body only when the task needs it.',
  },
  {
    question: 'Can I use SKILL.md skills with a local model on Android?',
    answer:
      'Yes. Blorple imports a SKILL.md file or a ZIP of skill folders, keeps imported skills switched off until you enable them, and lets the model load an enabled skill with a tool call.',
  },
  {
    question: 'Does Blorple run the scripts inside a skill folder?',
    answer:
      'No. It reads only the SKILL.md instructions from a ZIP. Scripts, references and assets in the folder are ignored.',
  },
  {
    question: 'How long can a skill be?',
    answer:
      'The Agent Skills format allows a description of up to 1,024 characters. Blorple keeps the first 400 characters of it, and accepts instructions up to 20,000 characters. A small context window cannot hold that much, so keep skills short.',
  },
];

function External({ href, children }: { href: string; children: string }) {
  return (
    <a href={href} target="_blank" rel="noopener noreferrer">
      {children}
    </a>
  );
}

export function SkillMdLocalAiAndroidPost() {
  return (
    <BlogArticle
      path="/blog/skill-md-local-ai-android"
      kicker="Code"
      muted="SKILL.md on Android: "
      title="agent skills for a model on your phone."
      breadcrumb="SKILL.md skills on Android"
      lede="A SKILL.md file is a name, a description and instructions in plain Markdown. Blorple imports them, keeps them off until you say so, and loads one only when the task calls for it."
      published="2026-12-21"
      schemaTitle="SKILL.md on Android: Agent Skills for a Local AI Model"
      schemaDescription="What a SKILL.md agent skill is, the format rules, how to import one into Blorple on Android, how the model loads it, and the limits for small contexts."
      relatedPaths={[
        '/blog/mcp-server-on-android',
        '/blog/mobile-coding-agents-setup',
        '/blog/stop-coding-agent-rm-rf',
        '/blog/local-llm-crashes-loading-model-android',
      ]}
      sources={[
        { label: 'Agent Skills specification', href: SPEC_URL },
        { label: 'Blorple SKILL.md parser', href: PARSER_URL },
        { label: 'Blorple tool registry (load_skill)', href: TOOLS_URL },
      ]}
      ctaTitle="Teach your phone model a job."
      ctaBody="Blorple is a free, MIT-licensed Android app with no account. Import a SKILL.md, switch it on, and type its name to use it."
    >
      <JsonLd data={faqPage(FAQ)} />

      <Prose>
        <p>
          A skill is a reusable set of instructions with a label. You write it
          once, such as how to review a pull request or how to answer in your
          house style, and the model reads it when a task matches. The format
          is a <code>SKILL.md</code> file, defined in the open{' '}
          <External href={SPEC_URL}>Agent Skills specification</External>, and
          the same file works in more than one app.
        </p>

        <h2>What goes in a SKILL.md file?</h2>
        <p>
          A header between two <code>---</code> lines, then the instructions.
          The specification requires two header fields:
        </p>
      </Prose>

      <div className="table-wrap">
        <table className="data-table">
          <caption className="visually-hidden">
            Required SKILL.md fields in the Agent Skills specification.
          </caption>
          <thead>
            <tr>
              <th scope="col">Field</th>
              <th scope="col">Rule in the specification</th>
              <th scope="col">What Blorple does</th>
            </tr>
          </thead>
          <tbody>
            <tr>
              <th scope="row">
                <code>name</code>
              </th>
              <td>
                Up to 64 characters, lowercase letters, numbers and hyphens
              </td>
              <td>Turns it into a safe lowercase id and avoids clashes</td>
            </tr>
            <tr>
              <th scope="row">
                <code>description</code>
              </th>
              <td>Up to 1,024 characters. Says what it does and when to use it</td>
              <td>Keeps the first 400 characters</td>
            </tr>
          </tbody>
        </table>
      </div>

      <Prose>
        <pre>
          <code>
            {`---
name: pr-review
description: Review a pull request. Use when the user pastes a diff.
---

Read the diff. List risks first, then style issues. Keep it under 10 lines.`}
          </code>
        </pre>

        <h2>How do I add a skill in Blorple?</h2>
        <ol>
          <li>
            Open the <strong>Agent Skills</strong> screen and choose import.
          </li>
          <li>
            Pick a <code>SKILL.md</code> file, a <code>.zip</code> of skill
            folders, or a <code>.json</code> pack.
          </li>
          <li>
            Review the skill. Imported skills start <strong>disabled</strong>,
            so nothing reaches the model until you switch it on.
          </li>
          <li>
            Enable it. From then on the model sees its name and description
            whenever a chat can use tools.
          </li>
        </ol>
        <p>
          A ZIP can be up to 2 MB. Blorple reads the <code>SKILL.md</code> in
          each folder and ignores everything else in it, so a skill that depends
          on bundled scripts will not run them. The import rules are in the{' '}
          <External href={PARSER_URL}>open source parser</External>.
        </p>

        <h2>How does the model use a skill?</h2>
        <p>
          Two ways. First, you type <code>/pr-review</code> (the skill&apos;s
          name) in your message, and Blorple puts that skill&apos;s full
          instructions into the turn. Second, the model sees a short list of
          enabled skills, one line each with name and description, and can call
          a tool named <code>load_skill</code> to read the full instructions
          when a task fits. This is the idea behind the specification: show the
          label first, load the body only when needed, so the context stays
          free. The{' '}
          <External href={TOOLS_URL}>tool registry</External> defines the call.
        </p>

        <h2>What limits matter on a phone?</h2>
        <ul>
          <li>
            <strong>Context size.</strong> Blorple accepts up to 20,000
            characters of instructions, roughly 5,000 tokens. A 4,096-token
            window cannot hold that next to your chat. Keep skills under a page.
          </li>
          <li>
            <strong>Description quality.</strong> The model picks a skill from
            the description alone. Write what it does and when to use it, in one
            or two sentences.
          </li>
          <li>
            <strong>Small models skip tools.</strong> A 1B model can ignore{' '}
            <code>load_skill</code>. Typing <code>/name</code> yourself works
            with any model once the skill is enabled.
          </li>
          <li>
            <strong>Share your own.</strong> Blorple can export any skill as a
            portable <code>SKILL.md</code> with the header filled in.
          </li>
        </ul>
        <p>
          Skills sit next to tools you connect yourself. For connecting tool
          servers, see{' '}
          <Link href="/blog/mcp-server-on-android">MCP on Android</Link>, and
          for keeping an agent from running dangerous commands, see{' '}
          <Link href="/blog/stop-coding-agent-rm-rf">
            stopping a coding agent from running rm -rf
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
