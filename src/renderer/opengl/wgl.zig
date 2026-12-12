const std = @import("std");
const builtin = @import("builtin");
const windows = std.os.windows;
const global = @import("../../global.zig");
pub const d3d11_presenter = @import("d3d11_presenter.zig");

const log = std.log.scoped(.wgl);

pub const HWND = windows.HWND;
pub const HDC = windows.HDC;
pub const HGLRC = windows.HGLRC;
const HINSTANCE = windows.HINSTANCE;
const HMODULE = windows.HMODULE;
const BOOL = windows.BOOL;
const UINT = windows.UINT;
const DWORD = windows.DWORD;
const WORD = windows.WORD;
const BYTE = windows.BYTE;
const ATOM = windows.ATOM;
const LPCWSTR = windows.LPCWSTR;
const WPARAM = usize;
const LPARAM = windows.LPARAM;
const LRESULT = windows.LONG_PTR;
const PROC = *const fn () callconv(.winapi) void;

const WNDPROC = *const fn (HWND, UINT, WPARAM, LPARAM) callconv(.winapi) LRESULT;

const WNDCLASSEXW = extern struct {
    cbSize: UINT = @sizeOf(WNDCLASSEXW),
    style: UINT = 0,
    lpfnWndProc: WNDPROC,
    cbClsExtra: c_int = 0,
    cbWndExtra: c_int = 0,
    hInstance: ?HINSTANCE = null,
    hIcon: ?*anyopaque = null,
    hCursor: ?*anyopaque = null,
    hbrBackground: ?*anyopaque = null,
    lpszMenuName: ?LPCWSTR = null,
    lpszClassName: LPCWSTR,
    hIconSm: ?*anyopaque = null,
};

const PIXELFORMATDESCRIPTOR = extern struct {
    nSize: WORD = @sizeOf(PIXELFORMATDESCRIPTOR),
    nVersion: WORD = 1,
    dwFlags: DWORD = 0,
    iPixelType: BYTE = 0,
    cColorBits: BYTE = 0,
    cRedBits: BYTE = 0,
    cRedShift: BYTE = 0,
    cGreenBits: BYTE = 0,
    cGreenShift: BYTE = 0,
    cBlueBits: BYTE = 0,
    cBlueShift: BYTE = 0,
    cAlphaBits: BYTE = 0,
    cAlphaShift: BYTE = 0,
    cAccumBits: BYTE = 0,
    cAccumRedBits: BYTE = 0,
    cAccumGreenBits: BYTE = 0,
    cAccumBlueBits: BYTE = 0,
    cAccumAlphaBits: BYTE = 0,
    cDepthBits: BYTE = 0,
    cStencilBits: BYTE = 0,
    cAuxBuffers: BYTE = 0,
    iLayerType: BYTE = 0,
    bReserved: BYTE = 0,
    dwLayerMask: DWORD = 0,
    dwVisibleMask: DWORD = 0,
    dwDamageMask: DWORD = 0,
};

const CS_OWNDC: UINT = 0x0020;
const WS_OVERLAPPEDWINDOW: DWORD = 0x00CF0000;
const WS_CLIPSIBLINGS: DWORD = 0x04000000;
const WS_CLIPCHILDREN: DWORD = 0x02000000;
const CW_USEDEFAULT: c_int = @bitCast(@as(u32, 0x80000000));

const PFD_DOUBLEBUFFER: DWORD = 0x00000001;
const PFD_DRAW_TO_WINDOW: DWORD = 0x00000004;
const PFD_SUPPORT_OPENGL: DWORD = 0x00000020;
const PFD_TYPE_RGBA: BYTE = 0;
const PFD_MAIN_PLANE: BYTE = 0;

const WGL_DRAW_TO_WINDOW_ARB = 0x2001;
const WGL_SUPPORT_OPENGL_ARB = 0x2010;
const WGL_DOUBLE_BUFFER_ARB = 0x2011;
const WGL_PIXEL_TYPE_ARB = 0x2013;
const WGL_COLOR_BITS_ARB = 0x2014;
const WGL_ALPHA_BITS_ARB = 0x201B;
const WGL_DEPTH_BITS_ARB = 0x2022;
const WGL_STENCIL_BITS_ARB = 0x2023;
const WGL_TYPE_RGBA_ARB = 0x202B;
const WGL_FRAMEBUFFER_SRGB_CAPABLE_ARB = 0x20A9;

const WGL_CONTEXT_MAJOR_VERSION_ARB = 0x2091;
const WGL_CONTEXT_MINOR_VERSION_ARB = 0x2092;
const WGL_CONTEXT_FLAGS_ARB = 0x2094;
const WGL_CONTEXT_PROFILE_MASK_ARB = 0x9126;
const WGL_CONTEXT_DEBUG_BIT_ARB = 0x0001;
const WGL_CONTEXT_CORE_PROFILE_BIT_ARB = 0x00000001;

