const App = @This();

const std = @import("std");
const Allocator = std.mem.Allocator;
const apprt = @import("../../apprt.zig");
const configpkg = @import("../../config.zig");
const Config = configpkg.Config;
const CoreApp = @import("../../App.zig");
const c = @import("c.zig");
const Window = @import("Window.zig");
const Surface = @import("Surface.zig");
const TabBar = @import("TabBar.zig");
const SearchOverlay = @import("SearchOverlay.zig");
const SurfaceOverlay = @import("SurfaceOverlay.zig");
const CommandPalette = @import("CommandPalette.zig");
const TabOverview = @import("TabOverview.zig");
const QuickTerminal = @import("QuickTerminal.zig");
const InspectorWindow = @import("InspectorWindow.zig");
const UndoHistory = @import("UndoHistory.zig");
const SessionState = @import("SessionState.zig");
const updater = @import("updater.zig");
const hotkeyspkg = @import("hotkeys.zig");
const jumplist = @import("jumplist.zig");
const taskbarpkg = @import("taskbar.zig");
const dialogs = @import("dialogs.zig");
const ipcpkg = @import("ipc.zig");
const UntrustedUrl = @import("UntrustedUrl.zig");
const BellAudio = @import("BellAudio.zig");
const font = @import("../../font/main.zig");
const internal_os = @import("../../os/main.zig");
const i18n = internal_os.i18n;

const log = std.log.scoped(.win32);

const L = std.unicode.utf8ToUtf16LeStringLiteral;
pub const aumid = L(@import("../../build_config.zig").bundle_id);
pub const message_class_name = L("AnittyMessage");
pub const window_class_name = L("AnittyWindow");
pub const surface_class_name = L("AnittySurface");
pub const tab_bar_class_name = L("AnittyTabBar");

const WM_GHOSTTY_TICK = c.WM_APP + 1;
const WM_GHOSTTY_COLOR_SCHEME = c.WM_APP + 2;
const WM_GHOSTTY_CONFIG_ERRORS = c.WM_APP + 3;
const WM_GHOSTTY_CONFIRM_QUIT = c.WM_APP + 4;
const WM_GHOSTTY_CLOSE_ALL = c.WM_APP + 5;
const WM_GHOSTTY_OPEN_URL = c.WM_APP + 8;
const WM_GHOSTTY_SYNC_JUMPLIST = c.WM_APP + 9;
const quit_timer_id: c.UINT_PTR = 1;

const OpenUrlRequest = struct {
    kind: apprt.action.OpenUrl.Kind,
    url: []u8,

    fn create(alloc: Allocator, value: apprt.action.OpenUrl) !*OpenUrlRequest {
        const url = try alloc.dupe(u8, value.url);
        errdefer alloc.free(url);
        const req = try alloc.create(OpenUrlRequest);
        req.* = .{ .kind = value.kind, .url = url };
        return req;
    }

    fn destroy(self: *OpenUrlRequest, alloc: Allocator) void {
        alloc.free(self.url);
        alloc.destroy(self);
    }
};

core_app: *CoreApp,
config: Config,
instance: ?c.HINSTANCE,
msg_hwnd: ?c.HWND = null,
windows: std.ArrayList(*Window) = .empty,
last_active: ?*Window = null,
tick_pending: std.atomic.Value(bool) = .init(false),
quit_timer_active: bool = false,
quitting: bool = false,
color_scheme: apprt.ColorScheme = .light,
window_theme_override: ?apprt.action.WindowTheme = null,
last_vertical_tabs_location: Config.WindowsTabsLocation = .left,
vertical_tabs_auto_shown_bar: bool = false,
chrome: Window.Chrome = .{},
com_initialized: bool = false,
taskbar: taskbarpkg.State = .{},
ipc: ipcpkg.Server = .{},
hotkeys: hotkeyspkg.State = .{},
quick_terminal: QuickTerminal = .{},
undo_history: UndoHistory = .{},
selection_clipboard: ?[:0]u8 = null,
secure_input: bool = false,
bell_audio: BellAudio = .{},

pub fn init(
    self: *App,
    core_app: *CoreApp,
    opts: struct {},
) !void {
    _ = opts;
    // Start warming the Windows font index immediately so disk/FreeType
    // indexing overlaps with config loading, COM/IPC setup, WGL/Mesa init,
    // and window creation instead of running after the first window blocks on it.
    font.discovery.Windows.prewarm();

    const alloc = core_app.alloc;
    var config = Config.load(alloc) catch |err| err: {
        var def: Config = try .default(alloc);
        errdefer def.deinit();
        try def.finalize();
        try def.addDiagnosticFmt(
            "error loading user configuration: {}",
            .{err},
        );
        break :err def;
    };
    errdefer config.deinit();

    const instance = c.GetModuleHandleW(null);
    self.* = .{
        .core_app = core_app,
        .config = config,
        .instance = instance,
        .last_vertical_tabs_location = if (config.@"windows-tabs-location" == .right) .right else .left,
    };

    self.com_initialized = c.OleInitialize(null) >= 0;
    errdefer if (self.com_initialized) c.OleUninitialize();
    _ = c.SetCurrentProcessExplicitAppUserModelID(aumid);
    updater.cleanupOldExecutable();

    try registerClasses(instance);
    errdefer unregisterClasses(instance);

    self.msg_hwnd = c.CreateWindowExW(
        0,
        message_class_name,
        null,
        0,
        0,
        0,
        0,
        0,
        c.HWND_MESSAGE,
        null,
        instance,
        self,
    ) orelse return error.CreateWindowFailed;
    errdefer _ = c.DestroyWindow(self.msg_hwnd.?);

    self.color_scheme = readSystemColorScheme();
    core_app.colorSchemeEvent(self, self.color_scheme) catch |err| {
        log.warn("error setting initial color scheme err={}", .{err});
    };

    self.ipc.init(self) catch |err| log.warn("ipc unavailable err={}", .{err});
    errdefer self.ipc.deinit(self);

    try core_app.updateConfig(self, &self.config);
    self.hotkeys.sync(self);

    const has_explicit_cmd = self.config.command != null;
    if (has_explicit_cmd or !SessionState.restore(self)) {
        _ = try Window.create(self, null);
    }
    self.postToSelf(WM_GHOSTTY_SYNC_JUMPLIST);
    if (!self.config._diagnostics.empty()) self.postToSelf(WM_GHOSTTY_CONFIG_ERRORS);
}

