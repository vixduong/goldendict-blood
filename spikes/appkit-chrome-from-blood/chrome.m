// Spike glue: toolbar + sidebar split view. AppKit callbacks only queue events; Blood pulls them.
#import <AppKit/AppKit.h>
#import <objc/runtime.h>
#include <unistd.h>
#include <fcntl.h>

extern void *blood_mac_nswindow(uint64_t host); // pkg/ui, internal symbol

#define LOG(...) fprintf(stderr, "[shim] %s\n", [NSString stringWithFormat:__VA_ARGS__].UTF8String)

static NSMutableArray<NSString *> *g_queue; // first character is the event kind
static NSArray<NSString *> *g_rows;
static int g_pipe[2] = { -1, -1 };          // only in the pkg/ui probe: wakes the Runner
static NSWindow *g_window;
static NSView *g_pane;                      // the pkg/ui root view, when adopted
static bool g_reloading;
static NSEvent *g_test_wheel;                // self-test only, see post_scroll
static bool g_pump_fix;

static void push_event(NSString *ev) {
    [g_queue addObject:ev];
    if (g_pipe[1] >= 0) (void)write(g_pipe[1], "e", 1);
}

@interface Chrome : NSObject <NSToolbarDelegate, NSTableViewDataSource, NSTableViewDelegate, NSSearchFieldDelegate, NSWindowDelegate>
@property NSTableView *table;
@property NSSearchToolbarItem *search;
@property NSTextField *content;
@end

@implementation Chrome
- (NSArray<NSToolbarItemIdentifier> *)toolbarDefaultItemIdentifiers:(NSToolbar *)t {
    return @[ NSToolbarToggleSidebarItemIdentifier, NSToolbarSidebarTrackingSeparatorItemIdentifier,
              NSToolbarFlexibleSpaceItemIdentifier, @"search" ];
}
- (NSArray<NSToolbarItemIdentifier> *)toolbarAllowedItemIdentifiers:(NSToolbar *)t {
    return [self toolbarDefaultItemIdentifiers:t];
}
- (NSToolbarItem *)toolbar:(NSToolbar *)t itemForItemIdentifier:(NSToolbarItemIdentifier)ident willBeInsertedIntoToolbar:(BOOL)flag {
    if (![ident isEqualToString:@"search"]) return nil;
    self.search = [[NSSearchToolbarItem alloc] initWithItemIdentifier:ident];
    self.search.searchField.delegate = self;
    return self.search;
}
- (void)controlTextDidChange:(NSNotification *)n {
    push_event([@"Q" stringByAppendingString:((NSControl *)n.object).stringValue]);
}
- (NSInteger)numberOfRowsInTableView:(NSTableView *)t { return (NSInteger)g_rows.count; }
- (NSView *)tableView:(NSTableView *)t viewForTableColumn:(NSTableColumn *)c row:(NSInteger)row {
    NSTableCellView *cell = [NSTableCellView new];
    NSTextField *label = [NSTextField labelWithString:g_rows[(NSUInteger)row]];
    label.translatesAutoresizingMaskIntoConstraints = NO;
    cell.textField = label;
    [cell addSubview:label];
    [label.leadingAnchor constraintEqualToAnchor:cell.leadingAnchor].active = YES;
    [label.centerYAnchor constraintEqualToAnchor:cell.centerYAnchor].active = YES;
    return cell;
}
- (void)tableViewSelectionDidChange:(NSNotification *)n {
    NSInteger row = self.table.selectedRow;
    if (g_reloading) { LOG(@"selectionDidChange fired during reload, row=%ld (ignored)", (long)row); return; }
    if (row >= 0) push_event([@"S" stringByAppendingString:g_rows[(NSUInteger)row]]);
}
- (void)windowWillClose:(NSNotification *)n { push_event(@"X"); }
@end

static Chrome *g_chrome;

// ---- self-test: synthetic NSEvents posted to this process's own queue --------------------------

