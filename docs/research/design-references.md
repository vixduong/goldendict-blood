# Design references for the main window

Research for issue #22. Read on 2026-12-25. It builds on [liquid-glass-macos.md](https://github.com/vixduong/goldendict-blood/blob/research/liquid-glass-macos/docs/research/liquid-glass-macos.md) and does not repeat its rules.

## Short answer

The well-made references are quiet: one toolbar row with a few grouped controls, a plain list beside an opaque reading surface, one serif or system text face with a capped line length, semantic greys for everything secondary, hairlines and a rounded selection instead of boxes and cards, and almost no motion on things done many times a day. For this app that means the standard AppKit split view and toolbar with no decoration of its own, and the design effort spent on the Article: text size steps, line height, line length, Headword hierarchy and the dividers between Dictionaries. macOS 27 also walked back parts of the 26 look (floating sidebars, very clear glass), and several Mac developers chose less translucency than the default, so depend on system components and do not imitate the material. One view cuts the other way: NetNewsWire's developer wrote in September 2026 that many Mac apps people find good-looking are not built on stock UI, Things among them. This app should still start from system components, for the reasons in the Liquid Glass research, and judge the result on screen.

## How to read this

Each number carries one of these tags:

- **[source]** read from a first-party file or page: a stylesheet, source code, an SDK header, documentation.
- **[shot]** read off a published screenshot. Ratios only, unless said otherwise, because the images are rescaled.
- **[est]** estimated.

"26", "27" and "both" say which macOS look a reference shows. No app was run for this research and nothing was checked on screen.

## Reference set

### Apple