const ClassSpec = struct {
    name: c.LPCWSTR,
    wndProc: c.WNDPROC,
    style: c.UINT = 0,
    use_icon: bool = false,
    use_cursor: bool = true,
};

const class_specs = [_]ClassSpec{
    .{ .name = message_class_name, .wndProc = messageWndProc, .use_cursor = false },
    .{ .name = window_class_name, .wndProc = Window.wndProc, .use_icon = true },
    .{ .name = surface_class_name, .wndProc = Surface.wndProc, .style = c.CS_OWNDC },
    .{ .name = tab_bar_class_name, .wndProc = TabBar.wndProc, .style = c.CS_DBLCLKS },
    .{ .name = SearchOverlay.class_name, .wndProc = SearchOverlay.wndProc },
    .{ .name = SurfaceOverlay.banner_class_name, .wndProc = SurfaceOverlay.bannerWndProc },
    .{ .name = SurfaceOverlay.pill_class_name, .wndProc = SurfaceOverlay.pillWndProc },
    .{ .name = SurfaceOverlay.scrollbar_class_name, .wndProc = SurfaceOverlay.scrollbarWndProc },
    .{ .name = SurfaceOverlay.dim_class_name, .wndProc = SurfaceOverlay.dimWndProc },
    .{ .name = SurfaceOverlay.resize_class_name, .wndProc = SurfaceOverlay.resizeWndProc },
    .{ .name = CommandPalette.class_name, .wndProc = CommandPalette.wndProc },
    .{ .name = TabOverview.class_name, .wndProc = TabOverview.wndProc },
    .{ .name = InspectorWindow.class_name, .wndProc = InspectorWindow.wndProc, .style = c.CS_OWNDC, .use_icon = true },
};

fn registerClasses(instance: ?c.HINSTANCE) !void {
    const icon = c.LoadIconW(instance, c.makeIntResource(1));
    const cursor = c.LoadCursorW(null, c.IDC_ARROW);

    var registered: usize = 0;
    errdefer {
        while (registered > 0) {
            registered -= 1;
            _ = c.UnregisterClassW(class_specs[registered].name, instance);
        }
    }

    for (class_specs) |spec| {
        const wc: c.WNDCLASSEXW = .{
            .style = spec.style,
            .lpfnWndProc = spec.wndProc,
            .hInstance = instance,
            .hIcon = if (spec.use_icon) icon else null,
            .hIconSm = if (spec.use_icon) icon else null,
            .hCursor = if (spec.use_cursor) cursor else null,
            .lpszClassName = spec.name,
        };
        if (c.RegisterClassExW(&wc) == 0) return error.RegisterClassFailed;
        registered += 1;
    }
}

fn unregisterClasses(instance: ?c.HINSTANCE) void {
    var i: usize = class_specs.len;
    while (i > 0) {
        i -= 1;
        _ = c.UnregisterClassW(class_specs[i].name, instance);
    }
}

pub fn run(self: *App) !void {
    log.debug("entering message loop", .{});
    defer log.debug("exiting message loop", .{});

    if (self.windows.items.len == 0) self.quit();

    var msg: c.MSG = .{};
    while (c.GetMessageW(&msg, null, 0, 0) > 0) {
        if (!Surface.skipTranslate(&msg)) _ = c.TranslateMessage(&msg);
        _ = c.DispatchMessageW(&msg);
    }
}

pub fn terminate(self: *App) void {
    self.quitting = true;
    self.quick_terminal.deinit(self);
    self.hotkeys.deinit(self.core_app.alloc, self.msg_hwnd);
    self.undo_history.deinit(self);
    if (self.selection_clipboard) |sel| {
        self.core_app.alloc.free(sel);
        self.selection_clipboard = null;
    }
    self.destroyAllWindows();
    self.disarmQuitTimer();
    self.windows.deinit(self.core_app.alloc);
    taskbarpkg.deinit(self);
    self.ipc.deinit(self);
    self.drainPendingOpenUrls();
    if (self.msg_hwnd) |hwnd| {
        _ = c.SetWindowLongPtrW(hwnd, c.GWLP_USERDATA, 0);
        _ = c.DestroyWindow(hwnd);
    }
    self.msg_hwnd = null;
    unregisterClasses(self.instance);
    self.bell_audio.deinit(self.core_app.alloc);
    self.config.deinit();
    if (self.com_initialized) c.OleUninitialize();
}

pub fn wakeup(self: *App) void {
    if (self.tick_pending.swap(true, .acq_rel)) return;
    const hwnd = self.msg_hwnd orelse return;
    if (!c.PostMessageW(hwnd, WM_GHOSTTY_TICK, 0, 0).toBool()) {
        self.tick_pending.store(false, .release);
    }
}

fn tick(self: *App) void {
    self.tick_pending.store(false, .release);
    log.debug("tick", .{});
    self.core_app.tick() catch |err| {
        log.warn("error during app tick err={}", .{err});
    };
}