const WglChoosePixelFormat = *const fn (hdc: HDC, ppfd: *const PIXELFORMATDESCRIPTOR) callconv(.winapi) c_int;
const WglSetPixelFormat = *const fn (hdc: HDC, format: c_int, ppfd: *const PIXELFORMATDESCRIPTOR) callconv(.winapi) BOOL;
const WglDescribePixelFormat = *const fn (hdc: HDC, format: c_int, bytes: UINT, ppfd: ?*PIXELFORMATDESCRIPTOR) callconv(.winapi) c_int;
const WglSwapBuffers = *const fn (hdc: HDC) callconv(.winapi) BOOL;
const WglCreateContext = *const fn (hdc: HDC) callconv(.winapi) ?HGLRC;
const WglDeleteContext = *const fn (hglrc: HGLRC) callconv(.winapi) BOOL;
const WglMakeCurrent = *const fn (hdc: ?HDC, hglrc: ?HGLRC) callconv(.winapi) BOOL;
const WglGetProcAddress = *const fn (name: [*:0]const u8) callconv(.winapi) ?PROC;
const WglGetCurrentContext = *const fn () callconv(.winapi) ?HGLRC;

extern "gdi32" fn ChoosePixelFormat(hdc: HDC, ppfd: *const PIXELFORMATDESCRIPTOR) callconv(.winapi) c_int;
extern "gdi32" fn SetPixelFormat(hdc: HDC, format: c_int, ppfd: *const PIXELFORMATDESCRIPTOR) callconv(.winapi) BOOL;
extern "gdi32" fn DescribePixelFormat(hdc: HDC, format: c_int, bytes: UINT, ppfd: ?*PIXELFORMATDESCRIPTOR) callconv(.winapi) c_int;
extern "gdi32" fn SwapBuffers(hdc: HDC) callconv(.winapi) BOOL;

extern "user32" fn RegisterClassExW(wc: *const WNDCLASSEXW) callconv(.winapi) ATOM;
extern "user32" fn UnregisterClassW(class_name: LPCWSTR, instance: ?HINSTANCE) callconv(.winapi) BOOL;
extern "user32" fn CreateWindowExW(
    ex_style: DWORD,
    class_name: LPCWSTR,
    window_name: ?LPCWSTR,
    style: DWORD,
    x: c_int,
    y: c_int,
    width: c_int,
    height: c_int,
    parent: ?HWND,
    menu: ?*anyopaque,
    instance: ?HINSTANCE,
    param: ?*anyopaque,
) callconv(.winapi) ?HWND;
extern "user32" fn DestroyWindow(hwnd: HWND) callconv(.winapi) BOOL;
extern "user32" fn GetDC(hwnd: ?HWND) callconv(.winapi) ?HDC;
extern "user32" fn ReleaseDC(hwnd: ?HWND, hdc: HDC) callconv(.winapi) c_int;
extern "user32" fn DefWindowProcW(hwnd: HWND, msg: UINT, wparam: WPARAM, lparam: LPARAM) callconv(.winapi) LRESULT;

const LOAD_LIBRARY_SEARCH_DLL_LOAD_DIR: DWORD = 0x00000100;
const LOAD_LIBRARY_SEARCH_DEFAULT_DIRS: DWORD = 0x00001000;

extern "kernel32" fn GetModuleHandleW(name: ?LPCWSTR) callconv(.winapi) ?HMODULE;
extern "kernel32" fn GetModuleFileNameW(module: ?HMODULE, buf: [*]u16, size: DWORD) callconv(.winapi) DWORD;
extern "kernel32" fn LoadLibraryW(name: LPCWSTR) callconv(.winapi) ?HMODULE;
extern "kernel32" fn LoadLibraryExW(name: LPCWSTR, file: ?windows.HANDLE, flags: DWORD) callconv(.winapi) ?HMODULE;
extern "kernel32" fn FreeLibrary(module: HMODULE) callconv(.winapi) BOOL;
extern "kernel32" fn GetProcAddress(module: HMODULE, name: [*:0]const u8) callconv(.winapi) ?PROC;
extern "kernel32" fn GetEnvironmentVariableW(name: LPCWSTR, buf: ?[*]u16, size: DWORD) callconv(.winapi) DWORD;
extern "kernel32" fn CreateEventW(attrs: ?*anyopaque, manual_reset: BOOL, initial_state: BOOL, name: ?LPCWSTR) callconv(.winapi) ?windows.HANDLE;
extern "kernel32" fn SetEvent(event: windows.HANDLE) callconv(.winapi) BOOL;
extern "kernel32" fn CloseHandle(handle: windows.HANDLE) callconv(.winapi) BOOL;
extern "kernel32" fn WaitForSingleObject(handle: windows.HANDLE, ms: DWORD) callconv(.winapi) DWORD;
extern "kernel32" fn QueryPerformanceCounter(count: *i64) callconv(.winapi) BOOL;
extern "kernel32" fn QueryPerformanceFrequency(freq: *i64) callconv(.winapi) BOOL;