| Reference | OS | What it shows | Follow or avoid |
| --- | --- | --- | --- |
| Dictionary 2.3.0 stylesheets, read on this Mac (macOS 27.2): `/System/Applications/Dictionary.app/Contents/Resources/*.css` and `New Oxford American Dictionary.dictionary/Contents/Resources/DefaultStyle.css` (a downloaded system asset) | 27 | Article typography, semantic colours, section rules | Follow: closest thing to this app's Article. Avoid its dark mode, which inverts every image |
| [Dictionary User Guide](https://support.apple.com/guide/dictionary/welcome/mac) and its [Article image](https://ipcdn-web.apple.com/assets/v2/web/67291914-7be9-4a77-89c1-8c6045939ec1) | both | Search field at the upper right; a source bar under the toolbar picks the dictionary; Back and Forward; font size buttons; Headword, grey part of speech, indented senses, small-caps ORIGIN over a hairline | Follow: the source bar is the precedent for the Dictionary jump bar |
| [Mail window](https://ipcdn-web.apple.com/assets/v2/web/ca4c7412-b7a7-4282-894b-dc6a91eef72c) ([guide](https://support.apple.com/guide/mail/welcome/mac)) | 27 guide | List 38% of the width, message 62%, search trailing in the toolbar, toolbar buttons in small capsules, inset rounded selection, thin row separators **[shot]** | Follow the list and pane rhythm. Its toolbar is busier than this app needs |
| [Notes window](https://ipcdn-web.apple.com/assets/v2/web/3e5d1145-e1a3-4a44-80f7-ec87ed9f2163) ([guide](https://support.apple.com/en-gb/guide/notes/welcome/mac)) | 26 or later | List 28%, content 72%, date group headers, grey rounded selection, search trailing **[shot]** | Follow: group headers suit History by day |
| [Music window](https://ipcdn-web.apple.com/assets/v2/web/e95b4b87-de74-41a8-a015-dffee3575aa3) ([guide](https://support.apple.com/en-gb/guide/music/welcome/mac)) | 26 or later | Sidebar about 16%, floating playback capsule over content, search field centred over the content **[shot]** | Avoid for this app: media chrome and a floating control over what is being read |
| [Safari Reader](https://support.apple.com/en-gb/guide/safari/sfri32632/mac), [window image](https://ipcdn-web.apple.com/assets/v2/web/2e011085-857c-407f-937e-47bfad51e546) | 26 or later | A centred text column with wide side padding (about 60 px in a 680 px page **[shot]**), a contents list beside it; the reader picks background, font and zoom, and they are remembered **[source]** | Follow the capped column and the remembered text settings |
| [HIG typography](https://developer.apple.com/design/human-interface-guidelines/typography), [motion](https://developer.apple.com/design/human-interface-guidelines/motion), [writing](https://developer.apple.com/design/human-interface-guidelines/writing) | both | The macOS type scale; when not to animate; what a blank screen should say | Follow |

### Dictionary and reference apps

| Reference | OS | What it shows | Follow or avoid |
| --- | --- | --- | --- |
| [Eudic for Mac](https://apps.apple.com/us/app/eudic-%E6%AC%A7%E8%B7%AF%E8%AF%8D%E5%85%B8/id434350458?mt=12), [screenshot](https://is1-ssl.mzstatic.com/image/thumb/PurpleSource221/v4/77/6c/90/776c90b5-68c3-8bf3-86b5-0badfb80eb42/_U82f1_1.png/1286x0w.png) | 26 or later (the listing says new interface, tuned for macOS 27) | Sidebar 21%, a Suggestion column 25%, Article 55% **[shot]**; search above the Suggestion column; Back and Forward; collapsible per-dictionary sections divided by hairlines | Follow the section headers per dictionary. Avoid its sidebar of app modes, star rating, exam tags and floating buttons |
| [LookUp](https://apps.apple.com/us/app/lookup-english-dictionary/id872564448?platform=mac), [screenshot](https://is1-ssl.mzstatic.com/image/thumb/PurpleSource211/v4/4c/2e/26/4c2e2642-8fac-72d3-da9c-00250b5f7c4f/Frame_Copy_5.png/1286x0w.png); [MacStories on its Liquid Glass update](https://www.macstories.net/stories/jump-into-the-liquid-glass-pool-a-macstories-os-26-app-roundup/) (about the iOS app) | 26 or later | Quiet sidebar, Back and Forward leading, search in the middle of the toolbar, large word cards on the start page | Follow the calm chrome. The card start page serves vocabulary study, not this app |
| [GoldenDict-ng](https://xiaoyifang.github.io/goldendict-ng/), [Mac screenshot](https://xiaoyifang.github.io/goldendict-ng/img/mac_black.webp) | predates Liquid Glass | Three stacked rows (toolbar, dictionary icon bar, tabs), grip handles, many coloured icons, text running the full window width **[shot]** | Avoid. It is the Reference App for results only |
| [Dash 8](https://blog.kapeli.com/dash-8/) | runs on 26, did not adopt Liquid Glass | Its developer kept the old interface: "cautious regarding Liquid Glass" **[source]** | A sign that the new look is not free for text-heavy tools |

### Readers

| Reference | OS | What it shows | Follow or avoid |
| --- | --- | --- | --- |
| [NetNewsWire source](https://github.com/Ranchero-Software/NetNewsWire/blob/68a1b42d24aec7af1e51564161727201598cb805/) at commit `68a1b42` (main, the 7.5 beta line) | 26 and 27 (deployment target is 15.0) | Article theme, pane widths, row metrics, selection shape, hairlines **[source]** | Follow the theme and metrics. Do not copy its custom toolbar |
| [NetNewsWire 7.4.1 screenshot](https://inessential.com/images/nnw-7.4.1.png) | 27 | Sidebar 23%, list 29%, article 48%; about six separate toolbar pieces; search trailing; status bar **[shot]** | Follow the proportions |
| Brent Simmons: [That about wraps it up for stock Mac UI](https://inessential.com/2026/09/22/that-about-wraps-it-up-for.html) (22 Sep 2026) | 27 | Dislikes stock toolbars, full-height sidebars and glass buttons; notes that admired apps such as Things are not stock UI, and that Liquid Glass adoption cost the stock NetNewsWire much work | The counter-argument to "use system components". Things above is therefore evidence for restraint, not for stock AppKit |
| [Reeder](https://apps.apple.com/us/app/reeder/id6475002485?platform=mac), [screenshot](https://is1-ssl.mzstatic.com/image/thumb/PurpleSource221/v4/b3/32/ce/b332cee3-1e2b-7bfe-20ec-fee50ac0b087/f4d7e69a-8bcd-4bc9-816b-2a146f024013_01.png/1286x0w.png) | app runs on 26 (the listing added, then removed, a glass switch); the screenshot looks older than Liquid Glass | Sidebar 20%, list 28%, article 52%; warm off-white page; reading pane and selected row drawn as raised cards; few, plain toolbar icons **[shot]** | Follow the calm page. Do not copy the cards |
| Brent Simmons: [7.5 beta and custom UI](https://inessential.com/2026/12/22/netnewswire-7-5-beta-and-custom.html) (22 Dec 2026, with a follow-up on 23 Dec at [inessential.com](https://inessential.com/)), [release notes](https://github.com/Ranchero-Software/NetNewsWire/releases) | 27 | Added solid sidebar and toolbar options because translucency is "distracting and busy"; after feedback, put the default back near the system look | Both halves matter: keep the system default, and people who read want a way to calm it |

### Launchers

| Reference | OS | What it shows | Follow or avoid |
| --- | --- | --- | --- |
| [Raycast 2](https://manual.raycast.com/new-in-v2), [file search image](https://fz1sd71lwhbqy6sh.public.blob.vercel-storage.com/raycast/images/app/new-in-v2/mac-newinv2-fsroot.png) | 26 or later | One field on top, results under small grey section headers, 38 pt row pitch, neutral rounded selection inset about 8 pt **[est]**, key hints at the bottom, a compact mode that is only the field | Follow the keyboard-first list and the neutral selection |
| [Raycast technical deep dive](https://www.raycast.com/blog/a-technical-deep-dive-into-the-new-raycast) | both | What makes a web view feel foreign on the Mac, listed by a team that ships one | Follow: the Article pane is a web view |
| [Alfred 5.7](https://www.alfredapp.com/blog/releases/alfred-5-7-ready-for-macos-26-tahoe/) | 26 | New frosted themes; sizes, colours and fonts stay user-editable | Single example of theming; not needed here |

### Designers on shipped work, and criticism

| Reference | OS | Point |
| --- | --- | --- |
| [Cultured Code, Things for OS 26](https://culturedcode.com/things/blog/2025/09/things-for-os-26/), [Mac image](https://culturedcode.com/frozen/2025/09/things-os26-screenshot-macos-io75.jpg) | 26 | Changed curvature and spacing and added only "a touch of glass in the sidebar"; content stays flat white |
| [Emil Kowalski, You don't need animations](https://emilkowal.ski/ui/you-dont-need-animations) | both | Do not animate keyboard actions or things used hundreds of times a day |
| [Nikita Prokopov on Tahoe menu icons](https://tonsky.me/blog/tahoe-icons/) | 26 | An icon on every item means no item stands out |
| [NN/g on Liquid Glass](https://www.nngroup.com/articles/liquid-glass/) | iOS 26 | Text over text becomes illegible; animated controls distract on the hundredth use |
| macOS 27 changes: [MacRumors](https://www.macrumors.com/2026/06/09/macos-golden-gate-liquid-glass/), [9to5Mac](https://9to5mac.com/2026/06/09/macos-27-golden-gate-includes-these-changes-that-tahoe-critics-will-appreciate/), [heise](https://www.heise.de/en/news/macOS-27-Golden-Gate-Liquid-Glass-refinement-better-performance-Siri-AI-11322387.html) | 27 | Press reports: edge-to-edge sidebars with no sidebar shadow, toolbar with a background again, one window corner radius, coloured sidebar icons, a slider from clear to tinted |

## Recurring patterns

### Layout

1. **The reading pane takes about half or more.** Ratios of window width **[shot]**:
   - Sidebar, list, reading pane: sidebar 20 to 23%, list 25 to 29%, reading 48 to 55% (NetNewsWire, Eudic, Reeder).
   - List and reading pane with the sidebar hidden: list 28 to 38%, reading 62 to 72% (Mail, Notes). This is the nearest to this app's two panes.
   - Sidebar and content with no list: sidebar 16%, content 84% (Music).
2. **One toolbar row, with actions grouped.** Navigation at the leading edge, actions in capsules, search last (Mail, Notes, NetNewsWire; Eudic and LookUp add Back and Forward). Shipping apps show more than the HIG's "about three groups" (see the Liquid Glass research): NetNewsWire 7.4.1 has about six separate pieces and Mail and Notes at least as many. Stacked rows appear only in the predating app (GoldenDict-ng).
3. **Where search lives, both options have precedent.**
   - Trailing edge of the toolbar: Apple Dictionary, Mail, Notes, NetNewsWire.
   - Directly above the list it fills: Eudic (above the Suggestion column), Raycast (one column). Music and LookUp centre it over the content.
4. **Sizes NetNewsWire enforces** **[source]**: default window 1345 × 900 pt, minimum 600 × 600, reading pane minimum 384 pt ([MainWindowController.swift](https://github.com/Ranchero-Software/NetNewsWire/blob/68a1b42d24aec7af1e51564161727201598cb805/Mac/MainWindow/MainWindowController.swift)); search field 100 to 256 pt in the 7.5 beta's custom toolbar, not a system control ([MainWindowToolbarView.swift](https://github.com/Ranchero-Software/NetNewsWire/blob/68a1b42d24aec7af1e51564161727201598cb805/Mac/MainWindow/Toolbar/MainWindowToolbarView.swift)).
5. **Density is a user setting, not a design choice.** Sidebar text is 11, 13 or 15 pt with 16, 19 or 22 pt icons following the system sidebar size (NetNewsWire **[source]**; the HIG says the same, see the Liquid Glass research). List rows pad 8 pt above and below (NetNewsWire). Launcher rows are about 38 pt (Raycast **[est]**).
6. **Empty states are one quiet line, plus an action when there is one.** NetNewsWire centres "No selection" and "Loading…" in the reading pane; Dictionary styles "not found" at 150% in the secondary label colour **[source]**; the HIG asks for clear next steps and a button or link on a blank screen **[source]**.

### Typography

| | Apple Dictionary (NOAD) **[source]** | NetNewsWire Default theme **[source]** ([stylesheet](https://github.com/Ranchero-Software/NetNewsWire/blob/68a1b42d24aec7af1e51564161727201598cb805/Themes/Default.nnwtheme/stylesheet.css)) |
| --- | --- | --- |
| Body face | `ui-serif` (New York) | `ui-serif` |
| Body size | 12 pt body, entry at 90% (14.4 CSS px) | 16, 18, 20, 22, 24 px; default 18 |
| Line height | 1.4 | 1.6 |
| Line length | no cap on the body | 36 × a base size of body minus 2 px (576 px at the default), commented as about 75 characters |
| Title or Headword | 158%, weight 500, line height 1.5 | 2× base, weight 700, line height 1.15 |
| Section labels | small caps, secondary colour, hairline below | h2 1.35 em, h3 1.15 em |
| Side padding | 1 em margin plus 1 em padding | 56 px; 80 px under the end |

- **Serif for reading, system sans for chrome and labels** (Dictionary: sense numbers in `system-ui`; NetNewsWire: captions and interface in `-apple-system`). Eudic and Safari's image use sans throughout, so this is a choice, not a rule.
- **Text size has its own control** (Dictionary buttons and pinch; Reader zoom; NetNewsWire five steps). macOS has no Dynamic Type.
- **Hierarchy comes from weight and grey more than from size** (Dictionary, Mail, NetNewsWire list rows: semibold title at the list size, meta at 90% of it **[source]**).
- macOS type scale, size / line height in points **[source]** (HIG): Large Title 26/32, Title 1 22/26, Title 2 17/22, Title 3 15/20, Headline 13/16 bold, Body 13/16, Callout 12/15, Subheadline 11/14, Footnote 10/13.

### Colour

- **Semantic colours first.** Dictionary uses `CanvasText` and the secondary and tertiary label colours; NetNewsWire derives secondary as 58% (light) and 62% (dark) of the text colour, tertiary 42% and 45%, rules 12% and 16% **[source]**.
- **Dark pages are not pure black and white.** NetNewsWire: page `rgb(33,35,39)`, text `rgb(229,229,230)`, with the comment "Pure white is glaring"; light page `rgb(248,248,248)`, text `rgb(29,29,31)`; link accent `rgb(8,106,238)` light, `rgb(116,172,248)` dark **[source]**.
- **Accent only marks state and links.** Selection appears neutral grey (Notes, Raycast, Things) or accent (Mail, Eudic). Whether that is design or keyboard focus was not determined: NetNewsWire 7.4.1 shows both in one window. It matters here because the search field holds focus while a Suggestion is selected. NetNewsWire 7.5 mutes it (accent saturation × 0.62, fixed low luminance) and makes the selected sidebar row semibold, as macOS 27 does **[source]**.
- **Content stays opaque** next to glass in the reading and list apps. Raycast, a launcher, puts its list on glass.
- **26 versus 27.** 27 is more frosted, gives the toolbar a background again and lets the user choose from clear to tinted. An app on standard components gets this without work.

### Borders and shapes

- **Mostly hairlines, not boxes.** Row separators inset to the text (Mail, Notes, NetNewsWire), section rules in the Article (Dictionary, Eudic). Reeder is the exception, with cards. A hairline is one device pixel, `1 / backingScaleFactor` (NetNewsWire **[source]**).
- **Selection is an inset rounded rectangle.** 10 pt horizontal inset, 8 pt continuous corners, measured by NetNewsWire's author from the system source list **[source]** ([CustomSelectionTableRowView.swift](https://github.com/Ranchero-Software/NetNewsWire/blob/68a1b42d24aec7af1e51564161727201598cb805/Mac/MainWindow/CustomSelectionTableRowView.swift)). Raycast is similar, about 8 pt and 10 pt **[est]**.
- **Small radii inside the text.** Images and inline code 4 px, code blocks 8 px (NetNewsWire **[source]**).
- **Shadows belong to the system.** 26 floated the sidebar with a shadow; 27 removed it (MacRumors). Content shadows are the minority: Reeder's cards and Safari Reader's page. No reference puts them on Article sections.
- **Concentric corners** need macOS 27 API (see the Liquid Glass research).

### Motion

**Durations for the system's own sidebar, selection, toolbar and search transitions are not published** in anything read here. What is published **[source]**:

| Value | Where |
| --- | --- |
| Core Animation default duration 0.25 s | SDK header `CATransaction.h` |
| SwiftUI default animation: spring, response 0.55, damping 1.0 (no bounce) | [Animation.default](https://developer.apple.com/documentation/swiftui/animation/default) |
| `smooth`, `snappy`, `bouncy` default duration 0.5 s | [SwiftUI Animation](https://developer.apple.com/documentation/swiftui/animation) |
| Link underline 120 ms ease-out; footnote popover 200 ms ease-out; 0.01 ms under Reduce Motion | NetNewsWire stylesheets and `core.css` |

- **Frequent actions do not animate** (HIG motion, Emil Kowalski on Raycast, NN/g). Typing, moving through Suggestions and showing an Article are the most frequent actions here.
- **Never make people wait for motion** (HIG motion).
- **No flicker on content change** is part of feeling native (Raycast).
- **Reduce Motion:** the system material handles itself; custom motion must check `accessibilityDisplayShouldReduceMotion` (Liquid Glass research), and CSS `prefers-reduced-motion` (NetNewsWire **[source]**).

### Tells of generic or careless work

| Tell | Seen or named by |
| --- | --- |
| Stacked bars and tabs, grip handles, a row of coloured icons | GoldenDict-ng image |
| Web habits in a Mac window: pointer cursor on controls, hover highlights, popovers clipped at the window edge, flicker | Raycast deep dive |
| An icon on every menu item | Prokopov; macOS 27 pulled them back |
| Custom toolbar backgrounds, glass in the content layer, glass on glass | HIG and WWDC, in the Liquid Glass research |
| Animation on every control | NN/g, HIG motion |
| Lines of text as wide as the window | GoldenDict-ng image; Apple Dictionary's CSS also sets no cap |
| Status text too faint to read | NetNewsWire's `#cbcbcb` on `rgb(248,248,248)`, about 1.5:1 (computed here) |
| Inverting all images in dark mode | Dictionary's `DefaultStyle.css` |
| Extras around the content: ratings, tags, floating buttons | Eudic image |

## Recommendations for this app's main window

All of this section is **my inference** from the references. The numbers are starting values for a prototype, not measurements.

1. **Two panes.** Standard sidebar plus Article, on system components despite Simmons' counter-argument, because that is how the glass and accessibility behaviour arrive. The sidebar holds Suggestions while the search field has text and History when it is empty, under a small grey section header. Sidebar default 240 pt, range 200 to 320; Article minimum 384 pt; window default about 1100 × 720, minimum 640 × 480.
2. **One toolbar, three groups:** sidebar toggle with Back and Forward; Dictionary Group pop-up and text size; search field. Monochrome symbols, system accent only, every item also in the menu bar.
3. **Search placement stays open for the window-layout ticket.** Trailing toolbar matches Apple Dictionary, Mail and Notes and leaves the field still when the sidebar hides. Above the Suggestions matches Eudic and keeps query and results in one column, which suits keyboard-first use. Prototype both.
4. **Jump bar:** one row of plain text buttons naming the Dictionaries that have an Article for the Headword, as a split-item accessory with no glass of its own. With up to 50 Dictionaries it needs an overflow menu; the current one is marked by weight as well as colour.
5. **Article:** opaque page; one centred column capped near 32 em of the body size (NetNewsWire's 576 px at 18 px text); default 16 px with steps 14 to 22; line height 1.5; side padding 40 px, 24 px when narrow; Headword about 1.6× at weight 600; each Dictionary's name as a secondary small label over a hairline. New York is worth trying, but check stacked Vietnamese diacritics in it first; that was not verified. Source Dictionaries bring their own styling, so define how much of it the app overrides.
6. **Colour:** semantic label and separator colours, a softened dark page, and light, dark and increased-contrast values for anything custom. Keep images as they are in dark mode.
7. **Lists:** `NSTableView` in source-list style, so selection shape, row size and focus come from the system. Highlight the typed prefix in a Suggestion by weight.
8. **Motion:** none when typing, moving through Suggestions or showing an Article. Keep the system's sidebar collapse. A jump to a Dictionary may scroll in at most 200 ms, ease-out, and jumps at once under Reduce Motion.
9. **Empty states:** empty Library, one sentence and an Import button; no query and no History, one secondary line; nothing found, say so and show close matches. All meet 4.5:1.
10. **Glass settings.** The map wants glass parameters adjustable in the app. macOS 27 already has a system slider, and standard toolbar and sidebar glass follow it. An app setting is worth it only for something the system does not offer, such as a solid sidebar background, as NetNewsWire added. Revisit that line of the map in the settings or layout ticket.

## Not found or not checked

- Published durations or curves for AppKit's sidebar, selection, toolbar and search transitions.
- Safari Reader's stylesheet: no readable copy was found on this Mac.
- Point sizes of Apple's own sidebar, list and toolbar layouts; only proportions from rescaled images.
- A screenshot of Apple Dictionary's whole window on macOS 26 or 27. The guide image shows the Article only, so how it lists matches was not confirmed.
- Apple's Liquid Glass design gallery: `developer.apple.com/design/new-design-gallery/` and `…/new-design-gallery-2026/` both returned the general Design page without entries to a plain fetch, so nothing here rests on it.
- A macOS 26 design write-up from a dictionary developer, the current look of Easydict, and a Liquid Glass screenshot of Reeder.
- The macOS 27 changes come from press reports and from Apple's WWDC26 session cited in the Liquid Glass research, not from running it.
- Nothing was run or prototyped.