// Records that a wheel event arrived, whether or not AppKit then moves for a synthetic one.
@interface WheelLogScrollView : NSScrollView
@end
@implementation WheelLogScrollView
- (void)scrollWheel:(NSEvent *)e {
    LOG(@"sidebar received scrollWheel dy=%.0f", e.scrollingDeltaY);
    [super scrollWheel:e];
}
@end

static void post_key(NSString *chars, unsigned short code, NSEventModifierFlags flags) {
    for (int down = 1; down >= 0; down--) {
        [NSApp postEvent:[NSEvent keyEventWithType:down ? NSEventTypeKeyDown : NSEventTypeKeyUp
                                          location:NSZeroPoint modifierFlags:flags
                                         timestamp:NSProcessInfo.processInfo.systemUptime
                                      windowNumber:g_window.windowNumber context:nil
                                        characters:chars charactersIgnoringModifiers:chars
                                         isARepeat:NO keyCode:code]
                 atStart:NO];
    }
}
static void post_click(NSView *view, NSPoint local) {
    NSPoint p = [view convertPoint:local toView:nil];
    for (int down = 1; down >= 0; down--) {
        [NSApp postEvent:[NSEvent mouseEventWithType:down ? NSEventTypeLeftMouseDown : NSEventTypeLeftMouseUp
                                            location:p modifierFlags:0
                                           timestamp:NSProcessInfo.processInfo.systemUptime
                                        windowNumber:g_window.windowNumber context:nil
                                         eventNumber:0 clickCount:1 pressure:down]
                 atStart:NO];
    }
}
static void post_scroll(NSView *view) {
    NSPoint p = [g_window convertPointToScreen:[view convertPoint:NSMakePoint(NSMidX(view.bounds), NSMidY(view.bounds)) toView:nil]];
    CGEventRef cg = CGEventCreateScrollWheelEvent(NULL, kCGScrollEventUnitPixel, 1, -80);
    CGEventSetLocation(cg, CGPointMake(p.x, NSMaxY(NSScreen.screens[0].frame) - p.y));
    CGEventSetIntegerValueField(cg, kCGMouseEventWindowUnderMousePointer, g_window.windowNumber);
    CGEventSetIntegerValueField(cg, kCGMouseEventWindowUnderMousePointerThatCanHandleThisEvent, g_window.windowNumber);
    NSEvent *e = [NSEvent eventWithCGEvent:cg];
    CFRelease(cg);
    // A CGEvent made here has no window, so the test event's class is patched to report ours.
    static Class patched;
    if (!patched) {
        patched = objc_allocateClassPair(object_getClass(e), "ChromeTestWheel", 0);
        NSPoint at = [view convertPoint:NSMakePoint(NSMidX(view.bounds), NSMidY(view.bounds)) toView:nil];
        class_addMethod(patched, @selector(window), imp_implementationWithBlock(^(id s) { return g_window; }), "@@:");
        class_addMethod(patched, @selector(windowNumber), imp_implementationWithBlock(^(id s) { return g_window.windowNumber; }), "q@:");
        class_addMethod(patched, @selector(locationInWindow), imp_implementationWithBlock(^(id s) { return at; }), "{CGPoint=dd}@:");
        objc_registerClassPair(patched);
    }
    object_setClass(e, patched);
    // postEvent: loses the window of a wheel event, so ChromeApplication hands this one out itself;
    // the dummy event only wakes whoever is waiting.
    g_test_wheel = e;
    [NSApp postEvent:[NSEvent otherEventWithType:NSEventTypeApplicationDefined location:NSZeroPoint modifierFlags:0
                                       timestamp:0 windowNumber:0 context:nil subtype:0 data1:0 data2:0] atStart:NO];
}
static void dump(NSView *v, int depth) {
    NSString *name = NSStringFromClass(v.class);
    NSRect f = [v convertRect:v.bounds toView:nil];
    fprintf(stderr, "[tree] %*s%s %.0f,%.0f %.0fx%.0f%s\n", depth * 2, "", name.UTF8String,
            f.origin.x, f.origin.y, f.size.width, f.size.height, v.isHidden ? " hidden" : "");
    for (NSView *s in v.subviews) dump(s, depth + 1);
}
static void report(NSString *label) {
    NSResponder *fr = g_window.firstResponder;
    LOG(@"%@: key=%d active=%d firstResponder=%@ search='%@' selectedRow=%ld rows=%lu scrollY=%.0f",
        label, g_window.isKeyWindow, NSApp.isActive, fr.className, g_chrome.search.searchField.stringValue,
        (long)g_chrome.table.selectedRow, (unsigned long)g_rows.count,
        g_chrome.table.enclosingScrollView.contentView.bounds.origin.y);
}
static void self_test_step(int step) {
    NSTableView *t = g_chrome.table;
    switch (step) {
        case 0: report(@"start"); dump(g_window.contentView.superview, 0); break;
        case 1: post_scroll(t.enclosingScrollView); break;
        case 2: report(@"after scroll"); [t scrollRowToVisible:0];
                [g_window makeFirstResponder:g_chrome.search.searchField]; report(@"search focused"); break;
        case 3: post_key(@"t", 17, 0); break;
        case 4: post_key(@"u", 32, 0); break;
        case 5: report(@"after typing tu"); break;
        case 6: { NSRect r = [t rectOfRow:1]; post_click(t, NSMakePoint(NSMidX(r), NSMidY(r))); break; }
        case 7: report(@"after click on row 1"); break;
        case 8: post_key([NSString stringWithFormat:@"%C", (unichar)NSDownArrowFunctionKey], 125,
                         NSEventModifierFlagFunction | NSEventModifierFlagNumericPad); break;
        case 9: report(@"after Down arrow"); break;
        case 10: if (g_pane) post_click(g_pane, NSMakePoint(NSMidX(g_pane.bounds), NSMidY(g_pane.bounds))); break;
        case 11: if (g_pane) post_key(@"z", 6, 0); break;
        case 12: report(@"end"); break;
        case 13: [g_window makeFirstResponder:g_chrome.search.searchField]; break; // selects the old text
        case 14: post_key(@"t", 17, 0); break;
        case 15: post_key(@"ừ", 32, 0); break;
        case 16: report(@"after typing tu-grave over the old query"); break;
        case 17: { NSRect r = [t rectOfRow:0]; post_click(t, NSMakePoint(NSMidX(r), NSMidY(r))); break; }
        case 18: report(@"after click on row 0"); break;
        case 19: { NSRect f = g_window.frame; f.size.width += 140; [g_window setFrame:f display:YES]; break; }
        case 20: report(@"after widening by 140"); if (g_pane) dump(g_pane, 0); break;
        case 23: push_event(@"X"); break;
        default: break;
    }
}
static void start_timers(void) {
    if (!getenv("CHROME_SELFTEST")) return;
    // Hard stop so a hung test run never stays on the desktop.
    [NSTimer scheduledTimerWithTimeInterval:25 repeats:NO block:^(NSTimer *t) { LOG(@"watchdog exit"); _exit(3); }];
    __block int step = 0;
    [NSTimer scheduledTimerWithTimeInterval:0.6 repeats:YES block:^(NSTimer *t) { self_test_step(step++); }];
}