extern "dwmapi" fn DwmFlush() callconv(.winapi) c_long;

const WglGetExtensionsStringARB = *const fn (hdc: HDC) callconv(.winapi) ?[*:0]const u8;
const WglChoosePixelFormatARB = *const fn (
    hdc: HDC,
    int_attribs: ?[*]const c_int,
    float_attribs: ?[*]const f32,
    max_formats: UINT,
    formats: [*]c_int,
    num_formats: *UINT,
) callconv(.winapi) BOOL;
const WglCreateContextAttribsARB = *const fn (
    hdc: HDC,
    share: ?HGLRC,
    attribs: [*]const c_int,
) callconv(.winapi) ?HGLRC;
const WglSwapIntervalEXT = *const fn (interval: c_int) callconv(.winapi) BOOL;

pub const DriverMode = enum { auto, system, mesa };

const WglApi = struct {
    module: HMODULE,
    is_mesa: bool,
    choosePixelFormat: WglChoosePixelFormat,
    setPixelFormat: WglSetPixelFormat,
    describePixelFormat: WglDescribePixelFormat,
    swapBuffers: WglSwapBuffers,
    wglCreateContext: WglCreateContext,
    wglDeleteContext: WglDeleteContext,
    wglMakeCurrent: WglMakeCurrent,
    wglGetProcAddress: WglGetProcAddress,
    wglGetCurrentContext: WglGetCurrentContext,
};

const Extensions = struct {
    choosePixelFormat: WglChoosePixelFormatARB,
    createContextAttribs: WglCreateContextAttribsARB,
    swapInterval: ?WglSwapIntervalEXT,
    srgb: bool,
};

const LoadedState = struct {
    api: *const WglApi,
    ext: Extensions,
};

var active_api_storage: WglApi = undefined;
var active_api: std.atomic.Value(?*const WglApi) = .init(null);
var cached_state: ?LoadedState = null;
var extensions_lock: std.Io.Mutex = .init;

const dummy_class_name = std.unicode.utf8ToUtf16LeStringLiteral("GhosttyWglDummy");

fn dummyWndProc(hwnd: HWND, msg: UINT, wparam: WPARAM, lparam: LPARAM) callconv(.winapi) LRESULT {
    return DefWindowProcW(hwnd, msg, wparam, lparam);
}

pub fn getProcAddress(name: [*:0]const u8) callconv(.c) ?*const anyopaque {
    const api = active_api.load(.acquire) orelse return null;
    if (api.wglGetProcAddress(name)) |p| {
        switch (@intFromPtr(p)) {
            1, 2, 3, std.math.maxInt(usize) => {},
            else => return @ptrCast(p),
        }
    }
    return @ptrCast(GetProcAddress(api.module, name));
}

fn hasExtension(list: []const u8, name: []const u8) bool {
    var it = std.mem.tokenizeScalar(u8, list, ' ');
    while (it.next()) |ext| if (std.mem.eql(u8, ext, name)) return true;
    return false;
}

fn parseDriverMode(val: []const u8) DriverMode {
    const trimmed = std.mem.trim(u8, val, " \t\r\n");
    if (std.ascii.eqlIgnoreCase(trimmed, "mesa")) return .mesa;
    if (std.ascii.eqlIgnoreCase(trimmed, "system")) return .system;
    return .auto;
}

fn requestedDriverMode() DriverMode {
    if (comptime builtin.os.tag != .windows) return .auto;
    var buf: [32]u16 = undefined;
    const n = GetEnvironmentVariableW(
        std.unicode.utf8ToUtf16LeStringLiteral("ANITTY_OPENGL_DRIVER"),
        &buf,
        buf.len,
    );
    if (n == 0 or n >= buf.len) return .auto;
    var ascii: [32]u8 = undefined;
    for (buf[0..n], 0..) |ch, i| ascii[i] = if (ch < 0x80) @intCast(ch) else '?';
    return parseDriverMode(ascii[0..n]);
}

