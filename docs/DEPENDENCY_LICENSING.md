# Dependency licensing, security and backend strategy

Assessed 2026-10-15 (pass 2). Sources are the package pages and vendor pages
named below, fetched on that date. This is an engineering assessment, not legal
advice; the maintainer should confirm anything marked "needs maintainer".

Blorple's own source is MIT. A dependency's license is separate: the MIT
license of this repository does not relicense a dependency, and users who fork,
rebuild or redistribute the app are bound by each dependency's own terms.

## 1. PDF text extraction: PDFium

Decided 2026-12-22 (#382): the app reads PDF text with
[`pdfium_dart`](https://pub.dev/packages/pdfium_dart) 0.2.5 instead of
`syncfusion_flutter_pdf`.

| Question | Finding |
| --- | --- |
| Why change | Syncfusion's licence is not an open-source one. It asks open-source projects to register and has revenue and team-size limits, which also kept the app out of FOSS-only stores |
| Binding | MIT |
| Engine | PDFium, the engine in Chrome: BSD-3-Clause and Apache-2.0 |
| Where the binary comes from | The package's build hook downloads PDFium `chromium/7811` over HTTPS from [bblanchon/pdfium-binaries](https://github.com/bblanchon/pdfium-binaries). It does not check a hash |
| Version | 0.3 and later need Dart 3.13. Update it together with Flutter |
| Used where | Only `lib/services/pdfium_text_backend.dart` |

Both engines were run on the same files before the switch: Latin, Cyrillic,
Greek and Korean text, small tables, a 200-page document and a third-party
file. Every page gave the same text. `test/services/pdf_ingestion_test.dart`
keeps the page order, non-Latin, damaged-file and password cases.

## 2. `cactus` (removed)

Blorple ran models through `cactus` 1.3.0 until version 1.0.68. The package was
archived upstream in July 2026 and switched telemetry on by default. Everything
it did now runs on `llamadart` (llama.cpp and LiteRT-LM): chat, document search
and speech. The package is no longer a dependency, and its catalog server is no
longer contacted.

Models in the old format (`config.txt` plus `.weights`) do not run any more.
Blorple lists them as "Old format" so you can delete them and get the space
back. Documents indexed with an old embedding model ask to be indexed again.

## 3. Web Edition npm advisories (re-assessed individually)

`npm audit --omit=dev`: 9 advisories before, **0 after**.

| Package (severity) | Reachability | Action |
| --- | --- | --- |
| `next` 16.3.5 (critical, several) | Framework in production | Updated to 16.4.1 in pass 1 |
| `js-yaml` via `@mdxeditor/editor` (high/moderate) | No importer anywhere in `src/` | Dependency removed |
| `prismjs`, `refractor` via `react-syntax-highlighter` (moderate) | No importer in `src/` | Dependency removed |
| `deepmerge-ts` via `prisma` / `@prisma/config` (high) | Only `src/lib/db.ts`, which nothing imported; build-time CLI | `prisma`, `@prisma/client`, `src/lib/db.ts`, `prisma/` removed |
| `sharp` (high: libvips, libheif, librsvg) | Next image optimizer; the app uses no `next/image` and no remote image patterns | Upgraded 0.34 to 0.35.5 |
| `source-map-js` (high) | Build-time | Cleared by pass-1 `npm audit fix` |

Remaining, dev-only (`npm audit`, not `--omit=dev`): `braces` via
`eslint-config-next > @next/eslint-plugin-next > fast-glob > micromatch`
(stack-exhaustion DoS on deeply nested glob patterns). It is not shipped, the
lint config supplies no untrusted patterns, and npm's only offered "fix" is a
downgrade to `eslint-config-next@14`, so it is accepted and tracked.

`webapp/bun.lock` is stale relative to `package-lock.json`. CI uses npm. Either
regenerate it with Bun or delete it; this pass did not touch it because Bun
was not available to verify the result.

## 4. Weekly scan

`.github/workflows/dependency-scan.yml` checks `pubspec.lock`,
`webapp/package-lock.json`, `webapp/bun.lock` and `bridge/go.mod` against the
[OSV database](https://osv.dev) every Monday, and on pull requests that change
them. Findings open one issue labelled `area: qa`. To accept a finding, add it
to `osv-scanner.toml` with a reason and an end date.

It does not see Android libraries that Gradle adds, or the native engines that
packages download (llama.cpp, LiteRT-LM, PDFium). Check those by hand when their
package is updated.

## 5. Service logos

`assets/connector_logos/` holds the logos shown next to connectors and on the
backup screens, unmodified apart from sizing attributes. They are trademarks of
their owners and only identify the service being connected.

| Files | Source |
|---|---|
| `airtable`, `atlassian`, `github`, `huggingface`, `linear`, `notion`, `sentry`, `supabase`, `todoist` | [gilbarbara/logos](https://github.com/gilbarbara/logos) (CC0 1.0) |
| `context7` | [upstash/context7](https://github.com/upstash/context7) |
| `obsidian` | [obsidian.md](https://obsidian.md) |