// ---- NSApplication subclass: the pkg/ui pump workaround -------------------------------------------

// pkg/ui pumps NSApp itself and keeps key and wheel events whose view is not a direct sibling of its
// Metal view. This hands the ones aimed at our chrome back to AppKit before pkg/ui sees them.
@interface ChromeApplication : NSApplication
@end
@implementation ChromeApplication
- (NSEvent *)nextEventMatchingMask:(NSEventMask)mask untilDate:(NSDate *)date inMode:(NSRunLoopMode)mode dequeue:(BOOL)dequeue {
    for (;;) {
        NSEvent *e;
        if (dequeue && g_test_wheel && (mask & NSEventMaskScrollWheel)) {
            e = g_test_wheel;
            g_test_wheel = nil;
        } else {
            e = [super nextEventMatchingMask:mask untilDate:date inMode:mode dequeue:dequeue];
        }
        if (!g_pump_fix || !dequeue || !g_pane || e.window != g_window) return e;
        NSView *target = nil;
        if (e.type == NSEventTypeKeyDown || e.type == NSEventTypeKeyUp) {
            NSResponder *fr = g_window.firstResponder;
            if ([fr isKindOfClass:NSView.class]) target = (NSView *)fr;
        } else if (e.type == NSEventTypeScrollWheel) {
            target = [g_window.contentView.superview hitTest:e.locationInWindow];
        }
        if (!target || [target isDescendantOf:g_pane]) return e;
        [self sendEvent:e];
    }
}
@end