/// Build `<exe_dir>\mesa\opengl32.dll` from an executable path in UTF-16LE.
fn buildMesaDllPath(exe_path: []const u16, out: []u16) ?[:0]const u16 {
    const sep = std.mem.lastIndexOfAny(u16, exe_path, &.{ '\\', '/' }) orelse return null;
    const suffix = std.unicode.utf8ToUtf16LeStringLiteral("\\mesa\\opengl32.dll");
    const total = sep + suffix.len;
    if (total + 1 > out.len) return null;
    @memcpy(out[0..sep], exe_path[0..sep]);
    @memcpy(out[sep .. sep + suffix.len], suffix);
    out[total] = 0;
    return out[0..total :0];
}

fn loadSystemApi() !WglApi {
    const mod = LoadLibraryW(std.unicode.utf8ToUtf16LeStringLiteral("opengl32.dll")) orelse
        return error.WglLoadFailed;
    errdefer _ = FreeLibrary(mod);

    return .{
        .module = mod,
        .is_mesa = false,
        .choosePixelFormat = &ChoosePixelFormat,
        .setPixelFormat = &SetPixelFormat,
        .describePixelFormat = &DescribePixelFormat,
        .swapBuffers = &SwapBuffers,
        .wglCreateContext = @ptrCast(GetProcAddress(mod, "wglCreateContext") orelse return error.WglLoadFailed),
        .wglDeleteContext = @ptrCast(GetProcAddress(mod, "wglDeleteContext") orelse return error.WglLoadFailed),
        .wglMakeCurrent = @ptrCast(GetProcAddress(mod, "wglMakeCurrent") orelse return error.WglLoadFailed),
        .wglGetProcAddress = @ptrCast(GetProcAddress(mod, "wglGetProcAddress") orelse return error.WglLoadFailed),
        .wglGetCurrentContext = @ptrCast(GetProcAddress(mod, "wglGetCurrentContext") orelse return error.WglLoadFailed),
    };
}

fn loadMesaApi() !WglApi {
    var exe_buf: [2048]u16 = undefined;
    const len = GetModuleFileNameW(null, &exe_buf, exe_buf.len);
    if (len == 0 or len >= exe_buf.len) return error.WglMesaNotFound;

    var mesa_buf: [2048]u16 = undefined;
    const mesa_path = buildMesaDllPath(exe_buf[0..len], &mesa_buf) orelse
        return error.WglMesaNotFound;

    // Load from `<exe_dir>\mesa\opengl32.dll` with DLL_LOAD_DIR so Mesa's
    // sibling DLLs (`libgallium_wgl.dll`, `dxil.dll`) resolve from `mesa\`
    // without placing `opengl32.dll` next to `anitty.exe` (which would
    // override hardware GPU ICDs on desktop machines).
    const mod = LoadLibraryExW(
        mesa_path.ptr,
        null,
        LOAD_LIBRARY_SEARCH_DLL_LOAD_DIR | LOAD_LIBRARY_SEARCH_DEFAULT_DIRS,
    ) orelse return error.WglMesaNotFound;
    errdefer _ = FreeLibrary(mod);

    // Call Mesa's exported wgl* pixel-format/swap entry points directly so
    // GDI32 does not route through a previously probed System32 opengl32.dll.
    return .{
        .module = mod,
        .is_mesa = true,
        .choosePixelFormat = @ptrCast(GetProcAddress(mod, "wglChoosePixelFormat") orelse return error.WglLoadFailed),
        .setPixelFormat = @ptrCast(GetProcAddress(mod, "wglSetPixelFormat") orelse return error.WglLoadFailed),
        .describePixelFormat = @ptrCast(GetProcAddress(mod, "wglDescribePixelFormat") orelse return error.WglLoadFailed),
        .swapBuffers = @ptrCast(GetProcAddress(mod, "wglSwapBuffers") orelse return error.WglLoadFailed),
        .wglCreateContext = @ptrCast(GetProcAddress(mod, "wglCreateContext") orelse return error.WglLoadFailed),
        .wglDeleteContext = @ptrCast(GetProcAddress(mod, "wglDeleteContext") orelse return error.WglLoadFailed),
        .wglMakeCurrent = @ptrCast(GetProcAddress(mod, "wglMakeCurrent") orelse return error.WglLoadFailed),
        .wglGetProcAddress = @ptrCast(GetProcAddress(mod, "wglGetProcAddress") orelse return error.WglLoadFailed),
        .wglGetCurrentContext = @ptrCast(GetProcAddress(mod, "wglGetCurrentContext") orelse return error.WglLoadFailed),
    };
}

pub const Error = error{
    WglLoadFailed,
    WglMesaNotFound,
    WglDummyWindowFailed,
    WglChoosePixelFormatFailed,
    WglSetPixelFormatFailed,
    WglCreateContextFailed,
    WglMakeCurrentFailed,
    WglMissingExtension,
    WglUnsupportedVersion,
};

