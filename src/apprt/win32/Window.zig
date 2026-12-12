const Window = @This();

const std = @import("std");
const apprt = @import("../../apprt.zig");
const configpkg = @import("../../config.zig");
const App = @import("App.zig");
const CoreSurface = @import("../../Surface.zig");
const Surface = @import("Surface.zig");
const TabBar = @import("TabBar.zig");
const SplitView = @import("SplitView.zig");
const CommandPalette = @import("CommandPalette.zig");
const TabOverview = @import("TabOverview.zig");
const TabMru = @import("TabMru.zig").TabMru;
const UndoHistory = @import("UndoHistory.zig");
const SessionState = @import("SessionState.zig");
const c = @import("c.zig");
const dialogs = @import("dialogs.zig");

const log = std.log.scoped(.win32);

const L = std.unicode.utf8ToUtf16LeStringLiteral;
const style = c.WS_OVERLAPPEDWINDOW | c.WS_CLIPCHILDREN;
const ex_style: c.DWORD = 0;
const default_columns = 80;
const default_rows = 24;
const cascade_step = 32;

app: *App,
hwnd: ?c.HWND = null,
tabs: std.ArrayList(Tab) = .empty,
active: usize = 0,
next_tab_id: u64 = 1,
tab_mru: TabMru = .{},
tab_bar: TabBar = .{},
split_view: SplitView = .{},
command_palette: CommandPalette = .{},
tab_overview: TabOverview = .{},
drag: ?SplitView.Handle = null,
sizing: bool = false,
size_limit: apprt.action.SizeLimit = .{
    .min_width = 0,
    .min_height = 0,
    .max_width = 0,
    .max_height = 0,
},
default_size: ?apprt.action.InitialSize = null,
decorations_override: ?bool = null,
opaque_override: bool = false,
is_quick_terminal: bool = false,
title_override: ?[:0]const u8 = null,
bell_ringing: bool = false,
fullscreen_saved: ?FullscreenSaved = null,
suspended: bool = false,
display_off: bool = false,
power_notify: ?c.HPOWERNOTIFY = null,
tab_bar_rect: c.RECT = .{},
tab_bar_shown: bool = false,

pub const Tab = struct {
    id: u64,
    tree: SplitView.Tree,
    focused: *Surface,
    title_override: ?[:0]const u8 = null,
    needs_hide: bool = true,
};

const FullscreenSaved = struct {
    style: c.LONG_PTR,
    placement: c.WINDOWPLACEMENT,
};

pub const Chrome = struct {
    dark: bool = true,
    caption: ?c.COLORREF = null,
    text: ?c.COLORREF = null,

    pub fn init(
        config: *const configpkg.Config,
        scheme: apprt.ColorScheme,
        override: ?apprt.action.WindowTheme,
    ) Chrome {
        return initWithDynamic(config, scheme, override, null, null);
    }

    pub fn initWithDynamic(
        config: *const configpkg.Config,
        scheme: apprt.ColorScheme,
        override: ?apprt.action.WindowTheme,
        dynamic_bg: ?configpkg.Config.Color,
        dynamic_fg: ?configpkg.Config.Color,
    ) Chrome {
        const theme: configpkg.Config.WindowTheme = if (override) |ov| switch (ov) {
            .config => config.@"window-theme",
            .system => .system,
            .light => .light,
            .dark => .dark,
        } else config.@"window-theme";

        const bg_base = dynamic_bg orelse config.background;
        const fg_base = dynamic_fg orelse config.foreground;

        return switch (theme) {
            .auto => .{ .dark = isDark(bg_base) },
            .system => .{ .dark = scheme == .dark },
            .light => .{ .dark = false },
            .dark => .{ .dark = true },
            .ghostty => ghostty: {
                const bg = config.@"window-titlebar-background" orelse bg_base;
                const fg = config.@"window-titlebar-foreground" orelse fg_base;
                break :ghostty .{
                    .dark = isDark(bg),
                    .caption = colorRef(bg),
                    .text = colorRef(fg),
                };
            },
        };
    }

    pub fn isDark(color: configpkg.Config.Color) bool {
        return color.toTerminalRGB().perceivedLuminance() <= 0.5;
    }

    pub fn colorRef(color: configpkg.Config.Color) c.COLORREF {
        return @as(c.COLORREF, color.r) |
            (@as(c.COLORREF, color.g) << 8) |
            (@as(c.COLORREF, color.b) << 16);
    }
};

pub fn create(app: *App, parent: ?*CoreSurface) !*Window {
    const prev = app.activeWindow();
    const self = try createHost(app);
    const hwnd = self.hwnd.?;
    errdefer _ = c.DestroyWindow(hwnd);

    if (!self.decorationsEnabled()) self.applyDecorations();
    _ = try self.addTab(parent, .window);
    self.place(prev);

    self.applyChrome(app.chrome);
    _ = c.ShowWindow(hwnd, if (app.config.maximize) c.SW_MAXIMIZE else c.SW_SHOWNORMAL);
    if (app.config.fullscreen != .false) self.toggleFullscreen();
    _ = c.UpdateWindow(hwnd);
    log.debug("window created hwnd={x}", .{@intFromPtr(hwnd)});
    return self;
}

pub fn createQuickTerminal(app: *App) !*Window {
    const self = try createHostWithStyle(
        app,
        c.WS_POPUP | c.WS_CLIPCHILDREN,
        c.WS_EX_TOPMOST | c.WS_EX_TOOLWINDOW,
        true,
    );
    const hwnd = self.hwnd.?;
    errdefer _ = c.DestroyWindow(hwnd);

    _ = try self.addTab(null, .window);
    self.applyChrome(app.chrome);
    return self;
}

fn createHost(app: *App) !*Window {
    return createHostWithStyle(app, style, ex_style, false);
}

fn createHostWithStyle(app: *App, win_style: c.DWORD, win_ex_style: c.DWORD, quick_term: bool) !*Window {
    const alloc = app.core_app.alloc;
    const self = try alloc.create(Window);
    self.* = .{ .app = app, .is_quick_terminal = quick_term };

    const hwnd = c.CreateWindowExW(
        win_ex_style,
        App.window_class_name,
        L("Anitty"),
        win_style,
        c.CW_USEDEFAULT,
        c.CW_USEDEFAULT,
        c.CW_USEDEFAULT,
        c.CW_USEDEFAULT,
        null,
        null,
        app.instance,
        self,
    ) orelse {
        alloc.destroy(self);
        return error.CreateWindowFailed;
    };
    errdefer _ = c.DestroyWindow(hwnd);

    try app.addWindow(self);
    self.power_notify = c.RegisterPowerSettingNotification(
        hwnd,
        &c.GUID_CONSOLE_DISPLAY_STATE,
        c.DEVICE_NOTIFY_WINDOW_HANDLE,
    );
    try self.tab_bar.create(hwnd, app.instance);
    try self.tab_overview.create(hwnd, app.instance);
    try self.command_palette.create(hwnd, app.instance);
    return self;
}

pub fn destroy(self: *Window) void {
    self.destroyTabs();
    if (self.hwnd) |hwnd| _ = c.DestroyWindow(hwnd);
}

fn destroyTabs(self: *Window) void {
    self.cancelDrag();
    self.split_view.clear();
    while (self.tabs.pop()) |tab| self.destroyTab(tab);
    self.active = 0;
}

fn destroyTab(self: *Window, tab: Tab) void {
    const alloc = self.app.core_app.alloc;
    var tree = tab.tree;
    if (tab.title_override) |v| alloc.free(v);
    tree.deinit();
}

pub fn restoreFromSession(app: *App, sw: SessionState.SavedWindow) !*Window {
    const alloc = app.core_app.alloc;
    const prev = app.activeWindow();
    const self = try createHost(app);
    const hwnd = self.hwnd.?;
    errdefer self.destroy();

    self.decorations_override = sw.decorations_override;
    self.opaque_override = sw.opaque_override;
    if (!self.decorationsEnabled()) self.applyDecorations();
    if (sw.title_override) |t| {
        if (t.len > 0) self.title_override = try alloc.dupeSentinel(u8, t, 0);
    }

    const content_rect = self.contentRect(sw.tabs.len);
    for (sw.tabs) |st| {
        if (st.nodes.len == 0) continue;
        var arena: std.heap.ArenaAllocator = .init(alloc);
        errdefer arena.deinit();
        const tree_alloc = arena.allocator();
        const nodes = try tree_alloc.alloc(SplitView.Tree.Node, st.nodes.len);
        var created: std.ArrayList(*Surface) = .empty;
        defer {
            for (created.items) |s| s.unref();
            created.deinit(alloc);
        }

        var focused: ?*Surface = null;
        for (st.nodes, 0..) |sn, idx| {
            switch (sn.kind) {
                .leaf => {
                    const s = try Surface.createWithWorkingDirectory(
                        self,
                        content_rect,
                        .window,
                        null,
                        sn.pwd,
                    );
                    try created.append(alloc, s);
                    if (sn.title_override) |to| {
                        if (to.len > 0) {
                            const to_z = try alloc.dupeSentinel(u8, to, 0);
                            defer alloc.free(to_z);
                            try s.setTitleOverride(to_z);
                        }
                    }
                    nodes[idx] = .{ .leaf = s.ref() };
                    if (focused == null or idx == st.focused_leaf) focused = s;
                },
                .split => {
                    const left_idx = @min(@as(usize, st.nodes.len - 1), sn.left);
                    const right_idx = @min(@as(usize, st.nodes.len - 1), sn.right);
                    nodes[idx] = .{ .split = .{
                        .layout = sn.layout,
                        .ratio = @floatCast(std.math.clamp(sn.ratio, 0.05, 0.95)),
                        .left = @fromBackingInt(@intCast(left_idx)),
                        .right = @fromBackingInt(@intCast(right_idx)),
                    } };
                },
            }
        }
        const focus_surface = focused orelse continue;
        const zoomed: ?SplitView.Handle = if (st.zoomed_node) |zn|
            if (zn < nodes.len) @fromBackingInt(zn) else null
        else
            null;
        const tree: SplitView.Tree = .{
            .arena = arena,
            .nodes = nodes,
            .zoomed = zoomed,
        };
        const tab_title: ?[:0]const u8 = if (st.title_override) |to|
            if (to.len > 0) try alloc.dupeSentinel(u8, to, 0) else null
        else
            null;
        const id = self.allocTabId();
        try self.tabs.append(alloc, .{
            .id = id,
            .tree = tree,
            .focused = focus_surface,
            .title_override = tab_title,
        });
    }
    if (self.tabs.items.len == 0) return error.NoTabsRestored;

    if (sw.width > 0 and sw.height > 0 and sw.x != c.CW_USEDEFAULT and sw.y != c.CW_USEDEFAULT) {
        _ = c.SetWindowPos(
            hwnd,
            null,
            sw.x,
            sw.y,
            sw.width,
            sw.height,
            c.SWP_NOZORDER | c.SWP_NOACTIVATE,
        );
    } else {
        self.place(prev);
    }

    self.active = @min(sw.active_tab, self.tabs.items.len - 1);
    self.applyChrome(app.chrome);
    _ = c.ShowWindow(hwnd, if (sw.maximized or app.config.maximize) c.SW_MAXIMIZE else c.SW_SHOWNORMAL);
    if (sw.fullscreen or app.config.fullscreen != .false) self.toggleFullscreen();
    _ = c.UpdateWindow(hwnd);
    self.activate(self.active, null);
    return self;
}

