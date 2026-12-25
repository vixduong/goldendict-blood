# Spike: native AppKit toolbar, sidebar and search field driven from Blood

Answers [issue #19](https://github.com/vixduong/goldendict-blood/issues/19). Run on 2026-12-25: macOS 27.2.1, Apple silicon, Command Line Tools only. Blood 0.0.23 (`#d1b78d0b`), `pkg/ui` and `pkg/ui/app` at `v0.0.23` (commit `f3fc22cb`). Code: [`spikes/appkit-chrome-from-blood/`](../../spikes/appkit-chrome-from-blood/).

Sentences marked **observed** were seen in a run. **Inferred** ones are read from source or concluded.

## Answer

Yes. A Blood program can own the state of a window with standard AppKit chrome, using an Objective-C file of the app's own and no Blood code called from AppKit. The system gave the toolbar and sidebar its glass views.

A `pkg/ui` view can be the content pane, but not out of the box: `pkg/ui` runs its own event loop and keeps the keyboard and scroll wheel to itself. A 25-line `NSApplication` subclass fixed that in this spike.

## What was built

| Program | Content pane | Loop |
| --- | --- | --- |
| `chromespike.native` | `NSTextField` | Blood's own `while` loop |
| `chromespike.pkgui` | `pkg/ui` view | `ui.app.Runner` |

Both have an `NSToolbar` (sidebar toggle, tracking separator, `NSSearchToolbarItem`) and an `NSSplitViewController` with a sidebar item holding a source-list `NSTableView`. The query, the selected row and the row filtering are in Blood; AppKit is given the rows as newline-separated UTF-8.

```sh
cd spikes/appkit-chrome-from-blood
export PATH="$HOME/.blood/bin:$PATH"
blood check && blood test
blood build chromespike.native.main -o bin/native
blood build chromespike.pkgui.main -o bin/pkgui
./bin/native                                        # by hand; close with the red button
CHROME_SELFTEST=1 ./bin/native                      # scripted, quits after about 15 s
CHROME_SELFTEST=1 ./bin/pkgui                       # without the workaround
CHROME_SELFTEST=1 CHROME_PUMP_FIX=1 ./bin/pkgui     # with it
```

## How the test input works

Nobody typed or clicked. With `CHROME_SELFTEST` set, a timer in the shim posts synthetic `NSEvent`s into the process's own queue, so key and click events pass through the same loop real ones would. A wheel event loses its window when posted, so the test hands that one out from the `nextEventMatchingMask:` override and patches its class to report the window. This is weaker evidence than a person at the keyboard.

## Results (observed)

| Synthetic action | `native` | `pkgui` | `pkgui` + workaround |
| --- | --- | --- | --- |
| Type `tu` in the toolbar field: Blood gets the query, rows drop to 3 | yes | **no, field stays empty** | yes |
| Click a sidebar row: Blood gets the row | yes | yes | yes |
| Down arrow in the sidebar moves the selection | yes | **no** | yes |
| Scroll wheel over the sidebar | yes | **no, never delivered** | yes |
| Retype `từ` over the old query, rows become `từ điển` | yes | **no** | yes |
| Click and shortcut key `z` in the `pkg/ui` pane | n/a | yes | yes |
| Widen the window by 140 pt: the `pkg/ui` view goes from 580 to 720 pt | n/a | yes | yes |

The table's columns come from one run of each program in which the test window stayed key from start to end.

`tableViewSelectionDidChange:` did not fire during the `reloadData` call, including when a row was selected. After a reload AppKit shows no selection, while Blood still holds the last selected word; the app has to decide what that means.

Flakiness: the desktop was in use during the runs. In runs where the test window lost key status, posted clicks on the sidebar did not select. One earlier `native` run also missed a click while reporting itself key; its cause was not determined.

## Why `pkg/ui` swallows input

Lines refer to `pkg/ui/mac/shell_mac.m` of the installed package.

- `blood_ui_poll` takes events itself with `nextEventMatchingMask:` (line 3074) instead of letting `NSApp` run.
- An ordinary key press aimed at the app's own controls reaches AppKit only if the first responder is inside a view that sits above the Metal view **as a direct child of `window.contentView`** (`shell_has_sibling_above_metal`, line 2987; `shell_key_goes_to_sibling`, line 3017). The toolbar is never there, and the sidebar is not once a split view controller owns the window. The wheel uses the same test.
- Clicks are forwarded to AppKit anyway, which is why they work.

**Inferred:** the search field fails even with no split view, because a toolbar item is outside `contentView`.

The workaround (`ChromeApplication` in `chrome.m`) is an `NSApplication` subclass, created before `Runner.open`. Its `nextEventMatchingMask:` sends key and wheel events aimed outside the `pkg/ui` view straight to `sendEvent:`, so `pkg/ui` never sees them. It depends on `pkg/ui` using `sharedApplication` and pulling events through that method.

## How callbacks reach Blood

AppKit never calls Blood. Delegates (`controlTextDidChange:`, `tableViewSelectionDidChange:`, `windowWillClose:`) append a string to a queue in the shim, and Blood pulls it with `chrome_next_event`.

- Without `pkg/ui`: Blood calls `chrome_next_event(100, buf)`, which pumps `NSApp` until an event is queued. All state is in local variables of the Blood loop.
- With `pkg/ui`: the shim also writes one byte to a pipe; the Runner watches it with `Shell.fd` (`pkg/ui/app/sinks.blood:254`) and gets `Msg.Chrome`, and `on` drains the queue.

Blood to AppKit is a plain FFI call (`extern service`); `[u8]` arrives as pointer and length, and the shim copies it before returning.

Direct callbacks (`@c_fn`, `@export`, blocks or classes made with `pkg/objc`) were not tried.

## Liquid Glass

- **Observed:** both executables record SDK 27.2, minos 15.0 (`vtool -show-build`). No flag was needed for the SDK.
- **Observed** in the view tree: an `NSGlassEffectView` holds the sidebar (180 pt wide, full window height); the sidebar toggle and the search field each sit on an `NSGlassEffectView` inside an `NSGlassContainerView`. The shim creates none of these.
- **Observed** in window-only captures: capsule search field, round toggle button, edge-to-edge sidebar, dark appearance.
- Translucency was not judged: a window-only capture does not show what is behind the glass.

## Glue code

| File | Lines | What |
| --- | --- | --- |
| `chrome.m` | 354 | window, toolbar, split view, table, event queue; includes about 110 lines of self-test and about 30 of workaround |
| `shim.blood` | 10 | `extern service` declarations |
| `package.blood` | 13 | `ffi.symbols`, `c_sources`, `-fobjc-arc`, AppKit |
| `native.blood` | 38 | Blood side without `pkg/ui` |
| `pkgui.blood` | 59 | Blood side with `pkg/ui` |

## What did not work or needs care

- **Observed:** `pkg/ui` input, as above.
- **Observed:** the `pkg/ui` view extends under the toolbar. The spike pads its content by 70 pt. **Inferred:** `pkg/ui` is not told the safe area, so a real app must supply the inset.
- **Observed:** `pkg/ui` has no call to hand over its view. The spike takes the window through the internal `blood_mac_nswindow` (line 4927) and moves `window.contentView` into the split view item.
- **Inferred, not tested:** after that move, `pkg/ui` code that treats `window.contentView` as its root no longer matches it: window glass (line 829) and the overlay layer used by `Style.overlay` (line 3512). Overlays would likely be misplaced.
- **Observed:** an `extern service` cannot be listed in `main`'s `needs`; `main` must `provide` it.
- The native probe has no menu bar, so Cmd+Q and the Edit shortcuts do nothing there. `pkg/ui` installs its own fixed menus.
- The spike reads events into 512 bytes. A longer non-ASCII query can be cut inside a character, and is then ignored.
- The native loop wakes every 20 ms. An app should block and post a wake event.

## Consequences for design (inferred)

- Window chrome should be the app's own AppKit code in one Objective-C module, with events pulled by Blood.
- If the Article pane is a `WKWebView`, `pkg/ui` has no job left in this window, and dropping it avoids the workaround, the internal symbol and the overlay problem. Menus then become app code.
- Keeping `pkg/ui` for the pane means carrying a workaround that rests on its internals, to be re-checked on every toolchain upgrade.

## Manual checks

Run `./bin/native`, then repeat with `CHROME_PUMP_FIX=1 ./bin/pkgui`.

1. Click the search field, type `tu` with the U.S. input source. Expect three rows.
2. Switch to Vietnamese Telex, clear the field, type `tuwf`. Expect `từ` and the row `từ điển`.
3. Click a row, hold Down arrow, then scroll the full list with the trackpad. Expect the selection and list to move.
4. Press Cmd+A and Cmd+C in the search field (`pkgui` only).
5. Drag the sidebar divider, then press the sidebar toggle twice.
6. Enter and leave full screen with the green button.
7. With a window behind, look at whether the sidebar and toolbar are translucent.

## Not determined

- Anything in the manual checks, including input-method composition: the synthetic `ừ` arrived as a finished character.
- Whether `Style.overlay`, `pkg/ui` text fields, or window glass work inside a split view item.
- Event latency, idle CPU, and multi-window behaviour.
- Whether direct AppKit-to-Blood callbacks work.
- How to set the minimum macOS to 26 in a Blood build.