fn loadState() Error!LoadedState {
    extensions_lock.lockUncancelable(global.io());
    defer extensions_lock.unlock(global.io());
    if (cached_state) |state| return state;

    const driver_mode = requestedDriverMode();
    switch (driver_mode) {
        .mesa => {
            const api = try loadMesaApi();
            errdefer _ = FreeLibrary(api.module);
            const ext = try loadExtensionsForApi(&api);
            return commitLoadedState(api, ext);
        },
        .system => {
            const api = try loadSystemApi();
            errdefer _ = FreeLibrary(api.module);
            const ext = try loadExtensionsForApi(&api);
            return commitLoadedState(api, ext);
        },
        .auto => {
            const sys_err: Error = blk: {
                const sys_api = loadSystemApi() catch |err| break :blk err;
                const sys_ext = loadExtensionsForApi(&sys_api) catch |err| {
                    _ = FreeLibrary(sys_api.module);
                    break :blk err;
                };
                return commitLoadedState(sys_api, sys_ext);
            };

            log.info(
                "system OpenGL 4.3 unavailable (err={}); attempting bundled Mesa3D fallback",
                .{sys_err},
            );
            const mesa_api = loadMesaApi() catch |mesa_err| {
                log.warn("bundled Mesa3D fallback unavailable err={}", .{mesa_err});
                return sys_err;
            };
            const mesa_ext = loadExtensionsForApi(&mesa_api) catch |mesa_err| {
                _ = FreeLibrary(mesa_api.module);
                log.warn("bundled Mesa3D initialization failed err={}", .{mesa_err});
                return sys_err;
            };
            log.info("using bundled Mesa3D OpenGL fallback", .{});
            return commitLoadedState(mesa_api, mesa_ext);
        },
    }
}

fn commitLoadedState(api: WglApi, ext: Extensions) LoadedState {
    active_api_storage = api;
    active_api.store(&active_api_storage, .release);
    const state: LoadedState = .{
        .api = &active_api_storage,
        .ext = ext,
    };
    cached_state = state;
    return state;
}

fn loadExtensionsForApi(api: *const WglApi) !Extensions {
    const instance: ?HINSTANCE = @ptrCast(GetModuleHandleW(null));

    const wc: WNDCLASSEXW = .{
        .style = CS_OWNDC,
        .lpfnWndProc = dummyWndProc,
        .hInstance = instance,
        .lpszClassName = dummy_class_name,
    };
    const atom = RegisterClassExW(&wc);
    defer if (atom != 0) {
        _ = UnregisterClassW(dummy_class_name, instance);
    };

    const hwnd = CreateWindowExW(
        0,
        dummy_class_name,
        dummy_class_name,
        WS_OVERLAPPEDWINDOW | WS_CLIPSIBLINGS | WS_CLIPCHILDREN,
        0,
        0,
        1,
        1,
        null,
        null,
        instance,
        null,
    ) orelse return error.WglDummyWindowFailed;
    defer _ = DestroyWindow(hwnd);

    const hdc = GetDC(hwnd) orelse return error.WglDummyWindowFailed;
    defer _ = ReleaseDC(hwnd, hdc);

    const pfd: PIXELFORMATDESCRIPTOR = .{
        .dwFlags = PFD_DRAW_TO_WINDOW | PFD_SUPPORT_OPENGL | PFD_DOUBLEBUFFER,
        .iPixelType = PFD_TYPE_RGBA,
        .cColorBits = 32,
        .cAlphaBits = 8,
        .iLayerType = PFD_MAIN_PLANE,
    };
    const format = api.choosePixelFormat(hdc, &pfd);
    if (format == 0) return error.WglChoosePixelFormatFailed;
    if (!api.setPixelFormat(hdc, format, &pfd).toBool()) return error.WglSetPixelFormatFailed;

    const ext: Extensions = blk: {
        const ctx = api.wglCreateContext(hdc) orelse return error.WglCreateContextFailed;
        defer _ = api.wglDeleteContext(ctx);
        if (!api.wglMakeCurrent(hdc, ctx).toBool()) return error.WglMakeCurrentFailed;
        defer _ = api.wglMakeCurrent(null, null);

        const getExtensionsString: WglGetExtensionsStringARB = @ptrCast(
            api.wglGetProcAddress("wglGetExtensionsStringARB") orelse
                return error.WglMissingExtension,
        );
        const ext_ptr = getExtensionsString(hdc) orelse return error.WglMissingExtension;
        const exts = std.mem.span(ext_ptr);

        if (!hasExtension(exts, "WGL_ARB_pixel_format") or
            !hasExtension(exts, "WGL_ARB_create_context") or
            !hasExtension(exts, "WGL_ARB_create_context_profile"))
        {
            log.warn("required WGL extensions missing extensions={s}", .{exts});
            return error.WglMissingExtension;
        }

        break :blk .{
            .choosePixelFormat = @ptrCast(api.wglGetProcAddress("wglChoosePixelFormatARB") orelse
                return error.WglMissingExtension),
            .createContextAttribs = @ptrCast(api.wglGetProcAddress("wglCreateContextAttribsARB") orelse
                return error.WglMissingExtension),
            .swapInterval = if (hasExtension(exts, "WGL_EXT_swap_control"))
                @ptrCast(api.wglGetProcAddress("wglSwapIntervalEXT"))
            else
                null,
            .srgb = hasExtension(exts, "WGL_ARB_framebuffer_sRGB") or
                hasExtension(exts, "WGL_EXT_framebuffer_sRGB"),
        };
    };

    // Verify that the driver actually supports OpenGL 4.3 Core Profile so
    // legacy hardware drivers (e.g. OpenGL 3.x) also fall back to Mesa3D.
    const probe_attribs = [_]c_int{
        WGL_CONTEXT_MAJOR_VERSION_ARB, 4,
        WGL_CONTEXT_MINOR_VERSION_ARB, 3,
        WGL_CONTEXT_PROFILE_MASK_ARB,  WGL_CONTEXT_CORE_PROFILE_BIT_ARB,
        0,
    };
    const core_ctx = ext.createContextAttribs(hdc, null, &probe_attribs) orelse
        return error.WglUnsupportedVersion;
    _ = api.wglDeleteContext(core_ctx);

    return ext;
}