pub fn restoreFromUndo(app: *App, cw: *UndoHistory.CloseWindowOp) !*Window {
    const alloc = app.core_app.alloc;
    const prev = app.activeWindow();
    const self = try createHost(app);
    const hwnd = self.hwnd.?;
    errdefer _ = c.DestroyWindow(hwnd);

    self.decorations_override = cw.decorations_override;
    self.opaque_override = cw.opaque_override;
    if (!self.decorationsEnabled()) self.applyDecorations();

    try self.tabs.ensureUnusedCapacity(alloc, cw.tabs.len);
    self.title_override = cw.title_override;
    cw.title_override = null;
    for (cw.tabs) |*saved| {
        var it = saved.tree.iterator();
        while (it.next()) |node| node.view.attachToWindow(self);
        const id = self.allocTabId();
        self.tabs.appendAssumeCapacity(.{
            .id = id,
            .tree = saved.tree,
            .focused = saved.focused,
            .title_override = saved.title_override,
        });
        saved.tree = .empty;
        saved.title_override = null;
    }

    if (cw.rect.right > cw.rect.left and cw.rect.bottom > cw.rect.top) {
        _ = c.SetWindowPos(
            hwnd,
            null,
            cw.rect.left,
            cw.rect.top,
            cw.rect.right - cw.rect.left,
            cw.rect.bottom - cw.rect.top,
            c.SWP_NOZORDER | c.SWP_NOACTIVATE,
        );
    } else {
        self.place(prev);
    }

    self.active = @min(cw.active, @max(1, self.tabs.items.len) - 1);
    if (self.tabs.items.len > 0) {
        self.tab_mru.activate(app.core_app.alloc, self.tabs.items[self.active].id) catch |err| {
            log.warn("failed to restore tab history err={}", .{err});
        };
    }
    self.applyChrome(app.chrome);
    _ = c.ShowWindow(hwnd, c.SW_SHOWNORMAL);
    _ = c.UpdateWindow(hwnd);
    _ = c.SetForegroundWindow(hwnd);
    self.focusActive();
    self.refreshTitle();
    return self;
}

pub fn requestClose(self: *Window) void {
    if (self.hwnd) |hwnd| _ = c.PostMessageW(hwnd, c.WM_CLOSE, 0, 0);
}

pub fn activeSurface(self: *const Window) ?*Surface {
    if (self.active >= self.tabs.items.len) return null;
    return self.tabs.items[self.active].focused;
}

pub fn palette(self: *const Window) TabBar.Palette {
    return if (self.activeSurface()) |s| s.palette() else .init(&self.app.config);
}

fn syncOverlaysOnTabChange(self: *Window) void {
    if (self.command_palette.visible) self.command_palette.hide();
    if (self.tab_overview.visible) {
        self.tab_overview.refreshFilter();
        self.tab_overview.invalidate();
    }
}

pub fn tabIndex(self: *const Window, surface: *const Surface) ?usize {
    for (self.tabs.items, 0..) |*tab, i| {
        if (tab.tree.locate(surface) != null) return i;
    }
    return null;
}

pub fn tabTitle(self: *const Window, index: usize) []const u8 {
    const tab = self.tabs.items[index];
    return tab.title_override orelse tab.focused.getEffectiveTitle() orelse "Anitty";
}

pub fn forgetTabId(self: *Window, id: u64) void {
    self.tab_mru.remove(id);
}

pub fn makeRestoredTab(
    self: *Window,
    tree: SplitView.Tree,
    focused: *Surface,
    title_override: ?[:0]const u8,
) Tab {
    return .{
        .id = self.allocTabId(),
        .tree = tree,
        .focused = focused,
        .title_override = title_override,
    };
}

fn allocTabId(self: *Window) u64 {
    const id = self.next_tab_id;
    self.next_tab_id +%= 1;
    if (self.next_tab_id == 0) self.next_tab_id = 1;
    return id;
}

fn tabIndexById(self: *const Window, id: u64) ?usize {
    for (self.tabs.items, 0..) |tab, index| {
        if (tab.id == id) return index;
    }
    return null;
}

const TabBarInsets = struct {
    left: i32 = 0,
    top: i32 = 0,
    right: i32 = 0,
};

fn tabBarInsetsFor(
    visible: bool,
    location: configpkg.Config.WindowsTabsLocation,
    horizontal_height: i32,
    vertical_width: i32,
) TabBarInsets {
    if (!visible) return .{};
    return switch (location) {
        .top => .{ .top = horizontal_height },
        .left => .{ .left = vertical_width },
        .right => .{ .right = vertical_width },
    };
}

test "Windows tab bar insets follow location" {
    try std.testing.expectEqualDeep(
        TabBarInsets{ .top = 32 },
        tabBarInsetsFor(true, .top, 32, 220),
    );
    try std.testing.expectEqualDeep(
        TabBarInsets{ .left = 220 },
        tabBarInsetsFor(true, .left, 32, 220),
    );
    try std.testing.expectEqualDeep(
        TabBarInsets{ .right = 220 },
        tabBarInsetsFor(true, .right, 32, 220),
    );
    try std.testing.expectEqualDeep(
        TabBarInsets{},
        tabBarInsetsFor(false, .left, 32, 220),
    );
}

fn tabBarVisible(self: *const Window, count: usize) bool {
    if (self.is_quick_terminal and count <= 1) return false;
    return switch (self.app.config.@"window-show-tab-bar") {
        .always => true,
        .auto => count > 1,
        .never => false,
    };
}

fn tabBarInsets(self: *const Window, count: usize) TabBarInsets {
    const hwnd = self.hwnd orelse return .{};
    const dpi = c.GetDpiForWindow(hwnd);
    const vertical_width = c.scaleDpi(
        std.math.clamp(self.app.config.@"windows-vertical-tabs-width", 140, 480),
        dpi,
    );
    return tabBarInsetsFor(
        self.tabBarVisible(count),
        self.app.config.@"windows-tabs-location",
        self.tab_bar.height(),
        vertical_width,
    );
}

pub fn contentRect(self: *const Window, count: usize) c.RECT {
    var rect: c.RECT = .{};
    const hwnd = self.hwnd orelse return rect;
    _ = c.GetClientRect(hwnd, &rect);
    const insets = self.tabBarInsets(count);
    rect.left = @min(rect.right, rect.left + insets.left);
    rect.top = @min(rect.bottom, rect.top + insets.top);
    rect.right = @max(rect.left, rect.right - insets.right);
    return rect;
}

pub fn newTab(self: *Window, parent: ?*CoreSurface) void {
    const p = parent orelse if (self.activeSurface()) |s| s.core() else null;
    _ = self.addTab(p, .tab) catch |err| {
        log.warn("error creating tab err={}", .{err});
    };
}

fn addTab(
    self: *Window,
    parent: ?*CoreSurface,
    context: apprt.surface.NewSurfaceContext,
) !*Surface {
    const alloc = self.app.core_app.alloc;
    try self.tabs.ensureUnusedCapacity(alloc, 1);
    const count = self.tabs.items.len;
    const index = switch (self.app.config.@"window-new-tab-position") {
        .current => if (count == 0) 0 else @min(self.active + 1, count),
        .end => count,
    };
    const prev = self.activeSurface();
    const surface = try Surface.create(self, self.contentRect(count + 1), context, parent);
    defer surface.unref();
    const tree = try SplitView.Tree.init(alloc, surface);
    const id = self.allocTabId();
    self.tabs.insertAssumeCapacity(index, .{ .id = id, .tree = tree, .focused = surface });
    self.activate(index, prev);
    return surface;
}

pub fn activateTab(self: *Window, index: usize, prev: ?*Surface) void {
    self.activate(index, prev);
}

pub fn relayout(self: *Window) void {
    self.syncOverlaysOnTabChange();
    self.layout();
    self.focusActive();
    self.updateDwmColors(self.app.chrome);
    self.syncDisplayAffinity();
    self.tab_bar.invalidate();
    self.refreshTitle();
}

fn activate(self: *Window, index: usize, prev: ?*Surface) void {
    if (index >= self.tabs.items.len) return;
    const focus = self.shouldFocus(prev);
    if (index != self.active) self.cancelDrag();
    self.active = index;
    self.tab_mru.activate(self.app.core_app.alloc, self.tabs.items[index].id) catch |err| {
        log.warn("failed to update tab history err={}", .{err});
    };
    self.syncOverlaysOnTabChange();
    self.layout();
    self.tab_bar.ensureActiveVisible();
    if (focus) self.focusActive();
    self.updateDwmColors(self.app.chrome);
    self.syncDisplayAffinity();
    self.tab_bar.invalidate();
    self.refreshTitle();
}

fn shouldFocus(self: *const Window, prev: ?*Surface) bool {
    const hwnd = self.hwnd orelse return false;
    if (prev) |p| if (p.hwnd) |h| if (c.GetFocus() == h) return true;
    return c.GetForegroundWindow() == hwnd and !c.IsIconic(hwnd).toBool();
}

fn focusActive(self: *Window) void {
    const surface = self.activeSurface() orelse return;
    if (surface.hwnd) |h| _ = c.SetFocus(h);
}

pub fn selectSurface(self: *Window, surface: *Surface) void {
    const index = self.tabIndex(surface) orelse return;
    if (index == self.active) return self.focusSplit(index, surface);
    self.retarget(&self.tabs.items[index], surface);
    self.selectTab(index);
}

pub fn selectTab(self: *Window, index: usize) void {
    self.tab_bar.cancelRename(false);
    if (index == self.active) return;
    self.activate(index, self.activeSurface());
}

pub fn gotoTab(self: *Window, tab: apprt.action.GotoTab) bool {
    const total = self.tabs.items.len;
    if (total == 0) return false;
    const current = @min(self.active, total - 1);
    const target: usize = switch (tab) {
        .previous => if (current > 0) current - 1 else total - 1,
        .next => if (current < total - 1) current + 1 else 0,
        .last => total - 1,
        .last_active => last: {
            const current_id = self.tabs.items[current].id;
            const id = self.tab_mru.previous(current_id) orelse return false;
            break :last self.tabIndexById(id) orelse return false;
        },
        _ => n: {
            const n = std.math.cast(usize, @backingInt(tab)) orelse return false;
            if (n == 0) return false;
            break :n @min(n - 1, total - 1);
        },
    };
    if (target == current) return false;
    self.selectTab(target);
    return true;
}

