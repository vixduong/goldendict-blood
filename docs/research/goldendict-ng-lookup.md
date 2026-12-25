# GoldenDict-ng lookup behaviour and how to extract reference results

Read from [xiaoyifang/goldendict-ng](https://github.com/xiaoyifang/goldendict-ng) at commit `6cf0a61af85696b1b00985f13c436df40e16f444` (2026-12-25). Paths below are relative to that commit; `:N` is a line number. Nothing was built or run: statements about behaviour are read from the code, examples are worked out from it, and anything marked **inferred** goes further than the code shows.

The release `v26.11.3` (tag commit `19ec72d42`) has no change in the lookup code against this commit: `git diff --stat` over `src/` lists only `common/utils.cc` (Windows window activation), `config.cc`/`.hh` and `ui/mainwindow.cc`/`.hh` (new-release notice, website script cleanup) and the dictionary source editor (`ui/edit_dictionaries.*`, `ui/edit_sources_models.*`).

## Short answer

- Folding is NFKD, then removal of combining marks, spaces and punctuation, then full case folding. It does **not** turn `đ` into `d`, so `tu dien` does not find `từ điển`.
- Suggestions and Articles match differently. Suggestions ignore diacritics, spaces and punctuation. Article lookup is diacritic- and space-sensitive by default.
- Suggestions include Headwords in which the query starts a later word. Each Dictionary returns at most 40, then the merged list is ranked by score, length difference and text.
- Articles are shown per Dictionary in group order. StarDict synonyms found in one Dictionary apply to all; MDict redirects stay inside their Dictionary.
- There is no edit-distance matching. "Close words" is a shortened-prefix search shown only on the not-found page, and recovers only errors near the end of the query.
- No command-line output, headless mode, library target or tests. The smallest reliable capture tool is a second executable built from the same sources.

## 1. Folding

`Folding::apply` (`src/common/folding.cc:21`) does, in order:

1. Unicode NFKD.
2. Remove every `\p{M}` (marks) and `\p{Z}` (separators) (`src/common/globalregex.hh:90`).
3. Remove punctuation (Qt `isPunct`, the `P*` categories). Symbols such as `+ = $` are not punctuation and stay.
4. Full case folding from a table generated from Unicode `CaseFolding.txt` (`src/common/inc_case_folding.hh`).

The index key of every Headword and every typed prefix goes through it (`src/dict/btreeidx.cc`, `IndexedWords::addWord` at `:1072`, `findMatches` at `:158`). A query that folds to nothing (punctuation only) falls back to whitespace removal alone (`findArticles`, `:66`).

### Vietnamese

- Tone marks and `ă â ê ô ơ ư` decompose under NFKD into a base letter plus marks, so they are ignored by Folding ([UnicodeData.txt](https://www.unicode.org/Public/UCD/latest/ucd/UnicodeData.txt), for example U+01A1 = U+006F U+031B).
- `đ` (U+0111) has no decomposition (same file), and case folding only maps `Đ` to `đ` (`src/common/inc_case_folding.hh:212`). Therefore `từ điển` folds to `tuđien` and `tu dien` folds to `tudien`: no match. `dien` does not find `điển`; `đien` does.
- This contradicts the example under **Folding** in `GLOSSARY.md` (`tu dien` matches `từ điển`). Parity with the Reference App and that example cannot both hold. A decision is needed.
- `hoà` and `hòa` fold to the same key, so each is suggested for the other, but neither opens the other's Article (section 3).
- NFC and NFD spellings give the same index key.

## 2. Suggestions

### Which Headwords are candidates

The main window trims the text and calls `WordFinder::prefixMatch` with a maximum of 40 (`src/ui/mainwindow.cc:3225`). The default search mode is Prefix (`src/config.hh:386`); Suffix and MultiWord modes exist and are not covered here.

- Each Headword is indexed under its folded full text **and** under the folded remainder starting at each later word (words split at whitespace or punctuation) (`src/dict/btreeidx.cc:1072`). Prefix search accepts these middle matches (`allowMiddleMatches` is true, `:398` and `:493`). Typing `đien` can suggest `từ điển`.
- A later-word entry is skipped when its key already holds 1024 entries; the entry for the start of a Headword is always added (`:1144`).
- A query containing `*`, `?`, `[` or `]` switches to wildcard matching even in Prefix mode (`src/dict/btreeidx.cc:158` onwards). Capture queries should avoid these characters or escape them.
- StarDict and MDict Headwords longer than 100 characters are cut in the index: both call `addWord` without a size, so the default 100 applies (`src/dict/btreeidx.hh:292`, `src/dict/stardict.cc:1850`, `src/dict/mdx.cc:1246`), not the configured `maxHeadwordSize` of 256.
- MDict header options `KeyCaseSensitive` and `StripKey` are not referenced anywhere in `src/`; the Folding above applies to every MDict Dictionary.
- **Each Dictionary stops at 40 matches in index order** (folded key, code point order), before any ranking (`src/dict/btreeidx.cc:404`).

### Merge and ranking

In `WordFinder::updateResults` (`src/wordfinder.cc:339`):

- Duplicates are merged on simple case folding (`:386`). If two variants differ, the shown text becomes the lowercase form (`:417`). No Unicode normalisation is applied to this merge key, so **inferred**: NFC and NFD copies of one Headword appear twice.
- Each result gets the best score below (`:223`, `computeMatchScore` at `:289`):

| Score | Meaning |
|---|---|
| 100 | equal after simple case folding |
| 95 / 90 / 85 / 80 | equal after also applying full case folding / mark removal / punctuation removal / whitespace removal |
| 75 / 70 / 65 | the query appears as whole word(s) inside: as typed / without marks / without punctuation |
| 60 / 55 / 50 / 45 | prefix: as typed / without marks / without punctuation / without whitespace |
| 0 | anything else (for example a partial word in the middle) |

- Order: score descending, then difference in length from the query ascending, then the text in code point order (`src/wordfinder.hh:189`). Dictionary order does not affect the result.
- At most 500 are returned (`src/wordfinder.cc:221`).

A whole-word middle match (75) ranks above a plain prefix match (60). Because of the per-Dictionary cap, an implementation that ranks all candidates will return a different top of the list for short queries.

## 3. Article lookup and assembly

### What counts as the same Headword

`findArticles` finds the folded key, then `antialias` drops entries (`src/dict/btreeidx.cc:899`) unless the full Headword equals the query after NFC and simple case folding. Defaults:

- `ignoreDiacritics` = false (`src/config.cc:129`). When true, marks are removed on both sides (still not `đ`).
- `ignorePunctuation` = true (`src/config.cc:130`): punctuation and whitespace are trimmed from the ends only.

So `hoa` does not open `hoà`, and `icecream` does not open `ice cream`, although both pairs are suggested.

### Across Dictionaries

`ArticleRequest` (`src/article_maker.cc:477`):

1. Asks every Dictionary for `findHeadwordsForSynonym(word)` and takes the **union** of the answers (`:514`, `:524`).
2. Calls `getArticle(word, union, ...)` on every Dictionary (`:568`). A synonym known to one Dictionary therefore pulls the main Headword's Article from the others.
3. Emits one `<article class="gdarticle" data-gd-id="...">` per Dictionary, in the group's order; Dictionaries with no result are omitted (`:653`, `:689`). Collapsing big Articles is off by default (`src/config.cc:152`).

### StarDict

- Synonyms: entries from `.syn` are indexed pointing at the main entry's Article. `findHeadwordsForSynonym` returns the main Headwords that differ from the query, looking at no more than 10 index links (`src/dict/stardict.cc:1235`, `:1244`). Enabled by default (`src/config.cc:157`).
- `getArticle` (`:1328`) collects links for the query and, if there are fewer than 100 synonyms, for each of them (skipping any with more than 100 links). Only the first 10 links are loaded, de-duplicated by Article offset (`:1363`).
- Within one Dictionary, Articles whose Headword equals the query come first, then the rest; each group is sorted by case-folded Headword, not file order (`:1351`, `:1389`). Each is preceded by `<h3 class="sdct_headwords">`.
- The body is converted per type code (`handleResource`, `:444`): HTML links and resources are rewritten, XDXF is converted to HTML, and so on.

### MDict

- `getArticle` (`src/dict/mdx.cc:518`) takes links for the query, then for each synonym from the union, in chain order, with no cap, de-duplicated by offset.
- A record starting `@@@LINK=` is a redirect: the target is looked up and appended to the end of the chain (`:581`). Loops end because offsets are de-duplicated. The redirect lookup does not pass `ignoreDiacritics`.
- MDict does not override `findHeadwordsForSynonym` (default returns nothing, `src/dict/dictionary.cc:197`), so redirects do not spread to other Dictionaries.
- The emitted HTML is not the stored record: stylesheet substitution, link and resource URL rewriting, renaming of `html`/`head`/`body` tags and CSS isolation are applied (`loadArticle` at `:851`, `filterResource` at `:889`).

### Nothing found

The page says so, then runs `stemmedMatch` (`src/article_maker.cc:812`): the query is shortened by up to 3 characters, not below 3, and Headwords starting with it and at most 3 characters longer than the original query are collected (`src/wordfinder.hh:122`, `src/dict/btreeidx.cc` `findMatches`). Each Dictionary gives about 30 at most; at most 15 are listed as "Close words", ranked by shared leading characters (`src/wordfinder.cc:579`). For queries of several words it also lists compound expressions and individual words (`src/article_maker.cc:860`, `:1021`).

Only errors within the last 3 folded characters, with at least 3 correct characters before them, can be recovered: `helo` is shortened to `hel` and finds `hello`; `recieve` is shortened only to `reci` and does not find `receive`. For the "close matches" item in the plan, the Reference App therefore gives a limited baseline, on the not-found page only, and none in the Suggestion list.

## 4. Capturing reference results

### What exists

- Command line options: help, log to file, group, popup group, popup, main window, toggle popup, no TTS, reset window state, version, and a positional word (`src/main.cc:144`). The word opens the GUI (or is sent to the running instance, `:391`). None prints results.
- One `qt_add_executable` in `CMakeLists.txt:148`; no library target and no test target. The repository holds no StarDict or MDict test files.

### Recommended: a second executable (**inferred**, not built)

Add a target that compiles the same sources with its own `main` in place of `src/main.cc`. It needs a running Qt event loop, because `ArticleRequest` uses queued connections (`src/article_maker.cc:477` onwards):

1. Point `HOME` at a temporary directory. Without a `portable` folder, macOS config and indexes live in `~/.goldendict` (`src/config.cc:2457`), and Qt reads `HOME` ([QDir](https://doc.qt.io/qt-6/qdir.html)).
2. Build a `Config::Class` with the fixture paths and pass it to `GlobalBroadcaster::instance()->setConfig`. Article lookup dereferences the preferences (`src/dict/btreeidx.cc:899` onwards), which are null without it (`src/common/globalbroadcaster.cc:48`).
3. Call `loadDictionaries` (`src/dict/loaddictionaries.cc:233`; it creates widgets, so it needs a `QApplication`, for example with `QT_QPA_PLATFORM=offscreen`).
4. Call `setSynonymSearchEnabled( true )` on each Dictionary, as the main window does (`src/ui/mainwindow.cc:2145`); the field has no initialiser in `src/dict/dictionary.hh:314`.
5. Suggestions: `WordFinder::prefixMatch(query, dicts, 40)`, wait for `finished` (not `updated`), read `getResults()`.
6. Articles: `ArticleMaker::makeDefinitionFor(query, groupId, {}, {})` (`src/article_maker.cc:335`; an unknown group id means all Dictionaries), wait for `finished`, read the data.
7. Write JSON.

Compare per query: the ordered Suggestion strings; and for Articles the ordered list of (Dictionary name, normalised Article text). Headwords can also be compared for StarDict, which emits them as `<h3 class="sdct_headwords">`; MDict output is only `<div class="mdict">` around each record (`src/dict/mdx.cc:518`), so comparing its Headwords needs the harness to query the index itself. Do not compare raw HTML, which embeds Dictionary ids derived from file paths (`src/dict/dictionary.cc:583`). Build the group order explicitly rather than relying on load order.

### No-build alternative (**inferred**, not run)

The release page has a macOS arm64 DMG ([v26.11.3](https://github.com/xiaoyifang/goldendict-ng/releases/tag/v26.11.3)). Start it with `QTWEBENGINE_REMOTE_DEBUGGING=<port>` ([Qt WebEngine debugging](https://doc.qt.io/qt-6/qtwebengine-debugging.html)), send words with `GoldenDict-ng <word>`, and read the Article DOM over the DevTools protocol. It covers Articles only: the Suggestion list is a Qt widget, not part of the web page. Whether a temporary `HOME` also isolates it from an already running instance was not determined.

## 5. Test fixtures

### Recommended: write our own

Small StarDict and MDict files committed to the repo, covering `đ`, NFC and NFD, tone placement (`hoà`/`hòa`), `.syn`, `@@@LINK=`, case variants, middle-of-Headword matches, punctuation, and more than 40 Headwords with one prefix. StarDict is specified in [StarDictFileFormat](https://github.com/huzheng001/stardict-3/blob/master/dict/doc/StarDictFileFormat). MDX files can be produced with [writemdict](https://github.com/zhansliu/writemdict) (MIT, read at `f0240b3`) or [mdict-utils](https://github.com/liuyug/mdict-utils) (MIT, read at `64e15b9`). No fixture was generated or tried.

### Published dictionaries

| Dictionary | Format | Licence as stated by the publisher | Note |
|---|---|---|---|
| [FreeDict eng-fra 0.1.6](https://download.freedict.org/dictionaries/eng-fra/0.1.6/freedict-eng-fra-0.1.6.stardict.tar.xz) | StarDict | GPL-2.0-or-later (`.ifo`, `COPYING`) | 8,799 Headwords, HTML, about 220 KB, no `.syn` |
| [OVDP](https://sourceforge.net/projects/ovdp/files/Stardict/) | StarDict | GPLv2 on the [project page](https://sourceforge.net/projects/ovdp/) | Vietnamese; provenance of individual files not checked |
| [OpenRussian_MDict](https://github.com/Holence/OpenRussian_MDict) (`3e3a6b4`) | MDX | CC BY-SA 4.0 (repository licence) | release zip about 31 MB, uses `@@@LINK=`; not downloaded |

[FreeDict's database](https://freedict.org/freedict-database.json) lists StarDict releases for many pairs; no entry with `vie` in its name was found. No freely licensed Vietnamese MDict was found (one web search).

## Not determined

- Whether the proposed second executable links and runs headless.
- Whether the DevTools route works with the release build.
- Behaviour of anything inside the rendered page (scripts, CSS).
- The default order of newly added Dictionaries in the "All" group.