pub const Present = enum { swap_interval, dwm_flush, none, dxgi_flip, dxgi_warp };

fn qpc() i64 {
    var v: i64 = 0;
    _ = QueryPerformanceCounter(&v);
    return v;
}

const FrameStats = struct {
    freq: i64,
    window_start: i64 = 0,
    last: i64 = 0,
    frames: u32 = 0,
    max: i64 = 0,

    fn init() FrameStats {
        var freq: i64 = 0;
        _ = QueryPerformanceFrequency(&freq);
        return .{ .freq = @max(1, freq) };
    }

    fn record(self: *FrameStats, mode: Present) void {
        const now = qpc();
        if (self.last == 0 or now - self.last > self.freq) {
            self.window_start = now;
            self.frames = 0;
            self.max = 0;
            self.last = now;
            return;
        }
        self.max = @max(self.max, now - self.last);
        self.last = now;
        self.frames += 1;
        const elapsed = now - self.window_start;
        if (elapsed < self.freq) return;
        const elapsed_ms: f64 = @as(f64, @floatFromInt(elapsed)) * 1000.0 / @as(f64, @floatFromInt(self.freq));
        log.debug("present mode={t} frames={} avg_ms={d:.2} max_ms={d:.2}", .{
            mode,
            self.frames,
            elapsed_ms / @as(f64, @floatFromInt(self.frames)),
            @as(f64, @floatFromInt(self.max)) * 1000.0 / @as(f64, @floatFromInt(self.freq)),
        });
        self.window_start = now;
        self.frames = 0;
        self.max = 0;
    }
};