pub fn moveTab(self: *Window, surface: *Surface, amount: isize) bool {
    self.tab_bar.cancelRename(false);
    const total = self.tabs.items.len;
    if (total <= 1) return false;
    const pos = self.tabIndex(surface) orelse return false;
    const max: isize = @intCast(total - 1);
    const initial: isize = @as(isize, @intCast(pos)) + amount;
    const desired: usize = @intCast(if (initial < 0)
        @max(0, max + initial + 1)
    else if (initial > max)
        @min(max, initial - max - 1)
    else
        initial);
    if (desired == pos) return false;
    const active = self.activeSurface();
    const tab = self.tabs.orderedRemove(pos);
    self.tabs.insertAssumeCapacity(desired, tab);
    if (active) |a| self.active = self.tabIndex(a) orelse self.active;
    self.syncOverlaysOnTabChange();
    self.tab_bar.invalidate();
    return true;
}

pub fn moveTabToNewWindow(self: *Window, surface: *Surface) bool {
    const index = self.tabIndex(surface) orelse return false;
    if (self.tabs.items.len <= 1) return false;
    return self.tearOffTab(index, null, 0);
}

pub fn detachTab(self: *Window, index: usize, pt: c.POINT, grab: i32) ?*Window {
    if (self.tabs.items.len <= 1) return null;
    return self.spawnWindow(index, pt, grab, true);
}

pub fn dropTab(self: *Window, index: usize, pt: c.POINT, grab: i32) void {
    const root = if (c.WindowFromPoint(pt)) |h| c.GetAncestor(h, c.GA_ROOT) else null;
    if (root) |r| for (self.app.windows.items) |target| {
        if (target == self or target.hwnd != r) continue;
        const at = target.tab_bar.dropIndex(pt) orelse break;
        if (!self.transferTab(index, target, at)) return;
        if (target.hwnd) |h| _ = c.SetForegroundWindow(h);
        return;
    };
    _ = self.tearOffTab(index, pt, grab);
}

fn droppedWindowOrigin(
    location: configpkg.Config.WindowsTabsLocation,
    pt: c.POINT,
    grab: i32,
    bar: c.POINT,
    frame: c.RECT,
    window_width: i32,
) c.POINT {
    return switch (location) {
        .top => .{
            .x = pt.x - grab + frame.left,
            .y = pt.y - @divTrunc(bar.y, 2) + frame.top,
        },
        .left => .{
            .x = pt.x - @divTrunc(bar.x, 2) + frame.left,
            .y = pt.y - grab + frame.top,
        },
        .right => .{
            .x = pt.x - window_width + @divTrunc(bar.x, 2) - frame.right,
            .y = pt.y - grab + frame.top,
        },
    };
}

test "dropped window origin follows tab orientation" {
    const pt: c.POINT = .{ .x = 500, .y = 300 };
    const frame: c.RECT = .{ .left = -8, .top = -31, .right = 8, .bottom = 8 };
    try std.testing.expectEqual(
        c.POINT{ .x = 472, .y = 253 },
        droppedWindowOrigin(.top, pt, 20, .{ .x = 0, .y = 32 }, frame, 800),
    );
    try std.testing.expectEqual(
        c.POINT{ .x = 382, .y = 249 },
        droppedWindowOrigin(.left, pt, 20, .{ .x = 220, .y = 0 }, frame, 800),
    );
    try std.testing.expectEqual(
        c.POINT{ .x = -198, .y = 249 },
        droppedWindowOrigin(.right, pt, 20, .{ .x = 220, .y = 0 }, frame, 800),
    );
}

fn tearOffTab(self: *Window, index: usize, drop: ?c.POINT, grab: i32) bool {
    const hwnd = self.hwnd orelse return false;
    if (index >= self.tabs.items.len) return false;
    const dpi = c.GetDpiForWindow(hwnd);
    var frame: c.RECT = .{};
    _ = c.AdjustWindowRectExForDpi(&frame, style, .FALSE, ex_style, dpi);

    if (self.tabs.items.len == 1) {
        const pt = drop orelse return false;
        var rect: c.RECT = .{};
        _ = c.GetWindowRect(hwnd, &rect);
        const origin = droppedWindowOrigin(
            self.app.config.@"windows-tabs-location",
            pt,
            grab,
            self.tabBarSize(),
            frame,
            rect.right - rect.left,
        );
        _ = c.SetWindowPos(hwnd, null, origin.x, origin.y, 0, 0, c.SWP_NOSIZE | c.SWP_NOZORDER | c.SWP_NOACTIVATE);
        return true;
    }
    return self.spawnWindow(index, drop, grab, false) != null;
}

fn spawnWindow(self: *Window, index: usize, drop: ?c.POINT, grab: i32, live: bool) ?*Window {
    const hwnd = self.hwnd orelse return null;
    if (index >= self.tabs.items.len) return null;
    const dpi = c.GetDpiForWindow(hwnd);
    var frame: c.RECT = .{};
    _ = c.AdjustWindowRectExForDpi(&frame, style, .FALSE, ex_style, dpi);

    const content = self.contentRect(self.tabs.items.len);
    const target = createHost(self.app) catch |err| {
        log.warn("error creating window for tab err={}", .{err});
        return null;
    };
    const target_hwnd = target.hwnd.?;
    const bar = target.tabBarSize();
    const content_w: u32 = @intCast(@max(1, content.right - content.left));
    const content_h: u32 = @intCast(@max(1, content.bottom - content.top));
    const size = outerSize(
        target_hwnd,
        content_w + @as(u32, @intCast(bar.x)),
        content_h + @as(u32, @intCast(bar.y)),
    );

    var x: i32 = 0;
    var y: i32 = 0;
    if (drop) |pt| {
        const origin = droppedWindowOrigin(
            target.app.config.@"windows-tabs-location",
            pt,
            grab,
            bar,
            frame,
            size.x,
        );
        x = origin.x;
        y = origin.y;
    } else {
        var rect: c.RECT = .{};
        _ = c.GetWindowRect(hwnd, &rect);
        const step: i32 = @intCast(@divTrunc(cascade_step * dpi, 96));
        x = rect.left + step;
        y = rect.top + step;
    }
    if (!live) {
        const monitor = c.MonitorFromPoint(drop orelse .{ .x = x, .y = y }, c.MONITOR_DEFAULTTONEAREST);
        var r: c.RECT = .{ .left = x, .top = y, .right = x + size.x, .bottom = y + size.y };
        clampToMonitorWorkArea(monitor, &r);
        x = r.left;
        y = r.top;
    }
    const on: c.BOOL = .TRUE;
    _ = c.DwmSetWindowAttribute(target_hwnd, c.DWMWA_CLOAK, &on, @sizeOf(c.BOOL));
    if (live) target.setTransitions(false);
    target.applyChrome(self.app.chrome);
    _ = c.SetWindowPos(target_hwnd, null, x, y, size.x, size.y, c.SWP_NOACTIVATE);

    if (!self.transferTab(index, target, 0)) {
        _ = c.DestroyWindow(target_hwnd);
        return null;
    }
    _ = c.ShowWindow(target_hwnd, if (live) c.SW_SHOWNA else c.SW_SHOWNORMAL);
    _ = c.UpdateWindow(target_hwnd);
    target.presentActive(reveal_timeout_ms);
    const off: c.BOOL = .FALSE;
    _ = c.DwmSetWindowAttribute(target_hwnd, c.DWMWA_CLOAK, &off, @sizeOf(c.BOOL));
    return target;
}

const reveal_timeout_ms = 80;

pub fn setTransitions(self: *Window, enabled: bool) void {
    const hwnd = self.hwnd orelse return;
    const disabled: c.BOOL = if (enabled) .FALSE else .TRUE;
    _ = c.DwmSetWindowAttribute(hwnd, c.DWMWA_TRANSITIONS_FORCEDISABLED, &disabled, @sizeOf(c.BOOL));
}

fn presentActive(self: *Window, timeout_ms: u32) void {
    if (self.active >= self.tabs.items.len) return;
    const tab = &self.tabs.items[self.active];
    const n: u32 = @intCast(@max(1, tab.tree.nodes.len));
    var it = tab.tree.iterator();
    while (it.next()) |entry| {
        if (!entry.view.presentFresh(@max(10, timeout_ms / n))) {
            log.debug("reveal present timed out", .{});
        }
    }
}

pub fn transferTab(self: *Window, index: usize, target: *Window, at: usize) bool {
    if (target.hwnd == null) return false;
    if (index >= self.tabs.items.len) return false;
    target.tabs.ensureUnusedCapacity(self.app.core_app.alloc, 1) catch return false;
    self.cancelDrag();
    target.cancelDrag();
    const tab = self.tabs.orderedRemove(index);
    self.tab_mru.remove(tab.id);

    var tree = tab.tree;
    var it = tree.iterator();
    while (it.next()) |entry| {
        entry.view.attachToWindow(target);
    }
    const prev = target.activeSurface();
    const pos = @min(at, target.tabs.items.len);
    var moved = tab;
    moved.id = target.allocTabId();
    moved.needs_hide = true;
    target.tabs.insertAssumeCapacity(pos, moved);
    target.activate(pos, prev);

    const remaining = self.tabs.items.len;
    if (remaining == 0) {
        self.active = 0;
        self.split_view.clear();
        if (self.hwnd) |h| _ = c.DestroyWindow(h);
        return true;
    }
    if (index < self.active) {
        self.active -= 1;
    } else if (index == self.active) {
        self.activate(@min(index, remaining - 1), null);
    }
    self.syncOverlaysOnTabChange();
    self.layout();
    self.tab_bar.invalidate();
    self.refreshTitle();
    return true;
}

pub fn setTabTitle(self: *Window, surface: *Surface, title: [:0]const u8) !void {
    const index = self.tabIndex(surface) orelse return;
    const alloc = self.app.core_app.alloc;
    const copy: ?[:0]const u8 = if (title.len == 0) null else try alloc.dupeSentinel(u8, title, 0);
    const tab = &self.tabs.items[index];
    if (tab.title_override) |v| alloc.free(v);
    tab.title_override = copy;
    self.tab_bar.invalidate();
    if (index == self.active) self.refreshTitle();
}

pub fn surfaceTitleChanged(self: *Window, surface: *Surface) void {
    self.tab_bar.invalidate();
    if (self.activeSurface() == surface) self.refreshTitle();
}

pub fn surfaceColorChanged(self: *Window, surface: *Surface) void {
    self.tab_bar.invalidate();
    if (self.activeSurface() == surface) {
        self.updateDwmColors(self.app.chrome);
        if (self.command_palette.visible) self.command_palette.invalidate();
        if (self.tab_overview.visible) self.tab_overview.invalidate();
        if (self.hwnd) |hwnd| _ = c.InvalidateRect(hwnd, null, .FALSE);
    }
}