fn messageWndProc(
    hwnd: c.HWND,
    msg: c.UINT,
    wparam: c.WPARAM,
    lparam: c.LPARAM,
) callconv(.winapi) c.LRESULT {
    if (msg == c.WM_NCCREATE) {
        _ = c.initUserData(App, hwnd, lparam);
        return c.DefWindowProcW(hwnd, msg, wparam, lparam);
    }

    const self = c.userData(App, hwnd) orelse return c.DefWindowProcW(hwnd, msg, wparam, lparam);

    if (taskbarpkg.handleMessage(self, msg, wparam, lparam)) return 0;

    switch (msg) {
        WM_GHOSTTY_TICK => {
            self.tick();
            return 0;
        },
        WM_GHOSTTY_COLOR_SCHEME => {
            self.updateColorScheme();
            return 0;
        },
        WM_GHOSTTY_CONFIG_ERRORS => {
            self.showConfigErrors();
            return 0;
        },
        WM_GHOSTTY_CONFIRM_QUIT => {
            if (self.confirmTerminate(L("Quit Anitty?"))) self.quit();
            return 0;
        },
        WM_GHOSTTY_CLOSE_ALL => {
            if (self.confirmTerminate(L("Close All Windows?"))) self.destroyAllWindows();
            return 0;
        },
        WM_GHOSTTY_SYNC_JUMPLIST => {
            jumplist.sync(self);
            return 0;
        },
        WM_GHOSTTY_OPEN_URL => {
            if (wparam != 0) {
                const req: *OpenUrlRequest = @ptrFromInt(wparam);
                defer req.destroy(self.core_app.alloc);
                self.handleOpenUrl(.{ .kind = req.kind, .url = req.url });
            }
            return 0;
        },
        updater.WM_GHOSTTY_UPDATE_RESULT => {
            updater.handleResult(self, lparam);
            return 0;
        },
        updater.WM_GHOSTTY_UPDATE_APPLY => {
            updater.handleApply(self, lparam);
            return 0;
        },
        c.WM_HOTKEY => {
            _ = self.hotkeys.handle(self, @intCast(@as(isize, @bitCast(wparam))));
            return 0;
        },
        c.WM_TIMER => if (wparam == quit_timer_id) {
            log.debug("quit timer expired", .{});
            self.disarmQuitTimer();
            self.quit();
            return 0;
        } else if (wparam == QuickTerminal.timer_id) {
            self.quick_terminal.tickTimer(self);
            return 0;
        } else if (wparam == UndoHistory.timer_id) {
            self.undo_history.tickTimer(self);
            return 0;
        },
        else => {},
    }

    return c.DefWindowProcW(hwnd, msg, wparam, lparam);
}

pub fn quit(self: *App) void {
    if (self.quitting) return;
    SessionState.save(self, false);
    self.quitNow();
}

pub fn quitForUpgrade(self: *App) void {
    if (self.quitting) return;
    SessionState.save(self, true);
    self.quitNow();
}

fn quitNow(self: *App) void {
    if (self.quitting) return;
    self.quitting = true;
    log.debug("quitting", .{});
    self.disarmQuitTimer();
    self.drainPendingOpenUrls();
    self.undo_history.deinit(self);
    if (self.selection_clipboard) |sel| {
        self.core_app.alloc.free(sel);
        self.selection_clipboard = null;
    }
    self.destroyAllWindows();
    c.PostQuitMessage(0);
}

pub fn destroyAllWindows(self: *App) void {
    while (self.windows.items.len > 0) {
        const window = self.windows.items[self.windows.items.len - 1];
        window.destroy();
    }
}

fn confirmTerminate(self: *App, title: [:0]const u16) bool {
    if (self.quitting) return false;
    if (!self.core_app.needsConfirmQuit()) return true;
    const owner: ?c.HWND = if (self.activeWindow()) |w| w.hwnd else null;
    const result = dialogs.confirm(owner, .{
        .main = title,
        .content = L("All terminal sessions will be terminated."),
        .yes = L("Close"),
    });
    return result and !self.quitting;
}

fn postToSelf(self: *App, msg: c.UINT) void {
    if (self.msg_hwnd) |hwnd| _ = c.PostMessageW(hwnd, msg, 0, 0);
}

pub fn activeWindow(self: *App) ?*Window {
    if (self.last_active) |w| return w;
    if (self.windows.items.len > 0) return self.windows.items[0];
    return null;
}

pub fn windowActivated(self: *App, window: *Window) void {
    self.last_active = window;
}

fn gotoWindow(self: *App, direction: apprt.action.GotoWindow) bool {
    const n = self.windows.items.len;
    if (n < 2) return false;
    const fg = c.GetForegroundWindow();
    const current = self.activeWindow();
    var start: usize = 0;
    for (self.windows.items, 0..) |w, i| {
        if (w.hwnd != null and w.hwnd == fg) {
            start = i;
            break;
        }
        if (w == current) start = i;
    }
    const idx = switch (direction) {
        .next => (start + 1) % n,
        .previous => (start + n - 1) % n,
    };
    const hwnd = self.windows.items[idx].hwnd orelse return false;
    presentWindow(hwnd);
    return true;
}

fn presentWindow(hwnd: c.HWND) void {
    if (c.IsIconic(hwnd).toBool()) _ = c.ShowWindow(hwnd, c.SW_RESTORE);
    _ = c.SetForegroundWindow(hwnd);
}

pub fn addWindow(self: *App, window: *Window) !void {
    try self.windows.append(self.core_app.alloc, window);
    self.disarmQuitTimer();
}

pub fn canUndoCloseWindow(self: *const App) bool {
    if (self.quitting) return false;
    if (self.windows.items.len > 1) return true;
    if (!self.config.@"quit-after-last-window-closed") return true;
    return self.config.@"quit-after-last-window-closed-delay" != null;
}

pub fn removeWindow(self: *App, window: *Window) void {
    if (self.last_active == window) self.last_active = null;
    for (self.windows.items, 0..) |w, i| {
        if (w == window) {
            _ = self.windows.orderedRemove(i);
            break;
        }
    }

    if (self.windows.items.len > 0 or self.quitting) return;
    if (!self.config.@"quit-after-last-window-closed") return;
    if (self.config.@"quit-after-last-window-closed-delay" != null) {
        self.armQuitTimer();
        return;
    }
    self.quit();
}