pub const Context = struct {
    api: *const WglApi,
    hwnd: HWND,
    hdc: HDC,
    hglrc: HGLRC,
    vsync: bool,
    present_mode: Present,
    d3d11: ?d3d11_presenter.Presenter = null,
    present_event: windows.HANDLE,
    presented_size: std.atomic.Value(u64) = .init(0),
    stats: FrameStats,

    pub fn init(hwnd: HWND, vsync: bool) !Context {
        const state = try loadState();
        const api = state.api;
        const ext = state.ext;

        const hdc = GetDC(hwnd) orelse return error.WglGetDCFailed;
        errdefer _ = ReleaseDC(hwnd, hdc);

        const pixel_attribs = [_]c_int{
            WGL_DRAW_TO_WINDOW_ARB,                                1,
            WGL_SUPPORT_OPENGL_ARB,                                1,
            WGL_DOUBLE_BUFFER_ARB,                                 1,
            WGL_PIXEL_TYPE_ARB,                                    WGL_TYPE_RGBA_ARB,
            WGL_COLOR_BITS_ARB,                                    32,
            WGL_ALPHA_BITS_ARB,                                    8,
            WGL_DEPTH_BITS_ARB,                                    0,
            WGL_STENCIL_BITS_ARB,                                  0,
            if (ext.srgb) WGL_FRAMEBUFFER_SRGB_CAPABLE_ARB else 0, 1,
            0,
        };

        var format: c_int = 0;
        var count: UINT = 0;
        if (!ext.choosePixelFormat(hdc, &pixel_attribs, null, 1, @ptrCast(&format), &count).toBool() or
            count == 0)
        {
            return error.WglChoosePixelFormatFailed;
        }

        var pfd: PIXELFORMATDESCRIPTOR = .{};
        _ = api.describePixelFormat(hdc, format, @sizeOf(PIXELFORMATDESCRIPTOR), &pfd);
        if (!api.setPixelFormat(hdc, format, &pfd).toBool()) return error.WglSetPixelFormatFailed;

        const flags: c_int = if (builtin.mode == .debug) WGL_CONTEXT_DEBUG_BIT_ARB else 0;
        const context_attribs = [_]c_int{
            WGL_CONTEXT_MAJOR_VERSION_ARB, 4,
            WGL_CONTEXT_MINOR_VERSION_ARB, 3,
            WGL_CONTEXT_PROFILE_MASK_ARB,  WGL_CONTEXT_CORE_PROFILE_BIT_ARB,
            WGL_CONTEXT_FLAGS_ARB,         flags,
            0,
        };
        const hglrc = ext.createContextAttribs(hdc, null, &context_attribs) orelse
            return error.WglCreateContextFailed;
        errdefer _ = api.wglDeleteContext(hglrc);

        if (!api.wglMakeCurrent(hdc, hglrc).toBool()) return error.WglMakeCurrentFailed;
        defer _ = api.wglMakeCurrent(null, null);

        const mode: Present = mode: {
            const swapInterval = ext.swapInterval orelse break :mode if (vsync) .dwm_flush else .none;
            const interval: c_int = if (vsync) 1 else 0;
            if (!swapInterval(interval).toBool()) {
                log.warn("wglSwapIntervalEXT failed interval={}", .{interval});
                break :mode if (vsync) .dwm_flush else .none;
            }
            break :mode if (vsync) .swap_interval else .none;
        };
        log.debug("present policy vsync={} mode={t} mesa={}", .{ vsync, mode, api.is_mesa });

        const event = CreateEventW(null, .FALSE, .FALSE, null) orelse return error.WglCreateEventFailed;

        const d3d_mode = d3d11_presenter.requestedMode();
        const d3d11_opt: ?d3d11_presenter.Presenter = switch (d3d_mode) {
            .disabled => null,
            .hardware => d3d11_presenter.Presenter.init(hwnd, false) catch |err| d3d_err: {
                log.warn("D3D11 hardware presenter init failed err={}, falling back to WGL", .{err});
                break :d3d_err null;
            },
            .warp => d3d11_presenter.Presenter.init(hwnd, true) catch |err| d3d_err: {
                log.warn("D3D11 WARP presenter init failed err={}, falling back to WGL", .{err});
                break :d3d_err null;
            },
        };
        const final_mode: Present = if (d3d11_opt) |p|
            (if (p.is_warp) .dxgi_warp else .dxgi_flip)
        else
            mode;

        return .{
            .api = api,
            .hwnd = hwnd,
            .hdc = hdc,
            .hglrc = hglrc,
            .vsync = vsync,
            .present_mode = final_mode,
            .d3d11 = d3d11_opt,
            .present_event = event,
            .stats = .init(),
        };
    }

    pub fn deinit(self: *Context) void {
        if (self.d3d11) |*p| p.deinit();
        if (self.api.wglGetCurrentContext() == self.hglrc) _ = self.api.wglMakeCurrent(null, null);
        _ = CloseHandle(self.present_event);
        _ = self.api.wglDeleteContext(self.hglrc);
        _ = ReleaseDC(self.hwnd, self.hdc);
        self.* = undefined;
    }

    pub fn makeCurrent(self: *const Context) !void {
        if (!self.api.wglMakeCurrent(self.hdc, self.hglrc).toBool()) return error.WglMakeCurrentFailed;
    }

    pub fn releaseCurrent() void {
        const api = active_api.load(.acquire) orelse return;
        _ = api.wglMakeCurrent(null, null);
    }

    pub fn swapBuffers(self: *Context, width: u32, height: u32) !void {
        if (self.d3d11) |*presenter| {
            presenter.presentFromGL(width, height, self.vsync, &getProcAddress) catch |err| {
                log.warn("D3D11 present failed err={}, falling back to WGL SwapBuffers", .{err});
                presenter.deinit();
                self.d3d11 = null;
                self.present_mode = if (self.vsync) .swap_interval else .none;
                if (!self.api.swapBuffers(self.hdc).toBool()) return error.WglSwapBuffersFailed;
                if (self.present_mode == .dwm_flush) _ = DwmFlush();
            };
        } else {
            if (!self.api.swapBuffers(self.hdc).toBool()) return error.WglSwapBuffersFailed;
            if (self.present_mode == .dwm_flush) _ = DwmFlush();
        }
        self.presented_size.store(packSize(width, height), .release);
        _ = SetEvent(self.present_event);
        if (comptime std.log.logEnabled(.debug, .wgl)) {
            self.stats.record(self.present_mode);
        }
    }

    pub fn waitPresented(self: *const Context, width: u32, height: u32, timeout_ms: u32) bool {
        const want = packSize(width, height);
        const freq = self.stats.freq;
        const deadline = qpc() + @divTrunc(freq * timeout_ms, 1000);
        while (self.presented_size.load(.acquire) != want) {
            const left = deadline - qpc();
            if (left <= 0) return false;
            const ms: DWORD = @intCast(@max(1, @divTrunc(left * 1000, freq)));
            _ = WaitForSingleObject(self.present_event, ms);
        }
        return true;
    }
};