pub fn surfaceFocused(self: *Window, surface: *Surface) void {
    const index = self.tabIndex(surface) orelse return;
    const tab = &self.tabs.items[index];
    if (tab.focused == surface) return;
    tab.focused = surface;
    const split = tab.tree.isSplit();
    var it = tab.tree.iterator();
    while (it.next()) |entry| {
        entry.view.overlay.setUnfocusedSplit(index == self.active and split and entry.view != surface);
    }
    self.tab_bar.invalidate();
    if (index == self.active) {
        self.updateDwmColors(self.app.chrome);
        self.refreshTitle();
    }
}

fn tabNeedsConfirm(self: *Window, index: usize) bool {
    var it = self.tabs.items[index].tree.iterator();
    while (it.next()) |entry| {
        if (entry.view.core().needsConfirmQuit()) return true;
    }
    return false;
}

pub fn closeTabAt(self: *Window, index: usize) void {
    if (index >= self.tabs.items.len) return;
    const surface = self.tabs.items[index].focused;
    if (self.tabNeedsConfirm(index) and !dialogs.confirmClose(self.hwnd, .tab)) return;
    const i = self.tabIndex(surface) orelse return;
    self.removeTab(i);
}

pub fn closeTabs(self: *Window, surface: *Surface, mode: apprt.action.CloseTabMode) void {
    const pos = self.tabIndex(surface) orelse return;
    if (mode == .this) return self.closeTabAt(pos);

    const alloc = self.app.core_app.alloc;
    var targets: std.ArrayList(*Surface) = .empty;
    defer targets.deinit(alloc);
    var confirm = false;
    for (self.tabs.items, 0..) |tab, i| {
        const close = switch (mode) {
            .this => unreachable,
            .other => i != pos,
            .right => i > pos,
        };
        if (!close) continue;
        targets.append(alloc, tab.focused) catch return;
        if (!confirm) confirm = self.tabNeedsConfirm(i);
    }
    if (targets.items.len == 0) return;
    if (confirm and !dialogs.confirmClose(self.hwnd, .tab)) return;
    const was_active = self.activeSurface();
    const focus = self.shouldFocus(was_active);
    var saved_list: std.ArrayList(UndoHistory.SavedTab) = .empty;
    defer saved_list.deinit(alloc);

    for (targets.items) |s| {
        const i = self.tabIndex(s) orelse continue;
        if (self.tabs.items.len <= 1) {
            self.removeTab(i);
            break;
        }
        const orig_idx = i + saved_list.items.len;
        const tab = self.tabs.orderedRemove(i);
        self.tab_mru.remove(tab.id);
        if (i < self.active) {
            self.active -= 1;
        } else if (i == self.active) {
            self.active = @min(i, self.tabs.items.len - 1);
        }
        if (!self.is_quick_terminal and self.app.undo_history.enabled(self.app)) {
            saved_list.append(alloc, .{
                .tree = tab.tree,
                .focused = tab.focused,
                .title_override = tab.title_override,
                .index = orig_idx,
            }) catch self.destroyTab(tab);
        } else {
            self.destroyTab(tab);
        }
    }
    if (saved_list.items.len > 0) {
        if (saved_list.toOwnedSlice(alloc)) |slice| {
            if (!self.app.undo_history.recordCloseTabs(self, slice, was_active)) {
                for (slice) |*st| st.deinit(alloc);
                alloc.free(slice);
            }
        } else |_| {
            for (saved_list.items) |*st| st.deinit(alloc);
        }
    }
    if (self.hwnd != null and self.tabs.items.len > 0) {
        self.activate(@min(self.active, self.tabs.items.len - 1), null);
        if (focus) self.focusActive();
        self.layout();
        self.tab_bar.invalidate();
        self.refreshTitle();
    }
}

fn removeTab(self: *Window, index: usize) void {
    self.tab_bar.cancelRename(false);
    self.cancelDrag();
    if (self.tabs.items.len == 1) {
        if (!self.is_quick_terminal and self.app.canUndoCloseWindow()) {
            self.app.undo_history.recordCloseWindow(self);
        }
        if (self.tabs.pop()) |tab| {
            self.tab_mru.remove(tab.id);
            self.active = 0;
            self.split_view.clear();
            self.destroyTab(tab);
        }
        if (self.hwnd) |hwnd| _ = c.DestroyWindow(hwnd);
        return;
    }

    const was_active = self.activeSurface();
    const tab = self.tabs.orderedRemove(index);
    self.tab_mru.remove(tab.id);
    const remaining = self.tabs.items.len;

    if (index < self.active) {
        self.active -= 1;
    } else if (index == self.active) {
        const next_index = switch (self.app.config.@"window-close-tab-focus") {
            .right => @min(index, remaining - 1),
            .left => index -| 1,
        };
        self.activate(next_index, tab.focused);
    }

    var recorded = false;
    if (!self.is_quick_terminal and self.app.undo_history.enabled(self.app)) {
        const alloc = self.app.core_app.alloc;
        if (alloc.alloc(UndoHistory.SavedTab, 1)) |slice| {
            slice[0] = .{
                .tree = tab.tree,
                .focused = tab.focused,
                .title_override = tab.title_override,
                .index = index,
            };
            if (self.app.undo_history.recordCloseTabs(self, slice, was_active)) {
                recorded = true;
            } else {
                alloc.free(slice);
            }
        } else |_| {}
    }
    if (!recorded) self.destroyTab(tab);

    self.syncOverlaysOnTabChange();
    self.layout();
    self.tab_bar.invalidate();
    self.refreshTitle();
}

pub fn closeSurface(self: *Window, surface: *Surface) void {
    const index = self.tabIndex(surface) orelse return;
    const tab = &self.tabs.items[index];
    if (!tab.tree.isSplit()) return self.removeTab(index);

    const alloc = self.app.core_app.alloc;
    const handle = tab.tree.locate(surface) orelse return;
    const next: *Surface = if (tab.focused != surface) tab.focused else next: {
        const h = (tab.tree.goto(alloc, handle, .previous) catch null) orelse
            (tab.tree.goto(alloc, handle, .next) catch null) orelse
            break :next tab.focused;
        break :next tab.tree.nodes[h.idx()].leaf;
    };
    const tree = tab.tree.remove(alloc, handle) catch |err| {
        log.warn("error removing split err={}", .{err});
        return;
    };
    const focus = index == self.active and self.shouldFocus(surface);
    if (!self.is_quick_terminal) {
        self.app.undo_history.recordCloseSplit(self.app, &tab.tree, surface, next);
    }
    self.replaceTree(tab, tree);
    tab.focused = next;
    self.syncOverlaysOnTabChange();
    self.layout();
    if (focus) self.focusActive();
    self.tab_bar.invalidate();
    self.refreshTitle();
}

pub fn replaceTree(self: *Window, tab: *Tab, tree: SplitView.Tree) void {
    self.cancelDrag();
    tab.tree.deinit();
    tab.tree = tree;
}

fn retarget(self: *Window, tab: *Tab, surface: *Surface) void {
    tab.focused = surface;
    const zoomed = tab.tree.zoomed orelse return;
    const handle = tab.tree.locate(surface) orelse return;
    if (zoomed == handle) return;
    if (self.app.config.@"split-preserve-zoom".navigation) {
        tab.tree.zoom(handle);
    } else {
        tab.tree.zoomed = null;
    }
}

fn focusSplit(self: *Window, index: usize, surface: *Surface) void {
    const tab = &self.tabs.items[index];
    const focus = index == self.active and self.shouldFocus(tab.focused);
    self.retarget(tab, surface);
    self.syncOverlaysOnTabChange();
    self.layout();
    if (focus) self.focusActive();
    self.tab_bar.invalidate();
    self.refreshTitle();
}

pub fn newSplit(self: *Window, surface: *Surface, direction: apprt.action.SplitDirection) !void {
    const hwnd = self.hwnd orelse return;
    const alloc = self.app.core_app.alloc;
    const dir: SplitView.Direction = switch (direction) {
        .right => .right,
        .down => .down,
        .left => .left,
        .up => .up,
    };
    const index = self.tabIndex(surface) orelse return;
    const current = if (index == self.active) self.split_view.rectOf(surface) else null;
    const rect = SplitView.newRect(
        current orelse self.contentRect(self.tabs.items.len),
        dir,
        SplitView.gap(c.GetDpiForWindow(hwnd)),
    );
    const focus = index == self.active and self.shouldFocus(surface);

    const new = try Surface.create(self, rect, .split, surface.core());
    defer new.unref();
    var single = try SplitView.Tree.init(alloc, new);
    defer single.deinit();

    const i = self.tabIndex(surface) orelse return error.SurfaceNotFound;
    const tab = &self.tabs.items[i];
    const handle = tab.tree.locate(surface) orelse return error.SurfaceNotFound;
    const tree = try tab.tree.split(alloc, handle, dir, 0.5, &single);
    self.replaceTree(tab, tree);
    tab.focused = new;
    self.layout();
    if (focus) self.focusActive();
    self.tab_bar.invalidate();
    self.refreshTitle();
    log.debug("new split direction={t} nodes={}", .{ direction, tab.tree.nodes.len });
}

pub fn gotoSplit(self: *Window, surface: *Surface, to: apprt.action.GotoSplit) bool {
    const index = self.tabIndex(surface) orelse return false;
    const tab = &self.tabs.items[index];
    const from = tab.tree.locate(surface) orelse return false;
    const goto: SplitView.Tree.Goto = switch (to) {
        .previous => .previous_wrapped,
        .next => .next_wrapped,
        .up => .{ .spatial = .up },
        .down => .{ .spatial = .down },
        .left => .{ .spatial = .left },
        .right => .{ .spatial = .right },
    };
    const alloc = self.app.core_app.alloc;
    const target = (tab.tree.goto(alloc, from, goto) catch return false) orelse return false;
    if (target == from) return false;
    self.focusSplit(index, tab.tree.nodes[target.idx()].leaf);
    log.debug("goto split {t} from={} target={}", .{ to, from.idx(), target.idx() });
    return true;
}

pub fn resizeSplit(self: *Window, surface: *Surface, value: apprt.action.ResizeSplit) bool {
    if (value.amount == 0) return false;
    const index = self.tabIndex(surface) orelse return false;
    const tab = &self.tabs.items[index];
    if (!tab.tree.isSplit()) return false;
    const from = tab.tree.locate(surface) orelse return false;
    const content = self.contentRect(self.tabs.items.len);
    const width: f32 = @floatFromInt(content.right - content.left);
    const height: f32 = @floatFromInt(content.bottom - content.top);
    if (width <= 0 or height <= 0) return false;
    const amount = @as(f32, @floatFromInt(value.amount)) * surface.content_scale.x;
    const delta: f32 = switch (value.direction) {
        .right => amount / width,
        .left => -amount / width,
        .down => amount / height,
        .up => -amount / height,
    };
    const orientation: SplitView.Layout = switch (value.direction) {
        .left, .right => .horizontal,
        .up, .down => .vertical,
    };
    const tree = tab.tree.resize(
        self.app.core_app.alloc,
        from,
        orientation,
        @floatCast(std.math.clamp(delta, -1, 1)),
    ) catch return false;
    self.replaceTree(tab, tree);
    self.layout();
    return true;
}

