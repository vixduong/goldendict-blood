# Liquid Glass on macOS 26+: design rules and AppKit APIs

Research for issue #6. Read on 2026-12-25.

## Short answer

- Glass belongs to the layer of controls and navigation: toolbar, sidebar, floating controls. The Article pane is content and takes no glass.
- A standard AppKit window (`NSToolbar`, `NSSplitViewController` with a sidebar item, `NSSearchToolbarItem`, standard controls) gets the glass, its shapes and its accessibility behaviour from the system. An app opts in for custom glass, toolbar tint and badges, split-item accessory bars, content under the sidebar and, on macOS 27, concentric corners.
- A renderer that uses no AppKit (or SwiftUI) views would have to imitate the material and its behaviour by hand. No layer-level public API for Liquid Glass was found (search scope in section 5). This is an inference, and it conflicts with the map's "real Liquid Glass and no fallback look".
- "macOS 26+" is not one API level. Scroll edge effect styles need 26.1. Concentric corner configuration and interactive glass need 27.0.

## How to read the sources

- "HIG" is https://developer.apple.com/design/human-interface-guidelines/ followed by the page name.
- "WWDC25 310 [mm:ss]" is https://developer.apple.com/videos/play/wwdc2025/310/ at that time (likewise for other sessions and years).
- "Header X.h" is `MacOSX27.2.sdk/System/Library/Frameworks/AppKit.framework/Headers/X.h` unless another framework is named. These are first-party files shipped with the Command Line Tools.
- Statements marked **Inferred** are conclusions from the sources, not statements found in them.

## 1. Design rules

### Which layer

- Liquid Glass forms a functional layer for controls and navigation that floats above content. "Don't use Liquid Glass in the content layer"; use standard materials there. Use custom glass sparingly. (HIG materials)
- Do not stack glass on glass. Put fills, transparency and vibrancy on top of glass. (WWDC25 219 [13:28])
- Two variants, never mixed: regular (adaptive, legible over anything) and clear (not adaptive, needs a dimming layer, only over media-rich content). Use regular for components with much text, such as sidebars. (HIG materials; WWDC25 219 [13:28]-[15:02])
- **Inferred:** this app needs only the regular variant.

### Toolbar and search field

- Do not add custom toolbar backgrounds or tinted controls. Keep to about three groups. Make every toolbar item available in the menu bar. Do not title a window with the app name; keep titles under 15 characters. (HIG toolbars)
- Two placements apply to a Mac split-view app. The trailing side of the toolbar suits search across columns, or results shown in the detail view, and keeps the selection visible there. The top of the sidebar is for filtering the content or navigation in the sidebar itself. (HIG search-fields; WWDC26 292 [04:54]-[08:52])
- **Open decision.** The map puts the field in the toolbar and the Suggestions in the sidebar. Typing then changes the sidebar, which the second rule also describes. Both placements have support; the window-layout ticket should choose.
- Recent searches can be shown in a menu from a Mac search field in the toolbar or sidebar. (WWDC26 292 [11:18]) This is another possible home for History.
- Start searching as the person types, and show the most relevant results first. (HIG search-fields)
- Distinguish typed text from the predicted part of a suggestion, and limit the number of suggestions. (WWDC26 292 [12:07])

### Sidebar

- The sidebar floats in the glass layer. Let people hide it, do not hide it by default, avoid critical actions at its bottom. Row, text and glyph size follow a user setting (small, medium, large). Icons use the accent colour by default. (HIG sidebars, updated 2026-06-08)
- On macOS 27 sidebars extend to the window's edges, the selected row is semibold, content still flows behind them, and bordered toolbar items over the sidebar take glass. On macOS 26 the sidebar is an inset floating pane. (WWDC26 289 [14:31]; WWDC25 310 [04:01])
- Highlight the current selection persistently in a pane that leads to the detail view. Prefer the thin divider and set sensible minimum and maximum pane widths. (HIG split-views)
- **Inferred:** the HIG describes sidebars as navigation between areas or collections. Using one for Suggestions and History is closer to a content list; `NSSplitViewItem` also has a content-list behaviour. The window-layout prototype should compare the two.

### Scroll edge effects