fn armQuitTimer(self: *App) void {
    self.disarmQuitTimer();
    if (self.quitting) return;
    if (!self.config.@"quit-after-last-window-closed") return;
    const delay = self.config.@"quit-after-last-window-closed-delay" orelse return;
    const hwnd = self.msg_hwnd orelse return;
    if (c.SetTimer(hwnd, quit_timer_id, delay.asMilliseconds(), null) != 0) self.quit_timer_active = true;
}

pub fn disarmQuitTimer(self: *App) void {
    if (!self.quit_timer_active) return;
    self.quit_timer_active = false;
    if (self.msg_hwnd) |hwnd| _ = c.KillTimer(hwnd, quit_timer_id);
}

fn reloadConfig(self: *App, target: apprt.Target, soft: bool) !void {
    if (!soft) {
        var config = try Config.load(self.core_app.alloc);
        errdefer config.deinit();
        var old = self.config;
        defer old.deinit();
        self.config = config;
        self.vertical_tabs_auto_shown_bar = false;
        if (self.config.@"windows-tabs-location" != .top) {
            self.last_vertical_tabs_location = self.config.@"windows-tabs-location";
        }
        log.info("reloaded config diagnostics={}", .{self.config._diagnostics.items().len});
        if (!self.config._diagnostics.empty()) {
            if (self.msg_hwnd) |hwnd| _ = c.PostMessageW(hwnd, WM_GHOSTTY_CONFIG_ERRORS, 0, 0);
        }
    }

    switch (target) {
        .app => try self.core_app.updateConfig(self, &self.config),
        .surface => |core_surface| try core_surface.updateConfig(&self.config),
    }
}

fn showConfigErrors(self: *App) void {
    if (self.config._diagnostics.empty()) return;
    const alloc = self.core_app.alloc;
    var text: std.Io.Writer.Allocating = .init(alloc);
    defer text.deinit();
    const writer = &text.writer;
    writer.writeAll("One or more configuration errors were found. Please review the errors below, and either reload your configuration or ignore these errors.\n\n") catch return;
    for (self.config._diagnostics.items()) |diag| {
        diag.format(writer) catch return;
        writer.writeAll("\n") catch return;
    }
    const wide = std.unicode.utf8ToUtf16LeAllocZ(alloc, text.written()) catch return;
    defer alloc.free(wide);
    const owner: ?c.HWND = if (self.activeWindow()) |w| w.hwnd else null;
    const reload = dialogs.confirm(owner, .{
        .main = L("Configuration Errors"),
        .content = wide,
        .yes = L("Reload Configuration"),
        .no = L("Ignore"),
    });
    if (!reload or self.quitting) return;
    self.reloadConfig(.app, false) catch |err| {
        log.warn("error reloading config err={}", .{err});
    };
}

fn readSystemColorScheme() apprt.ColorScheme {
    var value: c.DWORD = 1;
    var size: c.DWORD = @sizeOf(c.DWORD);
    const status = c.RegGetValueW(
        c.HKEY_CURRENT_USER,
        L("Software\\Microsoft\\Windows\\CurrentVersion\\Themes\\Personalize"),
        L("AppsUseLightTheme"),
        c.RRF_RT_REG_DWORD,
        null,
        &value,
        &size,
    );
    if (status != 0) return .light;
    return if (value == 0) .dark else .light;
}

pub fn systemColorSchemeChanged(self: *App) void {
    const hwnd = self.msg_hwnd orelse return;
    _ = c.PostMessageW(hwnd, WM_GHOSTTY_COLOR_SCHEME, 0, 0);
}

fn updateColorScheme(self: *App) void {
    const scheme = readSystemColorScheme();
    log.debug("system color scheme setting changed scheme={} previous={}", .{ scheme, self.color_scheme });
    if (scheme == self.color_scheme) return;
    self.color_scheme = scheme;

    self.core_app.colorSchemeEvent(self, scheme) catch |err| {
        log.warn("error updating app color scheme err={}", .{err});
    };
    for (self.core_app.surfaces.items) |surface| {
        surface.core().colorSchemeCallback(scheme) catch |err| {
            log.warn("unable to tell surface about color scheme change err={}", .{err});
        };
    }
}

fn configChanged(self: *App, target: apprt.Target, config: *const Config) void {
    const chrome: Window.Chrome = .init(config, self.color_scheme, self.window_theme_override);
    switch (target) {
        .app => {
            self.chrome = chrome;
            self.hotkeys.sync(self);
            for (self.windows.items) |window| window.applyChrome(chrome);
        },
        .surface => |core_surface| if (!core_surface.rt_surface.detached) {
            core_surface.rt_surface.window.applyChrome(chrome);
        },
    }
}

fn targetSurface(target: apprt.Target) ?*Surface {
    return switch (target) {
        .app => null,
        .surface => |v| if (v.rt_surface.detached) null else v.rt_surface,
    };
}