pub fn equalizeSplits(self: *Window, surface: *Surface) bool {
    const index = self.tabIndex(surface) orelse return false;
    const tab = &self.tabs.items[index];
    if (!tab.tree.isSplit()) return false;
    const tree = tab.tree.equalize(self.app.core_app.alloc) catch return false;
    self.replaceTree(tab, tree);
    self.layout();
    return true;
}

pub fn toggleSplitZoom(self: *Window, surface: *Surface) bool {
    const index = self.tabIndex(surface) orelse return false;
    const tab = &self.tabs.items[index];
    if (!tab.tree.isSplit()) return false;
    if (tab.tree.zoomed != null) {
        tab.tree.zoomed = null;
    } else {
        tab.tree.zoom(tab.tree.locate(surface) orelse return false);
        tab.focused = surface;
    }
    self.layout();
    return true;
}

pub fn setTitleOverride(self: *Window, title: [:0]const u8) !void {
    const alloc = self.app.core_app.alloc;
    const copy: ?[:0]const u8 = if (title.len == 0) null else try alloc.dupeSentinel(u8, title, 0);
    if (self.title_override) |v| alloc.free(v);
    self.title_override = copy;
    self.refreshTitle();
}

pub fn tabHasBell(self: *const Window, index: usize) bool {
    if (index >= self.tabs.items.len) return false;
    var it = self.tabs.items[index].tree.iterator();
    while (it.next()) |entry| {
        if (entry.view.bell_ringing) return true;
    }
    return false;
}

pub fn anyBellRinging(self: *const Window) bool {
    if (self.bell_ringing) return true;
    for (0..self.tabs.items.len) |i| {
        if (self.tabHasBell(i)) return true;
    }
    return false;
}

pub fn surfaceBellChanged(self: *Window, surface: *Surface) void {
    _ = surface;
    self.updateBellBorder();
    self.tab_bar.invalidate();
    self.refreshTitle();
    if (self.hwnd) |hwnd| _ = c.InvalidateRect(hwnd, null, .FALSE);
}

pub fn anySecureInput(self: *const Window) bool {
    if (self.app.secure_input) return true;
    if (self.active >= self.tabs.items.len) return false;
    var it = self.tabs.items[self.active].tree.iterator();
    while (it.next()) |entry| {
        if (entry.view.secure_input) return true;
    }
    return false;
}

pub fn syncDisplayAffinity(self: *Window) void {
    const hwnd = self.hwnd orelse return;
    const desired: c.DWORD = if (self.anySecureInput()) c.WDA_EXCLUDEFROMCAPTURE else c.WDA_NONE;
    var current: c.DWORD = c.WDA_NONE;
    if (c.GetWindowDisplayAffinity(hwnd, &current).toBool() and current == desired) return;
    if (!c.SetWindowDisplayAffinity(hwnd, desired).toBool() and desired == c.WDA_EXCLUDEFROMCAPTURE) {
        _ = c.SetWindowDisplayAffinity(hwnd, c.WDA_MONITOR);
    }
}

fn refreshTitle(self: *Window) void {
    const hwnd = self.hwnd orelse return;
    const alloc = self.app.core_app.alloc;
    const base: []const u8 = self.title_override orelse
        if (self.active < self.tabs.items.len) self.tabTitle(self.active) else "Anitty";
    const show_bell = self.app.config.@"bell-features".title and self.anyBellRinging();
    const prefix: []const u8 = if (show_bell) "\u{1F514} " else "";
    const full = std.mem.concat(alloc, u8, &.{ prefix, base }) catch return;
    defer alloc.free(full);
    const wide = std.unicode.utf8ToUtf16LeAllocZ(alloc, full) catch return;
    defer alloc.free(wide);
    _ = c.SetWindowTextW(hwnd, wide);
}

fn effectiveChrome(self: *const Window, base: Chrome) Chrome {
    const s = self.activeSurface() orelse return base;
    if (s.dynamic_bg == null and s.dynamic_fg == null) return base;
    return Chrome.initWithDynamic(
        &self.app.config,
        self.app.color_scheme,
        self.app.window_theme_override,
        s.dynamic_bg,
        s.dynamic_fg,
    );
}

fn updateDwmColors(self: *Window, base: Chrome) void {
    const hwnd = self.hwnd orelse return;
    const eff = self.effectiveChrome(base);
    const dark: c.BOOL = if (eff.dark) .TRUE else .FALSE;
    _ = c.DwmSetWindowAttribute(hwnd, c.DWMWA_USE_IMMERSIVE_DARK_MODE, &dark, @sizeOf(c.BOOL));
    const caption = eff.caption orelse c.DWMWA_COLOR_DEFAULT;
    _ = c.DwmSetWindowAttribute(hwnd, c.DWMWA_CAPTION_COLOR, &caption, @sizeOf(c.COLORREF));
    const text = eff.text orelse c.DWMWA_COLOR_DEFAULT;
    _ = c.DwmSetWindowAttribute(hwnd, c.DWMWA_TEXT_COLOR, &text, @sizeOf(c.COLORREF));
}

pub fn applyChrome(self: *Window, chrome: Chrome) void {
    self.updateDwmColors(chrome);
    self.applyBackdrop();
    self.updateBellBorder();
    self.layout();
    self.tab_bar.invalidate();
    log.debug("window chrome dark={} caption={?x} text={?x}", .{ chrome.dark, chrome.caption, chrome.text });
}

pub fn effectiveOpacity(self: *const Window) f64 {
    if (self.opaque_override) return 1.0;
    return std.math.clamp(self.app.config.@"background-opacity", 0.0, 1.0);
}

pub fn toggleBackgroundOpacity(self: *Window) bool {
    if (self.app.config.@"background-opacity" >= 1.0) return false;
    self.opaque_override = !self.opaque_override;
    self.applyBackdrop();
    self.syncSurfaceOpacity();
    if (self.hwnd) |hwnd| _ = c.InvalidateRect(hwnd, null, .FALSE);
    return true;
}

pub fn syncSurfaceOpacity(self: *Window) void {
    const opacity = self.effectiveOpacity();
    for (self.tabs.items) |*tab| {
        var it = tab.tree.iterator();
        while (it.next()) |entry| {
            entry.view.syncOpacity(opacity);
        }
    }
}

pub fn applyBackdrop(self: *Window) void {
    const hwnd = self.hwnd orelse return;
    const opacity = self.effectiveOpacity();
    const transparent = opacity < 1.0;

    if (transparent) {
        const margins: c.MARGINS = .{ .cxLeftWidth = -1, .cxRightWidth = -1, .cyTopHeight = -1, .cyBottomHeight = -1 };
        _ = c.DwmExtendFrameIntoClientArea(hwnd, &margins);
        const backdrop: c.DWORD = if (self.app.config.@"background-blur" != .false)
            c.DWMSBT_TRANSIENTWINDOW
        else
            c.DWMSBT_NONE;
        _ = c.DwmSetWindowAttribute(hwnd, c.DWMWA_SYSTEMBACKDROP_TYPE, &backdrop, @sizeOf(c.DWORD));
    } else {
        const margins: c.MARGINS = .{};
        _ = c.DwmExtendFrameIntoClientArea(hwnd, &margins);
        const backdrop: c.DWORD = c.DWMSBT_NONE;
        _ = c.DwmSetWindowAttribute(hwnd, c.DWMWA_SYSTEMBACKDROP_TYPE, &backdrop, @sizeOf(c.DWORD));
    }

    for (self.tabs.items) |*tab| {
        var it = tab.tree.iterator();
        while (it.next()) |entry| {
            if (entry.view.hwnd) |child| Surface.applyBackdrop(child, transparent);
        }
    }
}

pub fn ringBell(self: *Window, surface: ?*Surface) void {
    const hwnd = self.hwnd orelse return;
    const features = self.app.config.@"bell-features";
    if (features.system) _ = c.MessageBeep(c.MB_OK);
    if (features.audio) {
        if (self.app.config.@"bell-audio-path") |bell_path| {
            const path, const required = switch (bell_path) {
                .optional => |p| .{ p, false },
                .required => |p| .{ p, true },
            };
            _ = self.app.bell_audio.ring(
                self.app.core_app.alloc,
                path,
                required,
                self.app.config.@"bell-audio-volume",
            );
        } else if (!features.system) {
            _ = c.MessageBeep(c.MB_OK);
        }
    }

    const win_active = c.GetForegroundWindow() == hwnd;
    if (surface) |s| {
        if (!win_active or !s.focused or features.border) {
            s.setBellRinging(true);
        }
    }
    if (win_active) {
        if (features.border) {
            self.bell_ringing = true;
            self.updateBellBorder();
            _ = c.InvalidateRect(hwnd, null, .FALSE);
        }
        return;
    }
    if (features.attention) {
        const info: c.FLASHWINFO = .{
            .hwnd = hwnd,
            .dwFlags = c.FLASHW_TRAY,
            .uCount = 3,
        };
        _ = c.FlashWindowEx(&info);
        log.debug("bell flashed taskbar", .{});
    }
    if ((features.title or features.border) and !self.bell_ringing) {
        self.bell_ringing = true;
        self.updateBellBorder();
        self.refreshTitle();
        _ = c.InvalidateRect(hwnd, null, .FALSE);
    }
}

fn clearBell(self: *Window) void {
    var changed = self.bell_ringing;
    self.bell_ringing = false;
    if (self.activeSurface()) |s| {
        if (s.bell_ringing) {
            s.bell_ringing = false;
            changed = true;
        }
    }
    if (!changed) return;
    self.updateBellBorder();
    self.tab_bar.invalidate();
    self.refreshTitle();
    if (self.hwnd) |hwnd| _ = c.InvalidateRect(hwnd, null, .FALSE);
}

fn bellAccentColor(self: *const Window) c.COLORREF {
    if (self.app.config.@"cursor-color") |tc| {
        switch (tc) {
            .color => |col| return Chrome.colorRef(col),
            else => {},
        }
    }
    return 0x0038A8FF;
}

fn updateBellBorder(self: *Window) void {
    const hwnd = self.hwnd orelse return;
    const active = self.app.config.@"bell-features".border and self.anyBellRinging();
    const border: c.COLORREF = if (active) self.bellAccentColor() else c.DWMWA_COLOR_DEFAULT;
    _ = c.DwmSetWindowAttribute(hwnd, c.DWMWA_BORDER_COLOR, &border, @sizeOf(c.COLORREF));
}