// ---- construction ------------------------------------------------------------------------------

static NSViewController *controller(NSView *view) {
    NSViewController *vc = [NSViewController new];
    vc.view = view;
    return vc;
}

static void install(NSWindow *window, NSView *pane) {
    g_queue = [NSMutableArray new];
    g_rows = @[];
    g_window = window;
    g_chrome = [Chrome new];

    NSTableView *table = [NSTableView new];
    [table addTableColumn:[[NSTableColumn alloc] initWithIdentifier:@"w"]];
    table.headerView = nil;
    table.style = NSTableViewStyleSourceList;
    table.dataSource = g_chrome;
    table.delegate = g_chrome;
    g_chrome.table = table;
    NSScrollView *scroll = getenv("CHROME_SELFTEST") ? [WheelLogScrollView new] : [NSScrollView new];
    scroll.documentView = table;
    scroll.hasVerticalScroller = YES;
    scroll.drawsBackground = NO;

    NSSplitViewController *split = [NSSplitViewController new];
    NSSplitViewItem *side = [NSSplitViewItem sidebarWithViewController:controller(scroll)];
    side.minimumThickness = 180;
    side.maximumThickness = 320;
    [split addSplitViewItem:side];
    [split addSplitViewItem:[NSSplitViewItem splitViewItemWithViewController:controller(pane)]];

    NSRect frame = window.frame;
    window.styleMask |= NSWindowStyleMaskFullSizeContentView;
    window.titlebarAppearsTransparent = NO;
    window.titleVisibility = NSWindowTitleHidden;
    window.contentViewController = split;
    NSToolbar *toolbar = [[NSToolbar alloc] initWithIdentifier:@"chrome"];
    toolbar.delegate = g_chrome;
    toolbar.displayMode = NSToolbarDisplayModeIconOnly;
    window.toolbarStyle = NSWindowToolbarStyleUnified;
    window.toolbar = toolbar;
    [window setFrame:frame display:YES];
    start_timers();
}

// Must run before anything else creates NSApp.
void chrome_prepare_app(void);

// Probe A: a window of our own, no pkg/ui.
void chrome_open_native(void) {
    @autoreleasepool {
        NSCAssert(NSThread.isMainThread, @"not on the main thread");
        chrome_prepare_app();
        [NSApplication sharedApplication];
        [NSApp setActivationPolicy:NSApplicationActivationPolicyRegular];
        [NSApp finishLaunching];
        NSWindow *win = [[NSWindow alloc] initWithContentRect:NSMakeRect(0, 0, 760, 460)
            styleMask:NSWindowStyleMaskTitled | NSWindowStyleMaskClosable | NSWindowStyleMaskResizable
              backing:NSBackingStoreBuffered defer:NO];
        win.releasedWhenClosed = NO;
        NSView *pane = [NSView new];
        NSTextField *content = [NSTextField wrappingLabelWithString:@""];
        content.translatesAutoresizingMaskIntoConstraints = NO;
        content.font = [NSFont systemFontOfSize:22];
        [pane addSubview:content];
        [content.topAnchor constraintEqualToAnchor:pane.safeAreaLayoutGuide.topAnchor constant:20].active = YES;
        [content.leadingAnchor constraintEqualToAnchor:pane.safeAreaLayoutGuide.leadingAnchor constant:20].active = YES;
        [content.trailingAnchor constraintEqualToAnchor:pane.trailingAnchor constant:-20].active = YES;
        install(win, pane);
        g_chrome.content = content;
        win.delegate = g_chrome;
        [win center];
        [win makeKeyAndOrderFront:nil];
        [NSApp activateIgnoringOtherApps:YES];
    }
}