pub fn performAction(
    self: *App,
    target: apprt.Target,
    comptime action: apprt.Action.Key,
    value: apprt.Action.Value(action),
) !bool {
    switch (action) {
        .quit => self.postToSelf(WM_GHOSTTY_CONFIRM_QUIT),

        .close_all_windows => self.postToSelf(WM_GHOSTTY_CLOSE_ALL),

        .goto_window => return self.gotoWindow(value),

        .new_window => _ = try Window.create(self, switch (target) {
            .app => null,
            .surface => |core| core,
        }),

        .new_tab => switch (target) {
            .surface => |core| core.rt_surface.window.newTab(core),
            .app => if (self.activeWindow()) |window| window.newTab(null) else {
                _ = try Window.create(self, null);
            },
        },

        .close_tab => {
            const surface = targetSurface(target) orelse return false;
            surface.window.closeTabs(surface, value);
        },

        .goto_tab => {
            const surface = targetSurface(target) orelse return false;
            return surface.window.gotoTab(value);
        },

        .move_tab => {
            const surface = targetSurface(target) orelse return false;
            return surface.window.moveTab(surface, value.amount);
        },

        .move_tab_to_new_window => {
            const surface = targetSurface(target) orelse return false;
            return surface.window.moveTabToNewWindow(surface);
        },

        .new_split => {
            const surface = targetSurface(target) orelse return false;
            try surface.window.newSplit(surface, value);
        },

        .goto_split => {
            const surface = targetSurface(target) orelse return false;
            return surface.window.gotoSplit(surface, value);
        },

        .resize_split => {
            const surface = targetSurface(target) orelse return false;
            return surface.window.resizeSplit(surface, value);
        },

        .equalize_splits => {
            const surface = targetSurface(target) orelse return false;
            return surface.window.equalizeSplits(surface);
        },

        .toggle_split_zoom => {
            const surface = targetSurface(target) orelse return false;
            return surface.window.toggleSplitZoom(surface);
        },

        .set_tab_title => {
            const surface = targetSurface(target) orelse return false;
            try surface.window.setTabTitle(surface, value.title);
        },

        .close_window => {
            const surface = targetSurface(target) orelse return false;
            surface.window.requestClose();
        },

        .quit_timer => switch (value) {
            .start => self.armQuitTimer(),
            .stop => self.disarmQuitTimer(),
        },

        .set_title => {
            const surface = targetSurface(target) orelse return false;
            try surface.setTitle(value.title);
        },

        .size_limit => {
            const surface = targetSurface(target) orelse return false;
            surface.window.setSizeLimit(value);
        },

        .initial_size => {
            const surface = targetSurface(target) orelse return false;
            surface.window.setInitialSize(value.width, value.height);
        },

        .reset_window_size => {
            const surface = targetSurface(target) orelse return false;
            return surface.window.resetWindowSize();
        },

        .resize_window => {
            const surface = targetSurface(target) orelse return false;
            return surface.window.resizeSurface(surface, value);
        },

        .cell_size => {
            const surface = targetSurface(target) orelse return false;
            surface.setCellSize(value.width, value.height);
        },

        .toggle_window_decorations => {
            const surface = targetSurface(target) orelse return false;
            return surface.window.toggleWindowDecorations();
        },

        .toggle_command_palette => {
            const win = if (targetSurface(target)) |s| s.window else self.activeWindow() orelse return false;
            return win.command_palette.toggle();
        },

        .toggle_tab_overview => {
            const win = if (targetSurface(target)) |s| s.window else self.activeWindow() orelse return false;
            return win.tab_overview.toggle();
        },

        .toggle_quick_terminal => {
            return try self.quick_terminal.toggle(self);
        },

        .toggle_background_opacity => {
            const win = if (targetSurface(target)) |s| s.window else self.activeWindow() orelse return false;
            return win.toggleBackgroundOpacity();
        },

        .set_window_theme => {
            self.window_theme_override = if (value == .config) null else value;
            self.chrome = .init(&self.config, self.color_scheme, self.window_theme_override);
            for (self.windows.items) |window| window.applyChrome(self.chrome);
        },

        .copy_title_to_clipboard => {
            const surface = targetSurface(target) orelse return false;
            return surface.copyTitleToClipboard();
        },

        .pwd => {
            const surface = targetSurface(target) orelse return false;
            try surface.setPwd(value.pwd);
        },

        .open_url => return self.queueOpenUrl(value),

        .render => switch (target) {
            .app => for (self.core_app.surfaces.items) |s| s.refresh(),
            .surface => |core| core.rt_surface.refresh(),
        },

        .show_on_screen_keyboard => return dialogs.showOnScreenKeyboard(),

        .present_terminal => {
            const surface = targetSurface(target) orelse return false;
            if (surface.window.hwnd) |hwnd| presentWindow(hwnd);
            surface.present();
        },

        .reload_config => self.reloadConfig(target, value.soft) catch |err| {
            log.warn("error reloading config err={}", .{err});
        },

        .config_change => self.configChanged(target, value.config),

        .prompt_title => {
            const surface = targetSurface(target) orelse return false;
            return dialogs.requestPromptTitle(surface, value);
        },

        .open_config => dialogs.openConfig() catch |err| {
            log.warn("error opening config err={}", .{err});
            return false;
        },

        .set_window_title => {
            const surface = targetSurface(target) orelse return false;
            try surface.window.setTitleOverride(value.title);
        },

        .ring_bell => {
            const surface = targetSurface(target) orelse return false;
            surface.window.ringBell(surface);
        },

        .toggle_maximize => {
            const surface = targetSurface(target) orelse return false;
            surface.window.toggleMaximize();
        },

        .toggle_fullscreen => {
            const surface = targetSurface(target) orelse return false;
            surface.window.toggleFullscreen();
        },

        .mouse_shape => {
            const surface = targetSurface(target) orelse return false;
            surface.setMouseShape(value);
        },

        .mouse_visibility => {
            const surface = targetSurface(target) orelse return false;
            surface.setMouseVisibility(value == .visible);
        },

        .mouse_over_link => {
            const surface = targetSurface(target) orelse return false;
            try surface.setMouseOverLink(value.url);
        },

        .progress_report => {
            const surface = targetSurface(target) orelse return false;
            taskbarpkg.setProgress(self, surface.window, value);
        },

        .desktop_notification => taskbarpkg.notify(self, value.title, value.body),

        .command_finished => {
            const surface = targetSurface(target) orelse return false;
            taskbarpkg.commandFinished(surface.window, value);
        },

        .float_window => {
            const surface = targetSurface(target) orelse return false;
            taskbarpkg.setFloat(surface.window, value);
        },

        .toggle_visibility => taskbarpkg.toggleVisibility(self),

        .start_search => {
            const surface = targetSurface(target) orelse return false;
            surface.search_overlay.start(value.needle);
        },

        .end_search => {
            const surface = targetSurface(target) orelse return false;
            surface.search_overlay.end();
        },

        .search_total => {
            const surface = targetSurface(target) orelse return false;
            surface.search_overlay.setTotal(value.total);
        },

        .search_selected => {
            const surface = targetSurface(target) orelse return false;
            surface.search_overlay.setSelected(value.selected);
        },

        .show_child_exited => {
            const surface = targetSurface(target) orelse return false;
            return surface.overlay.setChildExited(value);
        },

        .scrollbar => {
            const surface = targetSurface(target) orelse return false;
            surface.overlay.setScrollbar(value);
        },

        .readonly => {
            const surface = targetSurface(target) orelse return false;
            surface.overlay.setReadonly(value == .on);
        },

        .renderer_health => {
            const surface = targetSurface(target) orelse return false;
            surface.overlay.setRendererHealth(value);
        },

        .key_sequence => {
            const surface = targetSurface(target) orelse return false;
            try surface.overlay.setKeySequence(self.core_app.alloc, value);
        },

        .key_table => {
            const surface = targetSurface(target) orelse return false;
            try surface.overlay.setKeyTable(self.core_app.alloc, value);
        },

        .inspector => {
            const surface = targetSurface(target) orelse return false;
            return InspectorWindow.toggle(surface, value);
        },

        .render_inspector => {
            const surface = targetSurface(target) orelse return false;
            if (surface.inspector_window) |win| win.queueRender();
        },

        .export_terminal_io => {
            const surface = targetSurface(target) orelse return false;
            return try dialogs.exportTerminalIO(surface, value.contents);
        },

        .color_change => {
            const surface = targetSurface(target) orelse return false;
            surface.setColorChange(value);
        },

        .undo => return self.undo_history.undo(self),

        .redo => return self.undo_history.redo(self),

        .check_for_updates => return updater.checkForUpdates(self),

        .secure_input => switch (target) {
            .surface => |core| core.rt_surface.setSecureInput(value),
            .app => {
                self.secure_input = switch (value) {
                    .on => true,
                    .off => false,
                    .toggle => !self.secure_input,
                };
                for (self.core_app.surfaces.items) |s| {
                    s.overlay.setSecureInput(self.secure_input or s.secure_input);
                }
                for (self.windows.items) |w| w.syncDisplayAffinity();
            },
        },

        .selection_changed => log.debug("ignored action={t}", .{action}),

        else => return false,
    }

    return true;
}