- They keep floating controls distinct from content that scrolls under them. They are not decoration. Use them only where a scroll view is behind floating elements, one per view, with matching heights across panes. (HIG scroll-views)
- Prefer the automatic style. It is more opaque for top toolbars with many controls, text outside glass controls and pinned table headers. Test legibility if you choose soft. (HIG scroll-views, updated 2026-06-08)
- Hard is mostly used on macOS. (WWDC25 356 [12:02]) On macOS 27, automatic resolves to hard when there is free-floating text such as the window title. (WWDC26 289 [14:31])

### Shapes

- Nested shapes are concentric with their container: the inner radius is the outer radius minus the padding. Mini, small and medium Mac controls stay rounded rectangles; large and extra-large ones are capsules. (WWDC25 356 [03:17]-[04:04])
- Windows with a toolbar have a larger corner radius than title-bar-only windows, and it can clip content placed near the edge. (WWDC25 310 [07:11])

### Tint, text and legibility

- Glass has no colour of its own. Apply colour sparingly, to primary actions or status, on the background rather than on symbols or text. Over colourful content prefer monochrome toolbars, and keep the resting state, such as the top of a scrollable page, clearly legible. (HIG color, "Liquid Glass color")
- In steady states such as launch, avoid content intersecting glass; move or scale the content instead. (WWDC25 219 [17:23]) **Inferred:** the top of an Article should start clear of the toolbar.
- System components add their own motion. Liquid Glass responds more subtly to a trackpad than to direct touch. Do not make motion the only carrier of information, and avoid added motion on frequent interactions. (HIG motion)
- Small glass elements such as toolbars switch between light and dark according to what is behind them. Large ones such as sidebars adapt without switching. Symbols on glass follow. (WWDC25 219 [15:02]-[15:51]; HIG color)
- Define light, dark and increased-contrast variants for every custom colour, even in an app with one appearance. (HIG color)
- Do not add an app-specific light/dark setting. Keep contrast at least 4.5:1, aim for 7:1 for small custom-coloured text, and test Increase Contrast and Reduce Transparency in Dark Mode. (HIG dark-mode)
- macOS does not support Dynamic Type. The default text size is 13 pt, the minimum 10 pt. (HIG typography) Ideally, people can enlarge text by at least 200 percent. (HIG accessibility)
- **Inferred:** the Article pane needs its own text-size control.

## 2. AppKit on macOS 26 and later

### Automatic with standard components

| What | Source |
| --- | --- |
| Glass behind toolbar items; buttons grouped on one piece of glass, segmented controls, pop-ups and search on their own | WWDC25 310 [00:54]-[02:28] |
| Sidebar and inspector glass, when created with those `NSSplitViewItem` behaviours | WWDC25 310 [04:01] |
| Scroll edge effect in `NSScrollView` under toolbar items, title-bar accessories and split-item accessories | WWDC25 310 [09:34]-[10:22] |
| New control shapes and sizes, window corner radius | WWDC25 310 [07:11], [11:10]-[13:31] |
| Reduce Transparency, Increase Contrast and Reduce Motion variants of the material | WWDC25 219 [18:10] |