pub fn decorationsEnabled(self: *const Window) bool {
    return self.decorations_override orelse (self.app.config.@"window-decoration" != .none);
}

pub fn toggleWindowDecorations(self: *Window) bool {
    if (self.fullscreen_saved != null or self.is_quick_terminal) return false;
    self.decorations_override = !self.decorationsEnabled();
    self.applyDecorations();
    return true;
}

fn applyDecorations(self: *Window) void {
    const hwnd = self.hwnd orelse return;
    if (self.fullscreen_saved != null) return;
    const current: usize = @bitCast(c.GetWindowLongPtrW(hwnd, c.GWL_STYLE));
    const deco_bits: usize = c.WS_CAPTION | c.WS_THICKFRAME | c.WS_SYSMENU;
    const next = if (self.decorationsEnabled())
        (current | deco_bits) & ~@as(usize, c.WS_POPUP)
    else
        (current & ~deco_bits) | c.WS_POPUP;
    _ = c.SetWindowLongPtrW(hwnd, c.GWL_STYLE, @bitCast(next));
    _ = c.SetWindowPos(
        hwnd,
        null,
        0,
        0,
        0,
        0,
        c.SWP_NOMOVE | c.SWP_NOSIZE | c.SWP_NOZORDER | c.SWP_NOOWNERZORDER | c.SWP_FRAMECHANGED,
    );
}

pub fn toggleMaximize(self: *Window) void {
    const hwnd = self.hwnd orelse return;
    if (self.fullscreen_saved != null) return;
    _ = c.ShowWindow(hwnd, if (c.IsZoomed(hwnd).toBool()) c.SW_RESTORE else c.SW_MAXIMIZE);
}

pub fn toggleFullscreen(self: *Window) void {
    const hwnd = self.hwnd orelse return;
    if (self.fullscreen_saved) |saved| {
        self.fullscreen_saved = null;
        _ = c.SetWindowLongPtrW(hwnd, c.GWL_STYLE, saved.style);
        _ = c.SetWindowPlacement(hwnd, &saved.placement);
        _ = c.SetWindowPos(
            hwnd,
            null,
            0,
            0,
            0,
            0,
            c.SWP_NOMOVE | c.SWP_NOSIZE | c.SWP_NOZORDER | c.SWP_NOOWNERZORDER | c.SWP_FRAMECHANGED,
        );
        return;
    }

    var placement: c.WINDOWPLACEMENT = .{};
    if (!c.GetWindowPlacement(hwnd, &placement).toBool()) return;
    const monitor = c.MonitorFromWindow(hwnd, c.MONITOR_DEFAULTTONEAREST) orelse return;
    var info: c.MONITORINFO = .{};
    if (!c.GetMonitorInfoW(monitor, &info).toBool()) return;

    const current = c.GetWindowLongPtrW(hwnd, c.GWL_STYLE);
    self.fullscreen_saved = .{ .style = current, .placement = placement };
    const current_bits: usize = @bitCast(current);
    const new_bits = (current_bits & ~@as(usize, c.WS_OVERLAPPEDWINDOW)) | c.WS_POPUP;
    _ = c.SetWindowLongPtrW(hwnd, c.GWL_STYLE, @bitCast(new_bits));
    const r = info.rcMonitor;
    _ = c.SetWindowPos(
        hwnd,
        null,
        r.left,
        r.top,
        r.right - r.left,
        r.bottom - r.top,
        c.SWP_NOZORDER | c.SWP_NOOWNERZORDER | c.SWP_FRAMECHANGED,
    );
}

pub fn setSizeLimit(self: *Window, limit: apprt.action.SizeLimit) void {
    self.size_limit = limit;
}

pub fn setInitialSize(self: *Window, width: u32, height: u32) void {
    self.default_size = .{ .width = width, .height = height };
    const hwnd = self.hwnd orelse return;
    if (c.IsWindowVisible(hwnd).toBool()) return;
    const size = if (self.activeSurface()) |surface|
        self.configuredOuterSize(hwnd, surface)
    else blk: {
        const scale = @as(f32, @floatFromInt(c.GetDpiForWindow(hwnd))) / 96.0;
        const client_w: u32 = @intFromFloat(@ceil(@as(f32, @floatFromInt(width)) * scale));
        const client_h: u32 = @intFromFloat(@ceil(@as(f32, @floatFromInt(height)) * scale));
        const bar = self.tabBarSize();
        break :blk outerSize(
            hwnd,
            client_w + @as(u32, @intCast(bar.x)),
            client_h + @as(u32, @intCast(bar.y)),
        );
    };
    _ = c.SetWindowPos(
        hwnd,
        null,
        0,
        0,
        size.x,
        size.y,
        c.SWP_NOMOVE | c.SWP_NOZORDER | c.SWP_NOACTIVATE,
    );
}

fn configuredOuterSize(self: *const Window, hwnd: c.HWND, surface: *const Surface) c.POINT {
    const config = &self.app.config;
    const bar = self.tabBarSize();
    const bar_w: u32 = @intCast(bar.x);
    const bar_h: u32 = @intCast(bar.y);
    var size = self.defaultGridOuterSize(hwnd, surface, bar_w, bar_h);
    if (self.default_size) |def| {
        const scale = @as(f32, @floatFromInt(c.GetDpiForWindow(hwnd))) / 96.0;
        if (config.@"window-width" > 0) {
            const client_w: u32 = @as(u32, @intFromFloat(@ceil(@as(f32, @floatFromInt(def.width)) * scale)));
            size.x = outerSize(hwnd, client_w + bar_w, 1).x;
        }
        if (config.@"window-height" > 0) {
            const client_h: u32 = @as(u32, @intFromFloat(@ceil(@as(f32, @floatFromInt(def.height)) * scale))) + bar_h;
            size.y = outerSize(hwnd, 1, client_h).y;
        }
    }
    return size;
}

pub fn resetWindowSize(self: *Window) bool {
    const hwnd = self.hwnd orelse return false;
    if (self.fullscreen_saved != null or self.is_quick_terminal or c.IsZoomed(hwnd).toBool()) return false;
    const surface = self.activeSurface() orelse return false;
    const size = self.configuredOuterSize(hwnd, surface);

    var r: c.RECT = .{ .right = size.x, .bottom = size.y };
    clampToMonitorWorkArea(c.MonitorFromWindow(hwnd, c.MONITOR_DEFAULTTONEAREST), &r);
    _ = c.SetWindowPos(hwnd, null, 0, 0, r.right - r.left, r.bottom - r.top, c.SWP_NOMOVE | c.SWP_NOZORDER | c.SWP_NOACTIVATE);
    return true;
}

pub fn resizeSurface(self: *Window, surface: *Surface, req: apprt.action.ResizeWindow) bool {
    const hwnd = self.hwnd orelse return false;
    if (self.fullscreen_saved != null or self.is_quick_terminal or c.IsZoomed(hwnd).toBool()) return false;
    if (self.tabs.items.len != 1 or self.tabs.items[0].tree.isSplit()) return false;
    if (self.tabs.items[0].focused != surface) return false;

    var client: c.RECT = .{};
    _ = c.GetClientRect(hwnd, &client);
    const bar = self.tabBarSize();
    const bar_w: u32 = @intCast(bar.x);
    const bar_h: u32 = @intCast(bar.y);
    const cur_w: u32 = @intCast(@max(1, client.right - client.left));
    const cur_h: u32 = @intCast(@max(1, client.bottom - client.top));

    const target_w: u32 = if (req.width > 0)
        @as(u32, @intFromFloat(@ceil(@as(f32, @floatFromInt(req.width)) * surface.content_scale.x))) + bar_w
    else
        cur_w;
    const target_h: u32 = if (req.height > 0)
        @as(u32, @intFromFloat(@ceil(@as(f32, @floatFromInt(req.height)) * surface.content_scale.y))) + bar_h
    else
        cur_h;

    const size = outerSize(hwnd, target_w, target_h);
    var r: c.RECT = .{ .right = size.x, .bottom = size.y };
    clampToMonitorWorkArea(c.MonitorFromWindow(hwnd, c.MONITOR_DEFAULTTONEAREST), &r);
    _ = c.SetWindowPos(hwnd, null, 0, 0, r.right - r.left, r.bottom - r.top, c.SWP_NOMOVE | c.SWP_NOZORDER | c.SWP_NOACTIVATE);
    return true;
}

fn defaultGridOuterSize(
    self: *const Window,
    hwnd: c.HWND,
    surface: *const Surface,
    bar_w: u32,
    bar_h: u32,
) c.POINT {
    const config = &self.app.config;
    const cell = surface.core_surface.size.cell;
    const px_per_pt_x = surface.content_scale.x * 96.0 / 72.0;
    const px_per_pt_y = surface.content_scale.y * 96.0 / 72.0;
    const pad_x = config.@"window-padding-x";
    const pad_y = config.@"window-padding-y";
    const pad_w: u32 = @intFromFloat(@floor(@as(f32, @floatFromInt(pad_x.top_left)) * px_per_pt_x) +
        @floor(@as(f32, @floatFromInt(pad_x.bottom_right)) * px_per_pt_x));
    const pad_h: u32 = @intFromFloat(@floor(@as(f32, @floatFromInt(pad_y.top_left)) * px_per_pt_y) +
        @floor(@as(f32, @floatFromInt(pad_y.bottom_right)) * px_per_pt_y));
    return outerSize(hwnd, default_columns * cell.width + pad_w + bar_w, default_rows * cell.height + pad_h + bar_h);
}

fn place(self: *Window, prev: ?*Window) void {
    const hwnd = self.hwnd orelse return;
    const surface = self.activeSurface() orelse return;
    const dpi = c.GetDpiForWindow(hwnd);

    var rect: c.RECT = .{};
    _ = c.GetWindowRect(hwnd, &rect);
    const size = self.configuredOuterSize(hwnd, surface);
    const w = size.x;
    const h = size.y;

    const anchor = if (prev) |p| p.hwnd orelse hwnd else hwnd;
    const monitor = c.MonitorFromWindow(anchor, c.MONITOR_DEFAULTTONEAREST) orelse return;
    var info: c.MONITORINFO = .{};
    if (!c.GetMonitorInfoW(monitor, &info).toBool()) return;
    const work = info.rcWork;

    var x = rect.left;
    var y = rect.top;
    if (prev) |p| if (p.hwnd) |prev_hwnd| {
        var prev_rect: c.RECT = .{};
        if (c.GetWindowRect(prev_hwnd, &prev_rect).toBool()) {
            const step = c.scaleDpi(cascade_step, dpi);
            x = prev_rect.left + step;
            y = prev_rect.top + step;
            if (x + @min(w, work.right - work.left) > work.right) x = work.left;
            if (y + @min(h, work.bottom - work.top) > work.bottom) y = work.top;
        }
    };
    var target: c.RECT = .{ .left = x, .top = y, .right = x + w, .bottom = y + h };
    clampToMonitorWorkArea(monitor, &target);

    _ = c.SetWindowPos(hwnd, null, target.left, target.top, target.right - target.left, target.bottom - target.top, c.SWP_NOZORDER | c.SWP_NOACTIVATE);
}