fn packSize(width: u32, height: u32) u64 {
    return @as(u64, width) << 32 | height;
}

test "wgl context" {
    if (comptime builtin.os.tag != .windows) return error.SkipZigTest;

    const class_name = std.unicode.utf8ToUtf16LeStringLiteral("GhosttyWglTest");
    const instance: ?HINSTANCE = @ptrCast(GetModuleHandleW(null));
    const wc: WNDCLASSEXW = .{
        .style = CS_OWNDC,
        .lpfnWndProc = dummyWndProc,
        .hInstance = instance,
        .lpszClassName = class_name,
    };
    if (RegisterClassExW(&wc) == 0) return error.SkipZigTest;
    defer _ = UnregisterClassW(class_name, instance);

    const hwnd = CreateWindowExW(
        0,
        class_name,
        class_name,
        WS_OVERLAPPEDWINDOW | WS_CLIPSIBLINGS | WS_CLIPCHILDREN,
        CW_USEDEFAULT,
        CW_USEDEFAULT,
        64,
        64,
        null,
        null,
        instance,
        null,
    ) orelse return error.SkipZigTest;
    defer _ = DestroyWindow(hwnd);

    var ctx = Context.init(hwnd, true) catch return error.SkipZigTest;
    defer ctx.deinit();

    try ctx.makeCurrent();
    defer Context.releaseCurrent();

    const GetStringFn = *const fn (name: c_uint) callconv(.winapi) ?[*:0]const u8;
    const getString: GetStringFn = @ptrCast(getProcAddress("glGetString") orelse
        return error.TestUnexpectedResult);
    const GL_VENDOR = 0x1F00;
    const GL_RENDERER = 0x1F01;
    const GL_VERSION = 0x1F02;
    const version = std.mem.span(getString(GL_VERSION) orelse return error.TestUnexpectedResult);
    log.info("vendor={s} renderer={s} version={s}", .{
        getString(GL_VENDOR) orelse "(null)",
        getString(GL_RENDERER) orelse "(null)",
        version,
    });
    try std.testing.expect(std.mem.startsWith(u8, version, "4."));

    try ctx.swapBuffers(64, 64);
    try std.testing.expect(ctx.waitPresented(64, 64, 0));
    try std.testing.expect(!ctx.waitPresented(32, 32, 5));
}

test "wgl parseDriverMode" {
    try std.testing.expectEqual(DriverMode.auto, parseDriverMode(""));
    try std.testing.expectEqual(DriverMode.auto, parseDriverMode("auto"));
    try std.testing.expectEqual(DriverMode.mesa, parseDriverMode("mesa"));
    try std.testing.expectEqual(DriverMode.mesa, parseDriverMode("  MESA\r\n"));
    try std.testing.expectEqual(DriverMode.system, parseDriverMode("system"));
    try std.testing.expectEqual(DriverMode.system, parseDriverMode("System"));
    try std.testing.expectEqual(DriverMode.auto, parseDriverMode("unknown"));
}

test "wgl buildMesaDllPath" {
    const L = std.unicode.utf8ToUtf16LeStringLiteral;
    var buf: [256]u16 = undefined;
    const path = buildMesaDllPath(L("C:\\Program Files\\Anitty\\bin\\anitty.exe"), &buf).?;
    try std.testing.expectEqualSlices(u16, L("C:\\Program Files\\Anitty\\bin\\mesa\\opengl32.dll"), path);

    var tiny: [8]u16 = undefined;
    try std.testing.expect(buildMesaDllPath(L("C:\\anitty.exe"), &tiny) == null);
    try std.testing.expect(buildMesaDllPath(L("anitty.exe"), &buf) == null);
}