The adopting guide says to remove custom backgrounds from `NSToolbar` and `NSSplitView`, because they can cover the glass or the scroll edge effect. (https://developer.apple.com/documentation/technologyoverviews/adopting-liquid-glass) An `NSVisualEffectView` inside a sidebar hides the glass and should be removed. (WWDC25 310 [04:49])

### Opt-in

| API | Minimum macOS | Use | Source |
| --- | --- | --- | --- |
| `NSGlassEffectView` (`contentView`, `cornerRadius`, `tintColor`, `style`) | 26.0 | Custom view on glass | Header NSGlassEffectView.h |
| `NSGlassEffectContainerView` (`spacing`) | 26.0 | Group nearby glass: shared sampling, merging, one render pass | same; WWDC25 310 [19:07]-[20:40] |
| `effectIsInteractive` | 27.0 | Response to clicks, for controls only | Header NSGlassEffectView.h; WWDC26 289 [14:31] |
| `NSSplitViewItem.automaticallyAdjustsSafeAreaInsets` (default NO) | 26.0 | Extend a pane's content under the sidebar | Header NSSplitViewItem.h |
| `NSBackgroundExtensionView` | 26.0 | Mirrored, blurred extension under the sidebar | Header NSBackgroundExtensionView.h |
| `NSSplitViewItemAccessoryViewController` | 26.0 | Bar at the top or bottom of one pane | Header NSSplitViewItemAccessoryViewController.h |
| `NSScrollEdgeEffectStyle` via `preferredScrollEdgeEffectStyle` on split-item and title-bar accessories | 26.1 | Choose automatic, soft or hard | Headers NSScrollEdgeEffect.h, NSTitlebarAccessoryViewController.h |
| `NSToolbarItem.style = .prominent`, `backgroundTintColor`, `badge` | 26.0 | Emphasis | Header NSToolbarItem.h |
| `NSToolbarItem.isBordered = false` | 10.15 | Remove glass from a non-interactive item | WWDC25 310 [02:28]-[03:15] |
| `NSButton` glass bezel, `borderShape`, `tintProminence` | 26.0 | Buttons | Headers NSButtonCell.h, NSButton.h |
| `NSViewLayoutRegion` (corner adaptation) | 26.0 | Keep content clear of window corners | Header NSViewLayoutRegion.h |
| `NSViewCornerConfiguration`, `NSViewCornerRadius.containerConcentric` | 27.0 | Concentric custom views | Headers; WWDC26 289 [15:19]-[16:11] |
| `WKWebView.obscuredContentInsets` | 26.0 | Tell a web view which edges are covered | WebKit.framework header WKWebView.h |

`NSGlassEffectView` only guarantees that its `contentView` is inside the glass; arbitrary subviews have no guaranteed z-order. (Header NSGlassEffectView.h) Do not place it behind content as a sibling. (WWDC25 310 [17:30]-[18:17])

The adopting guide lists only SwiftUI and UIKit APIs for concentric corners and for giving a custom bar a scroll edge effect. AppKit's routes are the ones in the table: corner configuration from 27.0, and split-item or title-bar accessories. The 27.2 headers show no scroll edge style property on `NSScrollView` itself.

### The linked SDK matters

`UIDesignRequiresCompatibility` makes an app look as it did when built against older SDKs, and macOS ignores the key when the app is built for macOS 27 or later. (https://developer.apple.com/documentation/bundleresources/information-property-list/uidesignrequirescompatibility)

**Inferred:** the new look depends on the SDK version recorded in the binary. Blood does not build through Xcode, so the toolchain work should check that the executable records a macOS 26 or 27 SDK (for example with `vtool -show-build`). Not tested here.

## 3. Mapping to this app

All **inferred** from the rules above.

| Part | Choice |
| --- | --- |
| Window | Full-size content view, `NSToolbar`, `NSSplitViewController` |
| Search field | `NSSearchToolbarItem` at the trailing side, or a field at the top of the sidebar (open decision, section 1) |
| Suggestions and History | Sidebar split item with a standard table or outline view, no background material of its own |
| Dictionary Group picker | Standard toolbar control |
| Bar to jump between Dictionaries | Top split-item accessory on the Article pane, using standard controls, not custom glass. It insets the content and joins the scroll edge effect |
| Article pane | Content layer: opaque background, no glass, system colours, own text-size control |

The scroll edge effect that WWDC describes for accessories lives inside `NSScrollView`. A `WKWebView` is a different case. The following is what WebKit does at commit `d8e21fca1191590f19ad135448892b63e175a221` (paths under `Source/WebKit/`):

- The web view creates its own top-edge-only effect from private AppKit classes. It needs all of: the `ContentInsetBackgroundFillEnabled` preference, which defaults to `isLiquidGlassEnabled()`; automatic content insets, which `WKWebView` turns on at creation, or an implicit request from the client; and a top inset or overflow height above zero (a full-screen title bar also counts). The effect is hard unless a private property is set. (`UIProcess/mac/WebViewImpl.mm`, `updateScrollPocket`; `UIProcess/API/Cocoa/WKWebView.mm`; `Shared/Cocoa/WebPreferencesDefaultValuesCocoa.mm`)
- The automatic top inset is computed from the window's `contentLayoutRect`, and only when the window has a full-size content view, its title bar is not transparent and the web view is not inside a scroll view. (`UIProcess/mac/PageClientImplMac.mm`, `computeAutomaticTopObscuredInset`)
- The web view implements `registerPocketContainer:onEdge:` for views above its top effect. (`UIProcess/API/mac/WKWebViewMac.mm`)

**Inferred:** a web-view Article pane that runs under the toolbar gets the inset and a hard top edge effect without extra code. A split-item accessory is not part of `contentLayoutRect`, so the app would have to set `obscuredContentInsets` to cover it, or lay the web view out below it. Whether AppKit registers a split-item accessory with the web view's effect is **not determined**. The WebKit shipped with macOS may differ from this commit, so a prototype should test this.

## 4. Accessibility

- Glass material: Reduce Transparency makes it frostier, Increase Contrast makes elements mostly black or white with a contrasting border, Reduce Motion lowers effect intensity and disables elastic behaviour. All apply automatically to the material. (WWDC25 219 [18:10])
- Custom elements, colours and animations are the app's job to test and adapt. (adopting guide)
- Custom code reads `NSWorkspace.accessibilityDisplayShouldReduceTransparency`, `...ShouldIncreaseContrast`, `...ShouldReduceMotion`, `...ShouldDifferentiateWithoutColor`, and observes `accessibilityDisplayOptionsDidChangeNotification` on `NSWorkspace`'s notification center. (Header NSAccessibility.h; https://developer.apple.com/documentation/appkit/nsworkspace/accessibilitydisplayoptionsdidchangenotification)
- Reduce Transparency: no semitransparent backgrounds. Increase Contrast: less subtle colours, bolder lines. Reduce Motion: no large animations, especially simulated depth. (the matching `NSWorkspace` documentation pages)
- Every icon needs an accessibility label. (adopting guide)
- People can also choose a preferred look for Liquid Glass in Settings. (HIG materials) Standard components follow it. (adopting guide) A public API to read it was **not found**: a case-insensitive search for "glass" in the 27.2 AppKit headers showed none. A property without that word in its name would be missed.

## 5. What a renderer without AppKit controls must reproduce

The levels differ. All of this section is **inferred** except where a source is given.

**A. AppKit window, split view and toolbar; own drawing inside the panes.** Toolbar glass, sidebar glass and window shape still come from the system. By hand: the scroll edge effect if scrolling is not `NSScrollView` (the system effect lives inside it, WWDC25 310 [09:34]), semantic colours and appearance changes, corner avoidance, the accessibility display options, VoiceOver description of every custom control (WWDC26 220), text selection, keyboard focus and scrolling behaviour.

**B. Own drawing inside `NSGlassEffectView`.** The material and its accessibility variants come from the system. By hand: colours that stay legible when the glass switches between light and dark (the change arrives through `NSAppearance`, stated for toolbar glass in WWDC25 310 [02:28]), grouping in a container, concentric shapes, and everything inside the content as in A.

**C. No AppKit or SwiftUI views.** The documented routes to the material are views and view modifiers: AppKit `NSGlassEffectView` and SwiftUI `glassEffect(_:in:)` (adopting guide). A search for "glass" in the 27.2 AppKit, WebKit and QuartzCore headers found AppKit view and control APIs and nothing at layer level. So such a renderer needs everything in A and B, plus: lensing, adaptive blur, tint, shadows and highlights, light/dark switching by element size, morphing between controls, the response to clicks, the receded look of an inactive window (all WWDC25 219), floating or full-height sidebar, toolbar grouping and overflow, the user's preferred glass look (no public way to read it was found) and every later change Apple makes. The HIG advises against replicating system window UI (HIG windows).

The system also changed this look between 26 and 27 without a rebuild (WWDC26 289 [13:42]-[14:31]), which an imitation would not follow.

## Not determined

- Whether a `WKWebView`'s scroll edge effect covers a split-item accessory placed above it.
- Where the search field goes: toolbar or top of the sidebar.
- Whether a public API exposes the preferred Liquid Glass look.
- Which SDK version Blood-built executables record (toolchain ticket).
- What `pkg/ui` provides (separate ticket).
- None of this was checked on screen; no prototype was built.