fn clampToMonitorWorkArea(monitor: ?c.HMONITOR, rect: *c.RECT) void {
    const mon = monitor orelse return;
    var info: c.MONITORINFO = .{};
    if (!c.GetMonitorInfoW(mon, &info).toBool()) return;
    const work = info.rcWork;
    const w = @min(rect.right - rect.left, work.right - work.left);
    const h = @min(rect.bottom - rect.top, work.bottom - work.top);
    const x = @max(work.left, @min(rect.left, work.right - w));
    const y = @max(work.top, @min(rect.top, work.bottom - h));
    rect.* = .{ .left = x, .top = y, .right = x + w, .bottom = y + h };
}

fn outerSize(hwnd: c.HWND, width: u32, height: u32) c.POINT {
    var rect: c.RECT = .{
        .right = @intCast(@min(width, std.math.maxInt(i32))),
        .bottom = @intCast(@min(height, std.math.maxInt(i32))),
    };
    const cur_style: c.DWORD = @truncate(@as(usize, @bitCast(c.GetWindowLongPtrW(hwnd, c.GWL_STYLE))));
    const cur_ex: c.DWORD = @truncate(@as(usize, @bitCast(c.GetWindowLongPtrW(hwnd, c.GWL_EXSTYLE))));
    _ = c.AdjustWindowRectExForDpi(&rect, if (cur_style != 0) cur_style else style, .FALSE, cur_ex, c.GetDpiForWindow(hwnd));
    return .{ .x = rect.right - rect.left, .y = rect.bottom - rect.top };
}

fn snapSizingRect(self: *const Window, edge: c.WPARAM, rect: *c.RECT) void {
    const hwnd = self.hwnd orelse return;
    if (!self.app.config.@"window-step-resize" or self.fullscreen_saved != null) return;
    if (self.active >= self.tabs.items.len or self.tabs.items[self.active].tree.isSplit()) return;
    const surface = self.activeSurface() orelse return;
    const cell_w: i32 = @intCast(if (surface.cell_size.width > 0) surface.cell_size.width else surface.core_surface.size.cell.width);
    const cell_h: i32 = @intCast(if (surface.cell_size.height > 0) surface.cell_size.height else surface.core_surface.size.cell.height);
    if (cell_w <= 0 or cell_h <= 0) return;

    const frame = outerSize(hwnd, 0, 0);
    const pad = surface.core_surface.size.padding;
    const bar = self.tabBarSize();
    const base_w: i32 = frame.x + bar.x + @as(i32, @intCast(pad.left + pad.right));
    const base_h: i32 = frame.y + bar.y + @as(i32, @intCast(pad.top + pad.bottom));

    const cur_w = rect.right - rect.left;
    const cur_h = rect.bottom - rect.top;
    const cols = @max(1, @divTrunc(cur_w - base_w + @divTrunc(cell_w, 2), cell_w));
    const rows = @max(1, @divTrunc(cur_h - base_h + @divTrunc(cell_h, 2), cell_h));
    const snapped_w = base_w + cols * cell_w;
    const snapped_h = base_h + rows * cell_h;

    switch (edge) {
        c.WMSZ_LEFT, c.WMSZ_TOPLEFT, c.WMSZ_BOTTOMLEFT => rect.left = rect.right - snapped_w,
        c.WMSZ_RIGHT, c.WMSZ_TOPRIGHT, c.WMSZ_BOTTOMRIGHT => rect.right = rect.left + snapped_w,
        else => {},
    }
    switch (edge) {
        c.WMSZ_TOP, c.WMSZ_TOPLEFT, c.WMSZ_TOPRIGHT => rect.top = rect.bottom - snapped_h,
        c.WMSZ_BOTTOM, c.WMSZ_BOTTOMLEFT, c.WMSZ_BOTTOMRIGHT => rect.bottom = rect.top + snapped_h,
        else => {},
    }
}

fn tabBarSize(self: *const Window) c.POINT {
    const insets = self.tabBarInsets(@max(1, self.tabs.items.len));
    return .{
        .x = insets.left + insets.right,
        .y = insets.top,
    };
}

fn layout(self: *Window) void {
    const hwnd = self.hwnd orelse return;
    var client: c.RECT = .{};
    _ = c.GetClientRect(hwnd, &client);
    const content = self.contentRect(self.tabs.items.len);
    const insets = self.tabBarInsets(self.tabs.items.len);
    const w = client.right - client.left;
    const h = client.bottom - client.top;
    if (self.tab_bar.hwnd) |bar| {
        const want_rect: ?c.RECT = if (insets.top > 0)
            .{ .left = 0, .top = 0, .right = w, .bottom = insets.top }
        else if (insets.left > 0)
            .{ .left = 0, .top = 0, .right = insets.left, .bottom = h }
        else if (insets.right > 0)
            .{ .left = w - insets.right, .top = 0, .right = w, .bottom = h }
        else
            null;

        if (want_rect) |r| {
            const need_move = !self.tab_bar_shown or !c.rectEql(self.tab_bar_rect, r);
            if (need_move) {
                var flags: c.UINT = c.SWP_NOZORDER | c.SWP_NOACTIVATE;
                if (!self.tab_bar_shown) flags |= c.SWP_SHOWWINDOW;
                _ = c.SetWindowPos(bar, null, r.left, r.top, r.right - r.left, r.bottom - r.top, flags);
                self.tab_bar_rect = r;
                self.tab_bar_shown = true;
            }
        } else if (self.tab_bar_shown or c.IsWindowVisible(bar).toBool()) {
            _ = c.ShowWindow(bar, c.SW_HIDE);
            self.tab_bar_shown = false;
            self.tab_bar_rect = .{};
        }
    }
    self.layoutSplits(content);
    if (self.tab_overview.visible) self.tab_overview.layout();
    if (self.command_palette.visible) self.command_palette.layout();
}

fn layoutSplits(self: *Window, content: c.RECT) void {
    const hwnd = self.hwnd orelse return;
    const alloc = self.app.core_app.alloc;
    const minimized = c.IsIconic(hwnd).toBool();
    const gap = SplitView.gap(c.GetDpiForWindow(hwnd));
    const had_dividers = self.split_view.dividers.items.len > 0;

    var count: usize = 0;
    for (self.tabs.items, 0..) |*tab, i| {
        if (i == self.active or tab.needs_hide) count += tab.tree.nodes.len;
    }
    var changed: std.ArrayList(*Surface) = .empty;
    defer changed.deinit(alloc);

    var pos: SplitView.Positioner = .begin(count);
    for (self.tabs.items, 0..) |*tab, i| {
        if (i != self.active and tab.needs_hide) {
            self.hideTab(tab, &pos, &changed);
            tab.needs_hide = false;
        }
    }
    if (self.active < self.tabs.items.len) {
        self.placeTab(&self.tabs.items[self.active], true, content, gap, minimized, &pos, &changed);
        self.tabs.items[self.active].needs_hide = true;
    } else {
        self.split_view.clear();
    }
    pos.end();

    const win_visible = c.IsWindowVisible(hwnd).toBool() and !minimized and !self.isPowerSuspended();
    for (changed.items) |surface| {
        const shown = if (surface.hwnd) |h| isShown(h) else false;
        surface.setVisible(shown and win_visible);
    }
    if (had_dividers or self.split_view.dividers.items.len > 0 or self.tabs.items.len == 0) {
        _ = c.InvalidateRect(hwnd, &content, .FALSE);
    }
}

fn hideTab(
    self: *Window,
    tab: *Tab,
    pos: *SplitView.Positioner,
    changed: *std.ArrayList(*Surface),
) void {
    const alloc = self.app.core_app.alloc;
    var it = tab.tree.iterator();
    while (it.next()) |entry| {
        const surface = entry.view;
        surface.overlay.setUnfocusedSplit(false);
        const child = surface.hwnd orelse continue;
        if (isShown(child)) {
            pos.move(
                child,
                .{ .left = 0, .top = 0, .right = 0, .bottom = 0 },
                c.SWP_NOZORDER | c.SWP_NOACTIVATE | c.SWP_NOMOVE | c.SWP_NOSIZE | c.SWP_HIDEWINDOW,
            );
            changed.append(alloc, surface) catch {};
        }
    }
}

fn placeTab(
    self: *Window,
    tab: *Tab,
    active: bool,
    content: c.RECT,
    gap: i32,
    minimized: bool,
    pos: *SplitView.Positioner,
    changed: *std.ArrayList(*Surface),
) void {
    const alloc = self.app.core_app.alloc;
    self.split_view.compute(alloc, &tab.tree, content, gap) catch |err| {
        log.warn("error computing split layout err={}", .{err});
        self.split_view.clear();
    };
    const is_split = tab.tree.isSplit() and tab.tree.zoomed == null;
    var it = tab.tree.iterator();
    while (it.next()) |entry| {
        const surface = entry.view;
        const child = surface.hwnd orelse continue;
        const rect = self.split_view.rectOf(surface);
        const show = active and rect != null;
        surface.overlay.setUnfocusedSplit(show and is_split and tab.focused != surface);
        var flags: c.UINT = c.SWP_NOZORDER | c.SWP_NOACTIVATE;
        if (rect == null or minimized) flags |= c.SWP_NOMOVE | c.SWP_NOSIZE;
        if (show != isShown(child)) {
            flags |= if (show) c.SWP_SHOWWINDOW else c.SWP_HIDEWINDOW;
            changed.append(alloc, surface) catch {};
        }
        pos.move(child, rect orelse content, flags);
    }
}

fn syncPresent(self: *Window) void {
    if (self.active >= self.tabs.items.len) return;
    var it = self.tabs.items[self.active].tree.iterator();
    while (it.next()) |entry| {
        if (!entry.view.waitPresented(present_timeout_ms)) {
            log.debug("resize present timed out", .{});
            break;
        }
    }
}

const present_timeout_ms = 8;

fn isShown(hwnd: c.HWND) bool {
    const bits: usize = @bitCast(c.GetWindowLongPtrW(hwnd, c.GWL_STYLE));
    return bits & c.WS_VISIBLE != 0;
}

fn isPowerSuspended(self: *const Window) bool {
    return self.suspended or self.display_off;
}

fn setTabVisible(self: *Window, visible: bool) void {
    if (self.active >= self.tabs.items.len) return;
    const eff = visible and !self.isPowerSuspended();
    var it = self.tabs.items[self.active].tree.iterator();
    while (it.next()) |entry| {
        const child = entry.view.hwnd orelse continue;
        if (isShown(child)) entry.view.setVisible(eff);
    }
}