// Must run before anything else creates NSApp.
void chrome_prepare_app(void) {
    g_pump_fix = getenv("CHROME_PUMP_FIX") != NULL;
    if (g_pump_fix || getenv("CHROME_SELFTEST")) [ChromeApplication sharedApplication];
}

// ---- probe B: wrap pkg/ui's window ---------------------------------------------------------------

// Returns the fd that becomes readable when an event is queued, or -1.
int32_t chrome_adopt(uint64_t host) {
    @autoreleasepool {
        NSWindow *win = (__bridge NSWindow *)blood_mac_nswindow(host);
        if (!win || pipe(g_pipe) != 0) return -1;
        fcntl(g_pipe[0], F_SETFL, O_NONBLOCK);
        LOG(@"NSApp class=%@", NSApp.className);
        dump(win.contentView.superview, 0);
        g_pane = win.contentView;
        win.contentView = [NSView new]; // release pkg/ui's root so a view controller can own it
        install(win, g_pane);
        return g_pipe[0];
    }
}

// ---- called from Blood -------------------------------------------------------------------------

// Writes one event (kind byte + UTF-8 payload) and returns its length; 0 when nothing is queued.
// Without a pipe (probe A) it pumps AppKit for up to wait_ms first.
uint64_t chrome_next_event(uint64_t wait_ms, uint8_t *out, size_t cap) {
    @autoreleasepool {
        // shortcut: wakes every 20 ms so timer-queued events are seen; block on one posted wake event in the app.
        if (g_pipe[0] < 0 && g_queue.count == 0) {
            NSDate *until = [NSDate dateWithTimeIntervalSinceNow:(double)wait_ms / 1000.0];
            while (g_queue.count == 0 && until.timeIntervalSinceNow > 0) {
                NSEvent *e = [NSApp nextEventMatchingMask:NSEventMaskAny untilDate:[NSDate dateWithTimeIntervalSinceNow:0.02]
                                                   inMode:NSDefaultRunLoopMode dequeue:YES];
                if (e) [NSApp sendEvent:e];
                [NSApp updateWindows];
            }
        }
        if (g_queue.count == 0) return 0;
        NSData *d = [g_queue[0] dataUsingEncoding:NSUTF8StringEncoding];
        [g_queue removeObjectAtIndex:0];
        char byte;
        if (g_pipe[0] >= 0) (void)read(g_pipe[0], &byte, 1);
        size_t n = d.length < cap ? d.length : cap; // shortcut: truncates long queries (a cut UTF-8 event is then ignored), size the buffer for real use
        memcpy(out, d.bytes, n);
        return n;
    }
}

// rows: newline-separated, copied before returning.
void chrome_set_rows(const uint8_t *rows, size_t len) {
    @autoreleasepool {
        NSString *all = [[NSString alloc] initWithBytes:rows length:len encoding:NSUTF8StringEncoding];
        g_rows = all.length ? [all componentsSeparatedByString:@"\n"] : @[];
        g_reloading = true;
        [g_chrome.table reloadData];
        g_reloading = false;
    }
}

void chrome_set_content(const uint8_t *text, size_t len) {
    @autoreleasepool {
        g_chrome.content.stringValue = [[NSString alloc] initWithBytes:text length:len encoding:NSUTF8StringEncoding] ?: @"";
    }
}