fn queueOpenUrl(self: *App, value: apprt.action.OpenUrl) bool {
    if (self.quitting) return true;
    if (UntrustedUrl.decide(value) == .deny) {
        log.warn("refusing to open untrusted url={s}", .{value.url});
        return true;
    }
    const hwnd = self.msg_hwnd orelse return true;
    const req = OpenUrlRequest.create(self.core_app.alloc, value) catch |err| {
        log.warn("error allocating open_url request err={}", .{err});
        return true;
    };
    if (!c.PostMessageW(hwnd, WM_GHOSTTY_OPEN_URL, @intFromPtr(req), 0).toBool()) {
        req.destroy(self.core_app.alloc);
        return true;
    }
    return true;
}

pub fn drainPendingOpenUrls(self: *App) void {
    const hwnd = self.msg_hwnd orelse return;
    var msg: c.MSG = .{};
    while (c.PeekMessageW(&msg, hwnd, WM_GHOSTTY_OPEN_URL, WM_GHOSTTY_OPEN_URL, c.PM_REMOVE).toBool()) {
        if (msg.wParam != 0) {
            const req: *OpenUrlRequest = @ptrFromInt(msg.wParam);
            req.destroy(self.core_app.alloc);
        }
    }
}

fn handleOpenUrl(self: *App, value: apprt.action.OpenUrl) void {
    if (self.quitting) return;
    switch (UntrustedUrl.decide(value)) {
        .deny => {
            log.warn("refusing to open untrusted url={s}", .{value.url});
            return;
        },
        .confirm => {
            if (!self.confirmOpenUrl(value.url)) return;
        },
        .allow, .allow_file => {},
    }
    internal_os.open(value.kind, value.url) catch |err| {
        log.warn("error opening url err={}", .{err});
    };
}

fn confirmOpenUrl(self: *App, url: []const u8) bool {
    if (self.quitting) return false;
    const owner: ?c.HWND = if (self.activeWindow()) |w| w.hwnd else null;
    const confirmed = dialogs.confirmUtf8(self.core_app.alloc, owner, .{
        .main = std.mem.span(i18n._("Open external link?")),
        .content = url,
        .yes = std.mem.span(i18n._("Open")),
        .no = std.mem.span(i18n._("Cancel")),
        .default_yes = false,
        .icon = .warning,
    });
    return confirmed and !self.quitting;
}

pub const Win32Command = enum {
    toggle_vertical_tabs,
    tabs_location_left,
    tabs_location_right,
    tabs_location_top,
    vertical_tabs_wider,
    vertical_tabs_narrower,
    tab_bar_always,
    tab_bar_auto,
    tab_bar_never,
    window_theme_ghostty,
    opacity_decrease,
    opacity_increase,
    opacity_reset,
    toggle_background_blur,
    toggle_scrollbar,
    cursor_style_block,
    cursor_style_bar,
    cursor_style_underline,
    cursor_style_block_hollow,
    toggle_cursor_blink,
    toggle_focus_follows_mouse,
    toggle_split_focus_click_through,
    toggle_unfocused_split_dimming,
    toggle_copy_on_select,
    toggle_mouse_hide_while_typing,
    toggle_window_step_resize,
};

pub fn nextVerticalTabsLocation(
    current: Config.WindowsTabsLocation,
    last_vertical: Config.WindowsTabsLocation,
) Config.WindowsTabsLocation {
    return switch (current) {
        .top => if (last_vertical == .right) .right else .left,
        .left, .right => .top,
    };
}