pub fn cancelDrag(self: *Window) void {
    if (self.drag == null) return;
    self.drag = null;
    if (self.hwnd) |hwnd| {
        if (c.GetCapture() == hwnd) _ = c.ReleaseCapture();
    }
}

fn dragTo(self: *Window, pt: c.POINT) void {
    const handle = self.drag orelse return;
    const hwnd = self.hwnd orelse return;
    if (self.active >= self.tabs.items.len) return self.cancelDrag();
    const divider = self.split_view.find(handle) orelse return self.cancelDrag();
    const tab = &self.tabs.items[self.active];
    const ratio = SplitView.ratioAt(divider, pt, SplitView.gap(c.GetDpiForWindow(hwnd)));
    if (tab.tree.nodes[handle.idx()].split.ratio == ratio) return;
    tab.tree.resizeInPlace(handle, ratio);
    self.layout();
}

fn dividerCursor(self: *Window) ?c.HCURSOR {
    const orientation: SplitView.Layout = if (self.drag) |handle| orientation: {
        const divider = self.split_view.find(handle) orelse return null;
        break :orientation divider.layout;
    } else orientation: {
        const hwnd = self.hwnd orelse return null;
        var pt: c.POINT = .{};
        if (!c.GetCursorPos(&pt).toBool()) return null;
        _ = c.ScreenToClient(hwnd, &pt);
        const divider = self.split_view.hit(pt) orelse return null;
        break :orientation divider.layout;
    };
    return c.LoadCursorW(null, switch (orientation) {
        .horizontal => c.IDC_SIZEWE,
        .vertical => c.IDC_SIZENS,
    });
}

fn paint(self: *Window, hdc: c.HDC, dirty: c.RECT) void {
    const hwnd = self.hwnd orelse return;
    const config = &self.app.config;
    const pal = self.palette();
    const bg: c.COLORREF = if (self.effectiveOpacity() < 1.0) 0x00000000 else pal.active;
    const line = if (config.@"split-divider-color") |color|
        Chrome.colorRef(color)
    else
        pal.separator;
    self.split_view.paint(hdc, dirty, c.GetDpiForWindow(hwnd), bg, line);
}

fn handleClose(self: *Window) void {
    for (0..self.tabs.items.len) |i| {
        if (!self.tabNeedsConfirm(i)) continue;
        if (!dialogs.confirmClose(self.hwnd, .window)) return;
        break;
    }
    if (!self.is_quick_terminal and self.app.canUndoCloseWindow()) {
        self.app.undo_history.recordCloseWindow(self);
    }
    if (self.hwnd) |hwnd| _ = c.DestroyWindow(hwnd);
}

pub fn confirmClose(hwnd: ?c.HWND) bool {
    return dialogs.confirmClose(hwnd, .surface);
}

pub fn wndProc(
    hwnd: c.HWND,
    msg: c.UINT,
    wparam: c.WPARAM,
    lparam: c.LPARAM,
) callconv(.winapi) c.LRESULT {
    if (msg == c.WM_NCCREATE) {
        const self = c.initUserData(Window, hwnd, lparam);
        self.hwnd = hwnd;
        return c.DefWindowProcW(hwnd, msg, wparam, lparam);
    }

    const self = c.userData(Window, hwnd) orelse return c.DefWindowProcW(hwnd, msg, wparam, lparam);

    switch (msg) {
        c.WM_SIZE => {
            const minimized = wparam == c.SIZE_MINIMIZED;
            self.setTabVisible(!minimized);
            if (!minimized) {
                self.layout();
                if (c.IsWindowVisible(hwnd).toBool()) self.syncPresent();
            }
            return 0;
        },

        c.WM_ENTERSIZEMOVE => self.sizing = true,
        c.WM_EXITSIZEMOVE => self.sizing = false,

        c.WM_SIZING => {
            const rect: *c.RECT = @ptrFromInt(@as(usize, @bitCast(lparam)));
            self.snapSizingRect(wparam, rect);
            return 1;
        },

        c.WM_GETMINMAXINFO => {
            const info: *c.MINMAXINFO = @ptrFromInt(@as(usize, @bitCast(lparam)));
            if (self.fullscreen_saved != null) return 0;
            const limit = self.size_limit;
            if (limit.min_width > 0 or limit.min_height > 0) {
                info.ptMinTrackSize = outerSize(hwnd, limit.min_width, limit.min_height);
            }
            if (limit.max_width > 0 and limit.max_height > 0) {
                info.ptMaxTrackSize = outerSize(hwnd, limit.max_width, limit.max_height);
            }
            return 0;
        },

        c.WM_DPICHANGED => {
            const dpi = c.loword(@bitCast(wparam));
            for (self.tabs.items) |*tab| {
                var it = tab.tree.iterator();
                while (it.next()) |entry| entry.view.dpiChanged(dpi);
            }
            const rect: *const c.RECT = @ptrFromInt(@as(usize, @bitCast(lparam)));
            _ = c.SetWindowPos(
                hwnd,
                null,
                rect.left,
                rect.top,
                rect.right - rect.left,
                rect.bottom - rect.top,
                c.SWP_NOZORDER | c.SWP_NOACTIVATE,
            );
            self.layout();
            self.tab_bar.invalidate();
            self.tab_overview.updateFont();
            self.command_palette.updateFont();
            return 0;
        },

        c.WM_GETOBJECT => {
            if (lparam == c.OBJID_CLIENT) return 0;
            return c.DefWindowProcW(hwnd, msg, wparam, lparam);
        },

        c.WM_SETFOCUS => {
            if (self.activeSurface()) |surface| {
                if (surface.hwnd) |child| _ = c.SetFocus(child);
            }
            return 0;
        },

        c.WM_ACTIVATE => {
            const active = c.loword(@bitCast(wparam)) != c.WA_INACTIVE;
            const minimized = c.hiword(@bitCast(wparam)) != 0;
            if (active) {
                if (!self.is_quick_terminal) self.app.windowActivated(self);
            } else if (self.is_quick_terminal and self.app.config.@"quick-terminal-autohide") {
                self.app.quick_terminal.hide(self.app);
            }
            if (active and !minimized) {
                self.clearBell();
                if (self.activeSurface()) |surface| {
                    if (surface.hwnd) |child| {
                        _ = c.SetFocus(child);
                        return 0;
                    }
                }
            }
        },

        c.WM_SHOWWINDOW => {
            self.setTabVisible(wparam != 0);
        },

        c.WM_CLOSE => {
            self.handleClose();
            return 0;
        },

        c.WM_QUERYENDSESSION => return 1,

        c.WM_ENDSESSION => {
            if (wparam != 0) SessionState.save(self.app, true);
            return 0;
        },

        c.WM_PAINT => {
            var ps: c.PAINTSTRUCT = .{};
            const hdc = c.BeginPaint(hwnd, &ps) orelse return 0;
            self.paint(hdc, ps.rcPaint);
            _ = c.EndPaint(hwnd, &ps);
            return 0;
        },

        c.WM_SETCURSOR => if (wparam == @intFromPtr(hwnd) and c.loword(lparam) == c.HTCLIENT) {
            if (self.dividerCursor()) |cursor| {
                _ = c.SetCursor(cursor);
                return 1;
            }
        },

        c.WM_LBUTTONDOWN => if (self.split_view.hit(c.pointFromLparam(lparam))) |divider| {
            self.drag = divider.handle;
            _ = c.SetCapture(hwnd);
            return 0;
        },

        c.WM_MOUSEMOVE => if (self.drag != null) {
            self.dragTo(c.pointFromLparam(lparam));
            return 0;
        },

        c.WM_LBUTTONUP => if (self.drag != null) {
            self.dragTo(c.pointFromLparam(lparam));
            self.cancelDrag();
            return 0;
        },

        c.WM_CAPTURECHANGED => if (lparam != @as(c.LPARAM, @bitCast(@intFromPtr(hwnd)))) {
            self.drag = null;
        },

        c.WM_DISPLAYCHANGE => {
            if (self.is_quick_terminal) {
                self.app.quick_terminal.relayout(&self.app.config);
            }
            return 0;
        },

        c.WM_SETTINGCHANGE => {
            if (wparam == c.SPI_SETWORKAREA and self.is_quick_terminal) {
                self.app.quick_terminal.relayout(&self.app.config);
            }
            if (lparam != 0) {
                const name: [*:0]const u16 = @ptrFromInt(@as(usize, @bitCast(lparam)));
                if (std.mem.eql(u16, std.mem.span(name), L("ImmersiveColorSet"))) {
                    self.app.systemColorSchemeChanged();
                }
            }
        },

        c.WM_POWERBROADCAST => {
            switch (wparam) {
                c.PBT_APMSUSPEND => {
                    self.suspended = true;
                    self.setTabVisible(false);
                },
                c.PBT_APMRESUMEAUTOMATIC, c.PBT_APMRESUMESUSPEND => {
                    self.suspended = false;
                    const visible = c.IsWindowVisible(hwnd).toBool() and !c.IsIconic(hwnd).toBool();
                    self.setTabVisible(visible);
                    if (visible and !self.isPowerSuspended()) {
                        self.layout();
                    }
                },
                c.PBT_POWERSETTINGCHANGE => if (lparam != 0) {
                    const setting: *const c.POWERBROADCAST_SETTING = @ptrFromInt(@as(usize, @bitCast(lparam)));
                    if (std.mem.eql(
                        u8,
                        std.mem.asBytes(&setting.PowerSetting),
                        std.mem.asBytes(&c.GUID_CONSOLE_DISPLAY_STATE),
                    ) and setting.DataLength >= 1) {
                        self.display_off = setting.Data[0] == 0;
                        const visible = c.IsWindowVisible(hwnd).toBool() and !c.IsIconic(hwnd).toBool();
                        self.setTabVisible(visible);
                        if (visible and !self.isPowerSuspended()) {
                            self.layout();
                        }
                    }
                },
                else => {},
            }
            return 1;
        },

        c.WM_DESTROY => {
            if (self.power_notify) |pn| {
                self.power_notify = null;
                _ = c.UnregisterPowerSettingNotification(pn);
            }
            self.destroyTabs();
            return 0;
        },

        c.WM_NCDESTROY => {
            _ = c.SetWindowLongPtrW(hwnd, c.GWLP_USERDATA, 0);
            self.hwnd = null;
            const app = self.app;
            self.command_palette.deinit(app.core_app.alloc);
            self.tab_overview.deinit(app.core_app.alloc);
            if (self.title_override) |v| app.core_app.alloc.free(v);
            self.tabs.deinit(app.core_app.alloc);
            self.tab_mru.deinit(app.core_app.alloc);
            self.split_view.deinit(app.core_app.alloc);
            app.quick_terminal.onWindowDestroyed(app, self);
            app.removeWindow(self);
            app.core_app.alloc.destroy(self);
            log.debug("window destroyed", .{});
            return 0;
        },

        else => {},
    }

    return c.DefWindowProcW(hwnd, msg, wparam, lparam);
}
