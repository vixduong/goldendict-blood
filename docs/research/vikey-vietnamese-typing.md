# Vikey: how it recognises Vietnamese typing

Research for [issue #20](https://github.com/vixduong/goldendict-blood/issues/20), checked 2026-12-25. Vikey at commit `56321d2e` (release 1.0.34), `pkg/ui` at Blood 0.0.23 (commit `f3fc22cb`). Nothing was built or run: "does" means the source says so or the code is there.

Source marks: **[V]** Vikey's own material (site, repository, code, decision log). **[A]** Apple. **[B]** Blood source. **[O]** another source. *Inferred:* my conclusion, stated by no source.

## Short answer

- Vikey is the macOS menu-bar typing tool at [vikey.app](https://vikey.app/en/), source [tonyminibot/Vikey](https://github.com/tonyminibot/Vikey), by Tony Dinh, GPL-3.0, derived from OpenKey.
- It is **not an input method**. It watches keys with an event tap, lets Telex letters through or swallows them, and rewrites a word by sending Backspace and new text.
- Telex only (three variants). No VNI, no macros.
- What sets it apart: at the end of a word it decides whether the keys were English or Vietnamese, fixes the word and switches language.
- That end-of-word fix runs at space or punctuation, **never at Enter**.
- *Inferred:* an app needs no special support beyond applying Backspace and inserted text in order. `pkg/ui`'s ignored `replacementRange` does not affect Vikey.

## Which product

The owner gave a name and no link. The exact name and a Vietnamese typing tool on macOS still match several projects:

| Project | What it is (from its own repository, [O] unless it is the chosen one) |
| --- | --- |
| [tonyminibot/Vikey](https://github.com/tonyminibot/Vikey), [vikey.app](https://vikey.app/en/) | **Chosen.** C++ engine and Swift app, GPL-3.0, source available; 316 stars, 84 forks |
| [hkvn/ViKey](https://github.com/hkvn/ViKey) | OpenKey fork, GPL-3.0; Telex, VNI, macros |
| [sunnysideprojects/vikey](https://github.com/sunnysideprojects/vikey) | Swift, UniKey-style, Telex and VNI |
| [vnntsu/vikey](https://github.com/vnntsu/vikey) | Rust engine, MIT, Telex and VNI |
| [mainhatduy/better-vikey](https://github.com/mainhatduy/better-vikey) | Rust, GPL-3.0, developed from EVKey |
| [phuongtai/ViKey](https://github.com/phuongtai/ViKey) | Swift, Telex, no licence file reported by GitHub |

A search also listed `kmis8x/ViKey`, which GitHub's API answered with 404. There are also many forks of the chosen repository.

Why the first one: the copy of Vikey on the development Mac has bundle id `com.devuap.vikey`, version 1.0.34 and Apple team `3H6967F79Y`, the same three values as the repository's [project.yml](https://github.com/tonyminibot/Vikey/blob/56321d2e8dd183ed8c2ec502e72a83b5e6389bd3/project.yml). *Inferred:* this is the app the owner means.

- Author: Tony Dinh; based on OpenKey by Tuyen Mai. [V] [README](https://github.com/tonyminibot/Vikey/blob/56321d2e8dd183ed8c2ec502e72a83b5e6389bd3/README.md)
- Licence GPL-3.0, source public. [V] [README](https://github.com/tonyminibot/Vikey/blob/56321d2e8dd183ed8c2ec502e72a83b5e6389bd3/README.md) Built-in word statistics come from data sets with their own licences. [V] [ACKNOWLEDGEMENTS](https://github.com/tonyminibot/Vikey/blob/56321d2e8dd183ed8c2ec502e72a83b5e6389bd3/ACKNOWLEDGEMENTS.md)
- Platforms: macOS (13+), Windows, Linux, iOS, Android. [V] [README](https://github.com/tonyminibot/Vikey/blob/56321d2e8dd183ed8c2ec502e72a83b5e6389bd3/README.md), [project.yml](https://github.com/tonyminibot/Vikey/blob/56321d2e8dd183ed8c2ec502e72a83b5e6389bd3/project.yml)

## Recognition method

### Where it sits

- A session-wide `CGEventTap`, with Accessibility permission. [V] [VikeyCore.mm](https://github.com/tonyminibot/Vikey/blob/56321d2e8dd183ed8c2ec502e72a83b5e6389bd3/App/Core/VikeyCore.mm#L1476-L1485), [FAQ](https://vikey.app/en/faq)
- To change text it posts Backspace key presses and key events carrying a Unicode string. It uses no marked text and no input-method API. [V] [VikeyCore.mm](https://github.com/tonyminibot/Vikey/blob/56321d2e8dd183ed8c2ec502e72a83b5e6389bd3/App/Core/VikeyCore.mm#L600-L640)
- On most rewrites, in every app but Spotlight, it first types an invisible U+202F and sends one extra Backspace, to dismiss inline autocomplete. No setting changes this. [V] [VikeyCore.mm](https://github.com/tonyminibot/Vikey/blob/56321d2e8dd183ed8c2ec502e72a83b5e6389bd3/App/Core/VikeyCore.mm#L712-L739)
- It stays out when the active keyboard or input source is for a language other than English, unless the user says otherwise per keyboard. Apple's Vietnamese input source declares `vi`, so the two do not both transform keys. [V] [VikeyCore.mm](https://github.com/tonyminibot/Vikey/blob/56321d2e8dd183ed8c2ec502e72a83b5e6389bd3/App/Core/VikeyCore.mm#L281-L317); *inferred* for the last clause.

### Telex rules

- Telex, Simple Telex 1 and Simple Telex 2. No VNI, Unicode output only. [V] [FAQ](https://vikey.app/en/faq), [D10](https://github.com/tonyminibot/Vikey/blob/56321d2e8dd183ed8c2ec502e72a83b5e6389bd3/DECISIONS.md#L1028), [D56](https://github.com/tonyminibot/Vikey/blob/56321d2e8dd183ed8c2ec502e72a83b5e6389bd3/DECISIONS.md#L388)
- `s f r x j` are tones, `z` removes a mark, `aa ee oo`, `aw ow uw`, `dd` make â ê ô ă ơ ư đ. In plain Telex `[` gives ơ, `]` gives ư and a lone `w` gives ư. [V] [Engine.cpp](https://github.com/tonyminibot/Vikey/blob/56321d2e8dd183ed8c2ec502e72a83b5e6389bd3/Engine/Engine.cpp#L1120-L1240), [D56](https://github.com/tonyminibot/Vikey/blob/56321d2e8dd183ed8c2ec502e72a83b5e6389bd3/DECISIONS.md#L388)
- Modifiers may come later in the word: `truowfng`, `truongwf`, `truwownfg` all give `trường`. [V] [D5](https://github.com/tonyminibot/Vikey/blob/56321d2e8dd183ed8c2ec502e72a83b5e6389bd3/DECISIONS.md#L1220)
- Tone position follows the new or old style (`hoà` / `hòa`); new is the default. [V] [README](https://github.com/tonyminibot/Vikey/blob/56321d2e8dd183ed8c2ec502e72a83b5e6389bd3/README.md), [VikeyCore.mm](https://github.com/tonyminibot/Vikey/blob/56321d2e8dd183ed8c2ec502e72a83b5e6389bd3/App/Core/VikeyCore.mm#L72)
- Pressing a tone key twice undoes the tone and switches to English. [V] [D19](https://github.com/tonyminibot/Vikey/blob/56321d2e8dd183ed8c2ec502e72a83b5e6389bd3/DECISIONS.md#L869)

### Validity checks and English words

- A syllable is checked as initial consonant, vowel group and final consonant from tables; finals such as `ch` and `t` restrict which tones are allowed. [V] [Engine.cpp](https://github.com/tonyminibot/Vikey/blob/56321d2e8dd183ed8c2ec502e72a83b5e6389bd3/Engine/Engine.cpp#L204-L326)
- At the end of a word an invalid result is put back to the typed keys (on by default). [V] [Engine.cpp](https://github.com/tonyminibot/Vikey/blob/56321d2e8dd183ed8c2ec502e72a83b5e6389bd3/Engine/Engine.cpp#L2229-L2300)
- Auto switch uses built-in lists (about 6,900 Vietnamese syllables, 41,000 English words) with frequencies. In Vietnamese mode an English word is restored and the mode flips to English; in English mode Telex keys that form a real syllable are converted. Words that read both ways are decided by frequency and neighbouring words, and up to two earlier words can be rewritten. [V] [D5](https://github.com/tonyminibot/Vikey/blob/56321d2e8dd183ed8c2ec502e72a83b5e6389bd3/DECISIONS.md#L1220), [FAQ](https://vikey.app/en/faq), [Engine.cpp](https://github.com/tonyminibot/Vikey/blob/56321d2e8dd183ed8c2ec502e72a83b5e6389bd3/Engine/Engine.cpp#L1282-L1326)
- Most words with two or more capitals, and words glued to `. _ - /`, are left alone; in English mode, programming terms count as English (in Vietnamese mode `var` stays `vả`). [V] [D5](https://github.com/tonyminibot/Vikey/blob/56321d2e8dd183ed8c2ec502e72a83b5e6389bd3/DECISIONS.md#L1220), [D6](https://github.com/tonyminibot/Vikey/blob/56321d2e8dd183ed8c2ec502e72a83b5e6389bd3/DECISIONS.md#L1200)
- **Enter never changes the word before it.** `push` then Enter in Vietnamese mode sends `púh`; `lamf` then Enter in English mode sends `lamf`. A space or dot triggers the fix. [V] [D62](https://github.com/tonyminibot/Vikey/blob/56321d2e8dd183ed8c2ec502e72a83b5e6389bd3/DECISIONS.md#L304)
- Undo of an automatic fix: the first Backspace removes the space, the second restores the typed keys. [V] [D61](https://github.com/tonyminibot/Vikey/blob/56321d2e8dd183ed8c2ec502e72a83b5e6389bd3/DECISIONS.md#L326) (the README and FAQ still describe a single Delete).
- The author reports 99.73% correct words on mixed text against 97.85% for a plain Telex keyboard; not independently checked. [V] [FAQ](https://vikey.app/en/faq)

### Shortcuts, macros, other features

- Macros (gõ tắt) were removed. [V] [D10](https://github.com/tonyminibot/Vikey/blob/56321d2e8dd183ed8c2ec502e72a83b5e6389bd3/DECISIONS.md#L1028)
- Switch hotkey (⌥Z by default), language remembered per app and optionally per website, excluded apps, emoji picker, teencode spelling, Dvorak and other layouts. [V] [FAQ](https://vikey.app/en/faq), [README](https://github.com/tonyminibot/Vikey/blob/56321d2e8dd183ed8c2ec502e72a83b5e6389bd3/README.md), [VikeyCore.mm](https://github.com/tonyminibot/Vikey/blob/56321d2e8dd183ed8c2ec502e72a83b5e6389bd3/App/Core/VikeyCore.mm#L1297)

## Compared with the built-in macOS Vietnamese input

- macOS 27.2 ships Telex, Simple Telex, VNI and VIQR, built on the UniKey engine. [A] Input-mode list and copyright string in `/System/Library/Input Methods/VietnameseIM.app` on the development Mac.
- The built-in method underlines text while composing; Vikey-style tools that use Backspace do not. [O] [hkvn/ViKey README](https://github.com/hkvn/ViKey) says this of the default input method.
- Automatic English/Vietnamese switching, restore of English words and per-app memory are Vikey features ([V], above). *Inferred:* the built-in method has no automatic language switching. Not determined: its spell check, restore and tone-placement behaviour (Apple's support pages answered 429).

## What an app has to do

### The contract

- A custom text view either subclasses `NSTextView` or implements `NSTextInputClient`. [A] [NSTextInputClient](https://developer.apple.com/documentation/appkit/nstextinputclient)
- Key events go to the input system through `interpretKeyEvents`, which calls back `insertText` and `doCommandBySelector`. [A] [interpretKeyEvents](https://developer.apple.com/documentation/appkit/nsresponder/interpretkeyevents(_:))
- Composition uses `setMarkedText`; `replacementRange` on it and on `insertText` names text to replace, and `selectedRange`, `markedRange` and `attributedSubstring` answer in terms of the whole document. [A] [insertText](https://developer.apple.com/documentation/appkit/nstextinputclient/inserttext(_:replacementrange:)), [setMarkedText](https://developer.apple.com/documentation/appkit/nstextinputclient/setmarkedtext(_:selectedrange:replacementrange:)), [markedRange](https://developer.apple.com/documentation/appkit/nstextinputclient/markedrange())
- Frameworks may ignore the Unicode string on a synthetic key event and translate the key code themselves. [A] [keyboardSetUnicodeString](https://developer.apple.com/documentation/coregraphics/cgevent/keyboardsetunicodestring(stringlength:unicodestring:))

### What `pkg/ui` implements at 0.0.23

- The Metal view declares `NSTextInputClient` and has its methods. [B] [shell_mac.m](https://github.com/anomalyco/blood/blob/f3fc22cb0beab5bef698feaf274a7d472deb61af/pkg/ui/mac/shell_mac.m#L1640-L1870)
- `insertText` and `setMarkedText` ignore `replacementRange`; `selectedRange` and `markedRange` are document positions in UTF-16 units, as Apple specifies. `attributedSubstring` returns only preedit text, nothing for committed text. [B] [shell_mac.m](https://github.com/anomalyco/blood/blob/f3fc22cb0beab5bef698feaf274a7d472deb61af/pkg/ui/mac/shell_mac.m#L1641-L1842), [layout.blood](https://github.com/anomalyco/blood/blob/f3fc22cb0beab5bef698feaf274a7d472deb61af/pkg/ui/field/layout.blood#L150-L158)
- With a field active, text keys go through `interpretKeyEvents`; Backspace without preedit is queued directly as a key. Both enter one queue in arrival order. [B] [shell_mac.m](https://github.com/anomalyco/blood/blob/f3fc22cb0beab5bef698feaf274a7d472deb61af/pkg/ui/mac/shell_mac.m#L3290-L3338)
- The field keeps U+202F (it drops only control characters) and Backspace deletes one grapheme. [B] [field.blood](https://github.com/anomalyco/blood/blob/f3fc22cb0beab5bef698feaf274a7d472deb61af/pkg/ui/field/field.blood#L94), [input.blood](https://github.com/anomalyco/blood/blob/f3fc22cb0beab5bef698feaf274a7d472deb61af/pkg/ui/field/input.blood#L27-L33)
- **With no field active, only the first character of a key event's string is delivered.** [B] [shell_mac.m](https://github.com/anomalyco/blood/blob/f3fc22cb0beab5bef698feaf274a7d472deb61af/pkg/ui/mac/shell_mac.m#L3333-L3339) *Inferred:* a "type anywhere to search" feature built on that path would cut Vikey's multi-character replacements.

*Inferred:* with the search field focused, a Vikey rewrite (U+202F, Backspaces, new text) ends in the right value. Not tested.

## Consequences for [issue #21](https://github.com/vixduong/goldendict-blood/issues/21)

All inferred.

- A Vikey user gets Vietnamese typing from Vikey; the app does not have to recognise Telex for it.
- One key press can produce several field changes, including values with U+202F. Run Suggestions once per batch of input, or at least tolerate and ignore U+202F.
- A looked-up word often has no trailing space, so it is never fixed. An English Headword typed in Vietnamese mode can stay transformed (`push` shows `púh`; Folding gives `puh`, because Telex consumed the `s`), and a Vietnamese one typed in English mode stays raw (`truowfng`). Folding alone does not cover either.
- If the app adds its own Telex reading, use it as an extra interpretation of the query for matching. Rewriting the field would transform text Vikey had already restored.
- Do not edit the field's text while the user is typing a word (inline completion, for example): Vikey sees keys and clicks, not the field, so its Backspaces would apply to other text.
- Excluding the app in Vikey, or its per-app language memory, changes what arrives; the app cannot assume either mode.

## Not determined

- Whether Vikey types correctly into a `pkg/ui` field. This needs a person typing: a rewrite, a restore at space, Enter, and Undo.
- How Apple's built-in Vietnamese input behaves with a `pkg/ui` field, and whether it uses `replacementRange`.
- Whether a native `NSSearchField` differs from the `pkg/ui` field with Vikey. *Inferred:* it gets the full contract through AppKit's field editor, which matters mainly for the built-in method.