pub fn adjustVerticalTabsWidth(current: u16, delta: i32) u16 {
    const clamped: i32 = @intCast(std.math.clamp(current, 140, 480));
    return @intCast(std.math.clamp(clamped + delta, 140, 480));
}

pub fn stepOpacity(current: f64, delta: f64) f64 {
    const raw = std.math.clamp(current, 0.3, 1.0) + delta;
    const rounded = @round(raw * 10.0) / 10.0;
    return std.math.clamp(rounded, 0.3, 1.0);
}

fn applyTabsLocation(self: *App, location: Config.WindowsTabsLocation) void {
    self.config.@"windows-tabs-location" = location;
    if (location != .top) {
        self.last_vertical_tabs_location = location;
        if (self.config.@"window-show-tab-bar" != .always) {
            self.vertical_tabs_auto_shown_bar = self.config.@"window-show-tab-bar" == .auto;
            self.config.@"window-show-tab-bar" = .always;
        }
    } else if (self.vertical_tabs_auto_shown_bar) {
        self.vertical_tabs_auto_shown_bar = false;
        self.config.@"window-show-tab-bar" = .auto;
    }
    self.relayoutAllWindows();
}

fn relayoutAllWindows(self: *App) void {
    for (self.windows.items) |w| w.relayout();
}

fn syncAllSurfaceConfigs(self: *App) void {
    self.core_app.updateConfig(self, &self.config) catch |err| {
        log.warn("failed to propagate config update err={}", .{err});
    };
}

fn applyOpacityAndBackdrop(self: *App) void {
    for (self.windows.items) |w| {
        w.opaque_override = false;
        w.applyBackdrop();
        w.syncSurfaceOpacity();
        if (w.hwnd) |hwnd| _ = c.InvalidateRect(hwnd, null, .FALSE);
    }
    self.syncAllSurfaceConfigs();
}

pub fn performWin32Command(self: *App, cmd: Win32Command) void {
    switch (cmd) {
        .toggle_vertical_tabs => {
            const next = nextVerticalTabsLocation(
                self.config.@"windows-tabs-location",
                self.last_vertical_tabs_location,
            );
            self.applyTabsLocation(next);
        },
        .tabs_location_left => self.applyTabsLocation(.left),
        .tabs_location_right => self.applyTabsLocation(.right),
        .tabs_location_top => self.applyTabsLocation(.top),
        .vertical_tabs_wider => {
            self.config.@"windows-vertical-tabs-width" = adjustVerticalTabsWidth(
                self.config.@"windows-vertical-tabs-width",
                40,
            );
            if (self.config.@"windows-tabs-location" == .top) {
                self.applyTabsLocation(self.last_vertical_tabs_location);
            } else {
                self.relayoutAllWindows();
            }
        },
        .vertical_tabs_narrower => {
            self.config.@"windows-vertical-tabs-width" = adjustVerticalTabsWidth(
                self.config.@"windows-vertical-tabs-width",
                -40,
            );
            if (self.config.@"windows-tabs-location" == .top) {
                self.applyTabsLocation(self.last_vertical_tabs_location);
            } else {
                self.relayoutAllWindows();
            }
        },
        .tab_bar_always => {
            self.vertical_tabs_auto_shown_bar = false;
            self.config.@"window-show-tab-bar" = .always;
            self.relayoutAllWindows();
        },
        .tab_bar_auto => {
            self.vertical_tabs_auto_shown_bar = false;
            self.config.@"window-show-tab-bar" = .auto;
            self.relayoutAllWindows();
        },
        .tab_bar_never => {
            self.vertical_tabs_auto_shown_bar = false;
            self.config.@"window-show-tab-bar" = .never;
            self.relayoutAllWindows();
        },
        .window_theme_ghostty => {
            self.window_theme_override = null;
            self.config.@"window-theme" = .ghostty;
            self.chrome = .init(&self.config, self.color_scheme, self.window_theme_override);
            for (self.windows.items) |w| w.applyChrome(self.chrome);
        },
        .opacity_decrease => {
            self.config.@"background-opacity" = stepOpacity(self.config.@"background-opacity", -0.1);
            self.applyOpacityAndBackdrop();
        },
        .opacity_increase => {
            self.config.@"background-opacity" = stepOpacity(self.config.@"background-opacity", 0.1);
            self.applyOpacityAndBackdrop();
        },
        .opacity_reset => {
            self.config.@"background-opacity" = 1.0;
            self.applyOpacityAndBackdrop();
        },
        .toggle_background_blur => {
            const enable = self.config.@"background-blur" == .false;
            self.config.@"background-blur" = if (enable) .true else .false;
            if (enable and self.config.@"background-opacity" >= 1.0) {
                self.config.@"background-opacity" = 0.85;
            }
            self.applyOpacityAndBackdrop();
        },
        .toggle_scrollbar => {
            self.config.scrollbar = if (self.config.scrollbar == .never) .system else .never;
            for (self.core_app.surfaces.items) |s| {
                s.overlay.refreshScrollbar();
            }
            self.syncAllSurfaceConfigs();
        },
        .cursor_style_block => {
            self.config.@"cursor-style" = .block;
            self.syncAllSurfaceConfigs();
        },
        .cursor_style_bar => {
            self.config.@"cursor-style" = .bar;
            self.syncAllSurfaceConfigs();
        },
        .cursor_style_underline => {
            self.config.@"cursor-style" = .underline;
            self.syncAllSurfaceConfigs();
        },
        .cursor_style_block_hollow => {
            self.config.@"cursor-style" = .block_hollow;
            self.syncAllSurfaceConfigs();
        },
        .toggle_cursor_blink => {
            const cur = self.config.@"cursor-style-blink" orelse false;
            self.config.@"cursor-style-blink" = !cur;
            self.syncAllSurfaceConfigs();
        },
        .toggle_focus_follows_mouse => {
            self.config.@"focus-follows-mouse" = !self.config.@"focus-follows-mouse";
            self.syncAllSurfaceConfigs();
        },
        .toggle_split_focus_click_through => {
            self.config.@"split-focus-click-through" = !self.config.@"split-focus-click-through";
            self.syncAllSurfaceConfigs();
        },
        .toggle_unfocused_split_dimming => {
            self.config.@"unfocused-split-opacity" = if (self.config.@"unfocused-split-opacity" < 1.0) 1.0 else 0.7;
            for (self.core_app.surfaces.items) |s| s.overlay.layoutDim();
            self.syncAllSurfaceConfigs();
        },
        .toggle_copy_on_select => {
            self.config.@"copy-on-select" = if (self.config.@"copy-on-select" == .none) .clipboard else .none;
            self.syncAllSurfaceConfigs();
        },
        .toggle_mouse_hide_while_typing => {
            self.config.@"mouse-hide-while-typing" = !self.config.@"mouse-hide-while-typing";
            self.syncAllSurfaceConfigs();
        },
        .toggle_window_step_resize => {
            self.config.@"window-step-resize" = !self.config.@"window-step-resize";
        },
    }
}

pub fn performIpc(
    alloc: Allocator,
    target: apprt.ipc.Target,
    comptime action: apprt.ipc.Action.Key,
    value: apprt.ipc.Action.Value(action),
) !bool {
    return ipcpkg.send(alloc, target, action, value);
}

fn isOpenGLError(err: anyerror) bool {
    return switch (err) {
        error.WglLoadFailed,
        error.WglMesaNotFound,
        error.WglDummyWindowFailed,
        error.WglChoosePixelFormatFailed,
        error.WglSetPixelFormatFailed,
        error.WglCreateContextFailed,
        error.WglMakeCurrentFailed,
        error.WglMissingExtension,
        error.WglUnsupportedVersion,
        error.WglGetDCFailed,
        => true,
        else => false,
    };
}

/// Display a modal Win32 error dialog when GUI startup fails so users
/// launching Anitty without a console do not experience a silent exit.
pub fn showStartupError(err: anyerror) void {
    const caption = L("Anitty failed to start");

    var utf8_buf: [512]u8 = undefined;
    const text: []const u8 = if (isOpenGLError(err))
        "Anitty requires OpenGL 4.3, which is not supported by your graphics driver, " ++
            "and the bundled Mesa3D fallback (bin\\mesa\\opengl32.dll) could not be loaded.\r\n\r\n" ++
            "Reinstall using the official Anitty Windows release (which includes the Mesa3D fallback " ++
            "for VMs and Remote Desktop), update your GPU driver, or install the Microsoft " ++
            "OpenCL and OpenGL Compatibility Pack."
    else
        std.fmt.bufPrint(
            &utf8_buf,
            "Anitty could not initialize ({s}).\r\n\r\nRun `anitty.exe 2> anitty.log` from a terminal to inspect the full diagnostic log.",
            .{@errorName(err)},
        ) catch "Anitty could not initialize.";

    var wide_buf: [512]u16 = undefined;
    const wide_len = std.unicode.utf8ToUtf16Le(wide_buf[0 .. wide_buf.len - 1], text) catch {
        _ = c.MessageBoxW(null, L("Anitty could not initialize."), caption, c.MB_OK | c.MB_ICONERROR);
        return;
    };
    wide_buf[wide_len] = 0;
    _ = c.MessageBoxW(null, wide_buf[0..wide_len :0].ptr, caption, c.MB_OK | c.MB_ICONERROR);
}

test "Win32Command helpers" {
    const testing = std.testing;
    try testing.expectEqual(Config.WindowsTabsLocation.left, nextVerticalTabsLocation(.top, .left));
    try testing.expectEqual(Config.WindowsTabsLocation.right, nextVerticalTabsLocation(.top, .right));
    try testing.expectEqual(Config.WindowsTabsLocation.left, nextVerticalTabsLocation(.top, .top));
    try testing.expectEqual(Config.WindowsTabsLocation.top, nextVerticalTabsLocation(.left, .left));
    try testing.expectEqual(Config.WindowsTabsLocation.top, nextVerticalTabsLocation(.right, .right));

    try testing.expectEqual(@as(u16, 260), adjustVerticalTabsWidth(220, 40));
    try testing.expectEqual(@as(u16, 480), adjustVerticalTabsWidth(460, 40));
    try testing.expectEqual(@as(u16, 140), adjustVerticalTabsWidth(160, -40));

    try testing.expectApproxEqAbs(@as(f64, 0.9), stepOpacity(1.0, -0.1), 1e-6);
    try testing.expectApproxEqAbs(@as(f64, 0.3), stepOpacity(0.3, -0.1), 1e-6);
    try testing.expectApproxEqAbs(@as(f64, 1.0), stepOpacity(0.95, 0.1), 1e-6);
}

test "isOpenGLError classifies WGL startup errors" {
    try std.testing.expect(isOpenGLError(error.WglMissingExtension));
    try std.testing.expect(isOpenGLError(error.WglUnsupportedVersion));
    try std.testing.expect(isOpenGLError(error.WglMesaNotFound));
    try std.testing.expect(!isOpenGLError(error.OutOfMemory));
}

test "OpenUrlRequest lifecycle and message queue drain" {
    if (comptime @import("builtin").os.tag != .windows) return error.SkipZigTest;

    const testing = std.testing;
    const alloc = testing.allocator;

    const req = try OpenUrlRequest.create(alloc, .{
        .kind = .osc8,
        .url = "vscode://file/C:/src/main.zig",
    });
    try testing.expectEqual(apprt.action.OpenUrl.Kind.osc8, req.kind);
    try testing.expectEqualStrings("vscode://file/C:/src/main.zig", req.url);
    req.destroy(alloc);
}
