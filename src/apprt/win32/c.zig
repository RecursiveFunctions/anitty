const std = @import("std");
const windows = std.os.windows;

pub const GUID = windows.GUID;
pub const HINSTANCE = windows.HINSTANCE;
pub const HMENU = windows.HMENU;
pub const HWND = windows.HWND;
pub const BOOL = windows.BOOL;
pub const UINT = u32;
pub const DWORD = u32;
pub const WPARAM = usize;
pub const LPARAM = isize;
pub const LRESULT = isize;
pub const LONG_PTR = isize;
pub const UINT_PTR = usize;
pub const ATOM = u16;
pub const LPCWSTR = [*:0]const u16;
pub const LPCWSTR_RES = [*:0]align(1) const u16;
pub const HICON = *opaque {};
pub const HCURSOR = *opaque {};
pub const HBRUSH = *opaque {};

pub const WNDPROC = *const fn (HWND, UINT, WPARAM, LPARAM) callconv(.winapi) LRESULT;
pub const TIMERPROC = *const fn (HWND, UINT, UINT_PTR, DWORD) callconv(.winapi) void;

pub const WNDCLASSEXW = extern struct {
    cbSize: UINT = @sizeOf(WNDCLASSEXW),
    style: UINT = 0,
    lpfnWndProc: WNDPROC,
    cbClsExtra: c_int = 0,
    cbWndExtra: c_int = 0,
    hInstance: ?HINSTANCE = null,
    hIcon: ?HICON = null,
    hCursor: ?HCURSOR = null,
    hbrBackground: ?HBRUSH = null,
    lpszMenuName: ?LPCWSTR = null,
    lpszClassName: LPCWSTR,
    hIconSm: ?HICON = null,
};

pub const POINT = extern struct {
    x: i32 = 0,
    y: i32 = 0,
};

pub const RECT = extern struct {
    left: i32 = 0,
    top: i32 = 0,
    right: i32 = 0,
    bottom: i32 = 0,
};

pub const MSG = extern struct {
    hwnd: ?HWND = null,
    message: UINT = 0,
    wParam: WPARAM = 0,
    lParam: LPARAM = 0,
    time: DWORD = 0,
    pt: POINT = .{},
    lPrivate: DWORD = 0,
};

pub const MINMAXINFO = extern struct {
    ptReserved: POINT,
    ptMaxSize: POINT,
    ptMaxPosition: POINT,
    ptMinTrackSize: POINT,
    ptMaxTrackSize: POINT,
};

pub const CREATESTRUCTW = extern struct {
    lpCreateParams: ?*anyopaque,
    hInstance: ?HINSTANCE,
    hMenu: ?HMENU,
    hwndParent: ?HWND,
    cy: c_int,
    cx: c_int,
    y: c_int,
    x: c_int,
    style: i32,
    lpszName: ?LPCWSTR,
    lpszClass: ?LPCWSTR,
    dwExStyle: DWORD,
};

pub const CS_VREDRAW: UINT = 0x0001;
pub const CS_HREDRAW: UINT = 0x0002;
pub const CS_DBLCLKS: UINT = 0x0008;
pub const CS_OWNDC: UINT = 0x0020;

pub const WS_OVERLAPPEDWINDOW: DWORD = 0x00CF0000;
pub const WS_CAPTION: DWORD = 0x00C00000;
pub const WS_BORDER: DWORD = 0x00800000;
pub const WS_SYSMENU: DWORD = 0x00080000;
pub const WS_THICKFRAME: DWORD = 0x00040000;
pub const WS_CHILD: DWORD = 0x40000000;
pub const WS_VISIBLE: DWORD = 0x10000000;
pub const WS_CLIPSIBLINGS: DWORD = 0x04000000;
pub const WS_CLIPCHILDREN: DWORD = 0x02000000;
pub const ES_AUTOHSCROLL: DWORD = 0x0080;
pub const CW_USEDEFAULT: c_int = @bitCast(@as(u32, 0x80000000));

pub const HWND_MESSAGE: HWND = @ptrFromInt(@as(usize, @bitCast(@as(isize, -3))));
pub const HWND_NOTOPMOST: HWND = @ptrFromInt(@as(usize, @bitCast(@as(isize, -2))));
pub const HWND_TOPMOST: HWND = @ptrFromInt(@as(usize, @bitCast(@as(isize, -1))));
pub const GWLP_USERDATA: c_int = -21;

pub const SW_SHOW: c_int = 5;
pub const SW_SHOWNORMAL: c_int = 1;
pub const SWP_NOMOVE: UINT = 0x0002;
pub const SWP_NOZORDER: UINT = 0x0004;
pub const SWP_NOACTIVATE: UINT = 0x0010;

pub const SIZE_MINIMIZED: WPARAM = 1;

pub const MB_YESNO: UINT = 0x00000004;
pub const MB_ICONWARNING: UINT = 0x00000030;
pub const IDYES: c_int = 6;

pub const IDC_ARROW = makeIntResource(32512);
pub const IDC_IBEAM = makeIntResource(32513);
pub const IDC_WAIT = makeIntResource(32514);
pub const IDC_CROSS = makeIntResource(32515);
pub const IDC_SIZENWSE = makeIntResource(32642);
pub const IDC_SIZENESW = makeIntResource(32643);
pub const IDC_SIZEWE = makeIntResource(32644);
pub const IDC_SIZENS = makeIntResource(32645);
pub const IDC_SIZEALL = makeIntResource(32646);
pub const IDC_NO = makeIntResource(32648);
pub const IDC_HAND = makeIntResource(32649);
pub const IDC_APPSTARTING = makeIntResource(32650);
pub const IDC_HELP = makeIntResource(32651);
pub const IDI_APPLICATION = makeIntResource(32512);

pub const TRACKMOUSEEVENT = extern struct {
    cbSize: DWORD = @sizeOf(TRACKMOUSEEVENT),
    dwFlags: DWORD = 0,
    hwndTrack: ?HWND = null,
    dwHoverTime: DWORD = 0,
};

pub const TME_LEAVE: DWORD = 0x00000002;
pub const HTCLIENT: u16 = 1;
pub const WA_INACTIVE: u16 = 0;
pub const WHEEL_DELTA: f64 = 120.0;
pub const WHEEL_PAGESCROLL: UINT = std.math.maxInt(UINT);
pub const SPI_GETWHEELSCROLLLINES: UINT = 0x0068;
pub const SPI_GETWHEELSCROLLCHARS: UINT = 0x006C;
pub extern "user32" fn SystemParametersInfoW(
    action: UINT,
    param: UINT,
    pv: ?*anyopaque,
    win_ini: UINT,
) callconv(.winapi) BOOL;
pub const XBUTTON1: u16 = 0x0001;
pub const XBUTTON2: u16 = 0x0002;
pub const MK_LBUTTON: WPARAM = 0x0001;
pub const MK_RBUTTON: WPARAM = 0x0002;
pub const MK_SHIFT: WPARAM = 0x0004;
pub const MK_CONTROL: WPARAM = 0x0008;
pub const MK_MBUTTON: WPARAM = 0x0010;
pub const MK_XBUTTON1: WPARAM = 0x0020;
pub const MK_XBUTTON2: WPARAM = 0x0040;

pub fn makeIntResource(id: u16) LPCWSTR_RES {
    return @ptrFromInt(id);
}

pub const WM_CREATE: UINT = 0x0001;
pub const WM_DESTROY: UINT = 0x0002;
pub const WM_SIZE: UINT = 0x0005;
pub const WM_ENTERSIZEMOVE: UINT = 0x0231;
pub const WM_EXITSIZEMOVE: UINT = 0x0232;
pub const WM_SETFOCUS: UINT = 0x0007;
pub const WM_KILLFOCUS: UINT = 0x0008;
pub const WM_PAINT: UINT = 0x000F;
pub const WM_CLOSE: UINT = 0x0010;
pub const WM_QUERYENDSESSION: UINT = 0x0011;
pub const WM_ENDSESSION: UINT = 0x0016;
pub const WM_ERASEBKGND: UINT = 0x0014;
pub const WM_GETMINMAXINFO: UINT = 0x0024;
pub const WM_CONTEXTMENU: UINT = 0x007B;
pub const WM_NCCREATE: UINT = 0x0081;
pub const WM_NCDESTROY: UINT = 0x0082;
pub const WM_SETFONT: UINT = 0x0030;
pub const WM_GETOBJECT: UINT = 0x003D;
pub const OBJID_CLIENT: LPARAM = -4;
pub const WM_COMMAND: UINT = 0x0111;
pub const WM_TIMER: UINT = 0x0113;
pub const WM_CTLCOLOREDIT: UINT = 0x0133;
pub const EM_SETSEL: UINT = 0x00B1;
pub const EN_KILLFOCUS: u16 = 0x0200;
pub const EN_CHANGE: u16 = 0x0300;
pub const MF_STRING: UINT = 0x0000;
pub const MF_GRAYED: UINT = 0x0001;
pub const MF_SEPARATOR: UINT = 0x0800;
pub const TPM_LEFTALIGN: UINT = 0x0000;
pub const TPM_TOPALIGN: UINT = 0x0000;
pub const TPM_RIGHTBUTTON: UINT = 0x0002;
pub const TPM_RETURNCMD: UINT = 0x0100;
pub const WM_DPICHANGED: UINT = 0x02E0;
pub const WM_DPICHANGED_AFTERPARENT: UINT = 0x02E3;
pub const WM_USER: UINT = 0x0400;
pub const WM_APP: UINT = 0x8000;
pub const TTS_ALWAYSTIP: DWORD = 0x01;
pub const TTS_NOPREFIX: DWORD = 0x02;
pub const TTF_IDISHWND: UINT = 0x0001;
pub const TTF_SUBCLASS: UINT = 0x0010;
pub const TTM_SETMAXTIPWIDTH: UINT = WM_USER + 24;
pub const TTM_ADDTOOLW: UINT = WM_USER + 50;
pub const TTM_UPDATETIPTEXTW: UINT = WM_USER + 57;
pub const TTTOOLINFOW = extern struct {
    cbSize: UINT = @sizeOf(TTTOOLINFOW),
    uFlags: UINT = 0,
    hwnd: ?HWND = null,
    uId: UINT_PTR = 0,
    rect: RECT = .{},
    hinst: ?HINSTANCE = null,
    lpszText: ?LPCWSTR = null,
    lParam: LPARAM = 0,
    lpReserved: ?*anyopaque = null,
};
pub const WM_ACTIVATE: UINT = 0x0006;
pub const WM_SHOWWINDOW: UINT = 0x0018;
pub const WM_SETCURSOR: UINT = 0x0020;
pub const WM_MOUSEMOVE: UINT = 0x0200;
pub const WM_LBUTTONDOWN: UINT = 0x0201;
pub const WM_LBUTTONUP: UINT = 0x0202;
pub const WM_LBUTTONDBLCLK: UINT = 0x0203;
pub const WM_RBUTTONDOWN: UINT = 0x0204;
pub const WM_RBUTTONUP: UINT = 0x0205;
pub const WM_MBUTTONDOWN: UINT = 0x0207;
pub const WM_MBUTTONUP: UINT = 0x0208;
pub const WM_MOUSEWHEEL: UINT = 0x020A;
pub const WM_XBUTTONDOWN: UINT = 0x020B;
pub const WM_XBUTTONUP: UINT = 0x020C;
pub const WM_MOUSEHWHEEL: UINT = 0x020E;
pub const WM_SIZING: UINT = 0x0214;
pub const WM_CAPTURECHANGED: UINT = 0x0215;
pub const WM_MOUSELEAVE: UINT = 0x02A3;

pub const WMSZ_LEFT: WPARAM = 1;
pub const WMSZ_RIGHT: WPARAM = 2;
pub const WMSZ_TOP: WPARAM = 3;
pub const WMSZ_TOPLEFT: WPARAM = 4;
pub const WMSZ_TOPRIGHT: WPARAM = 5;
pub const WMSZ_BOTTOM: WPARAM = 6;
pub const WMSZ_BOTTOMLEFT: WPARAM = 7;
pub const WMSZ_BOTTOMRIGHT: WPARAM = 8;

pub fn loword(v: LPARAM) u16 {
    return @truncate(@as(usize, @bitCast(v)));
}

pub fn hiword(v: LPARAM) u16 {
    return @truncate(@as(usize, @bitCast(v)) >> 16);
}

pub extern "user32" fn RegisterClassExW(wc: *const WNDCLASSEXW) callconv(.winapi) ATOM;
pub extern "user32" fn UnregisterClassW(class_name: LPCWSTR, instance: ?HINSTANCE) callconv(.winapi) BOOL;
pub extern "user32" fn CreateWindowExW(
    ex_style: DWORD,
    class_name: LPCWSTR,
    window_name: ?LPCWSTR,
    style: DWORD,
    x: c_int,
    y: c_int,
    width: c_int,
    height: c_int,
    parent: ?HWND,
    menu: ?HMENU,
    instance: ?HINSTANCE,
    param: ?*anyopaque,
) callconv(.winapi) ?HWND;
pub extern "user32" fn DestroyWindow(hwnd: HWND) callconv(.winapi) BOOL;
pub extern "user32" fn ShowWindow(hwnd: HWND, cmd: c_int) callconv(.winapi) BOOL;
pub extern "user32" fn UpdateWindow(hwnd: HWND) callconv(.winapi) BOOL;
pub extern "user32" fn GetMessageW(msg: *MSG, hwnd: ?HWND, min: UINT, max: UINT) callconv(.winapi) c_int;
pub extern "user32" fn TranslateMessage(msg: *const MSG) callconv(.winapi) BOOL;
pub extern "user32" fn DispatchMessageW(msg: *const MSG) callconv(.winapi) LRESULT;
pub extern "user32" fn PostMessageW(hwnd: ?HWND, msg: UINT, wparam: WPARAM, lparam: LPARAM) callconv(.winapi) BOOL;
pub extern "user32" fn PostQuitMessage(code: c_int) callconv(.winapi) void;
pub extern "user32" fn DefWindowProcW(hwnd: HWND, msg: UINT, wparam: WPARAM, lparam: LPARAM) callconv(.winapi) LRESULT;
pub extern "user32" fn CallWindowProcW(prev: WNDPROC, hwnd: HWND, msg: UINT, wparam: WPARAM, lparam: LPARAM) callconv(.winapi) LRESULT;
pub extern "user32" fn SendMessageW(hwnd: HWND, msg: UINT, wparam: WPARAM, lparam: LPARAM) callconv(.winapi) LRESULT;
pub extern "user32" fn GetWindowLongPtrW(hwnd: HWND, index: c_int) callconv(.winapi) LONG_PTR;
pub extern "user32" fn SetWindowLongPtrW(hwnd: HWND, index: c_int, value: LONG_PTR) callconv(.winapi) LONG_PTR;
pub extern "user32" fn SetWindowTextW(hwnd: HWND, text: LPCWSTR) callconv(.winapi) BOOL;
pub extern "user32" fn GetWindowTextLengthW(hwnd: HWND) callconv(.winapi) c_int;
pub extern "user32" fn GetWindowTextW(hwnd: HWND, buf: [*]u16, max: c_int) callconv(.winapi) c_int;
pub extern "user32" fn GetClientRect(hwnd: HWND, rect: *RECT) callconv(.winapi) BOOL;
pub extern "user32" fn MoveWindow(hwnd: HWND, x: c_int, y: c_int, w: c_int, h: c_int, repaint: BOOL) callconv(.winapi) BOOL;
pub extern "user32" fn SetWindowPos(hwnd: HWND, after: ?HWND, x: c_int, y: c_int, cx: c_int, cy: c_int, flags: UINT) callconv(.winapi) BOOL;
pub extern "user32" fn GetDpiForWindow(hwnd: HWND) callconv(.winapi) UINT;
pub extern "user32" fn AdjustWindowRectExForDpi(rect: *RECT, style: DWORD, menu: BOOL, ex_style: DWORD, dpi: UINT) callconv(.winapi) BOOL;
pub extern "user32" fn LoadCursorW(instance: ?HINSTANCE, name: LPCWSTR_RES) callconv(.winapi) ?HCURSOR;
pub extern "user32" fn LoadIconW(instance: ?HINSTANCE, name: LPCWSTR_RES) callconv(.winapi) ?HICON;
pub extern "user32" fn SetTimer(hwnd: ?HWND, id: UINT_PTR, elapse: UINT, func: ?TIMERPROC) callconv(.winapi) UINT_PTR;
pub extern "user32" fn KillTimer(hwnd: ?HWND, id: UINT_PTR) callconv(.winapi) BOOL;
pub extern "user32" fn MessageBoxW(hwnd: ?HWND, text: LPCWSTR, caption: LPCWSTR, flags: UINT) callconv(.winapi) c_int;
pub extern "user32" fn ValidateRect(hwnd: HWND, rect: ?*const RECT) callconv(.winapi) BOOL;
pub extern "user32" fn SetForegroundWindow(hwnd: HWND) callconv(.winapi) BOOL;
pub extern "user32" fn SetFocus(hwnd: ?HWND) callconv(.winapi) ?HWND;
pub extern "user32" fn GetFocus() callconv(.winapi) ?HWND;
pub extern "user32" fn SetCapture(hwnd: HWND) callconv(.winapi) ?HWND;
pub extern "user32" fn ReleaseCapture() callconv(.winapi) BOOL;
pub extern "user32" fn GetCapture() callconv(.winapi) ?HWND;
pub extern "user32" fn GetSystemMetrics(index: c_int) callconv(.winapi) c_int;
pub const SM_CXDRAG: c_int = 68;
pub const VK_RETURN: WPARAM = 0x0D;
pub const VK_ESCAPE: WPARAM = 0x1B;
pub const VK_LEFT: WPARAM = 0x25;
pub const VK_UP: WPARAM = 0x26;
pub const VK_RIGHT: WPARAM = 0x27;
pub const VK_DOWN: WPARAM = 0x28;
pub const VK_PRIOR: WPARAM = 0x21;
pub const VK_NEXT: WPARAM = 0x22;
pub const WM_CANCELMODE: UINT = 0x001F;
pub extern "user32" fn SetParent(child: HWND, parent: ?HWND) callconv(.winapi) ?HWND;
pub extern "user32" fn WindowFromPoint(pt: POINT) callconv(.winapi) ?HWND;
pub extern "user32" fn GetAncestor(hwnd: HWND, flags: UINT) callconv(.winapi) ?HWND;
pub const GA_ROOT: UINT = 2;
pub extern "user32" fn GetTopWindow(hwnd: ?HWND) callconv(.winapi) ?HWND;
pub extern "user32" fn GetWindow(hwnd: HWND, cmd: UINT) callconv(.winapi) ?HWND;
pub const GW_HWNDNEXT: UINT = 2;
pub const GWL_EXSTYLE: c_int = -20;
pub const WS_EX_TOPMOST: DWORD = 0x00000008;
pub const WS_EX_TRANSPARENT: DWORD = 0x00000020;
pub const WS_EX_TOOLWINDOW: DWORD = 0x00000080;
pub const WS_EX_APPWINDOW: DWORD = 0x00040000;
pub const WS_EX_LAYERED: DWORD = 0x00080000;
pub const LWA_ALPHA: DWORD = 0x00000002;
pub extern "dwmapi" fn DwmGetWindowAttribute(hwnd: HWND, attr: DWORD, value: *anyopaque, size: DWORD) callconv(.winapi) HRESULT;
pub const DWMWA_CLOAKED: DWORD = 14;
pub const DWMWA_CLOAK: DWORD = 13;
pub const DWMWA_TRANSITIONS_FORCEDISABLED: DWORD = 3;
pub const SWP_NOREDRAW: UINT = 0x0008;
pub const SWP_NOCOPYBITS: UINT = 0x0100;
pub const SWP_NOSENDCHANGING: UINT = 0x0400;
pub const SM_CYDRAG: c_int = 69;
pub extern "user32" fn ClientToScreen(hwnd: HWND, pt: *POINT) callconv(.winapi) BOOL;
pub extern "user32" fn MonitorFromPoint(pt: POINT, flags: DWORD) callconv(.winapi) ?HMONITOR;
pub extern "user32" fn TrackMouseEvent(tme: *TRACKMOUSEEVENT) callconv(.winapi) BOOL;
pub extern "user32" fn SetCursor(cursor: ?HCURSOR) callconv(.winapi) ?HCURSOR;
pub extern "user32" fn GetKeyState(vk: c_int) callconv(.winapi) i16;
pub extern "kernel32" fn GetModuleHandleW(name: ?LPCWSTR) callconv(.winapi) ?HINSTANCE;

pub const HRESULT = i32;
pub const COLORREF = DWORD;
pub const HKEY = *opaque {};
pub const HMONITOR = *opaque {};

pub const HKEY_CURRENT_USER: HKEY = @ptrFromInt(@as(usize, @bitCast(@as(isize, @as(i32, @bitCast(@as(u32, 0x80000001)))))));
pub const KEY_READ: DWORD = 0x20019;
pub const RRF_RT_REG_SZ: DWORD = 0x00000002;
pub const RRF_RT_REG_DWORD: DWORD = 0x00000010;

pub const WM_SETTINGCHANGE: UINT = 0x001A;
pub const WM_DISPLAYCHANGE: UINT = 0x007E;
pub const SPI_SETWORKAREA: UINT = 0x002F;

pub const GWL_STYLE: c_int = -16;
pub const WS_POPUP: DWORD = 0x80000000;
pub const SW_MAXIMIZE: c_int = 3;
pub const SW_RESTORE: c_int = 9;
pub const SWP_NOSIZE: UINT = 0x0001;
pub const SWP_FRAMECHANGED: UINT = 0x0020;
pub const SWP_NOOWNERZORDER: UINT = 0x0200;
pub const MONITOR_DEFAULTTOPRIMARY: DWORD = 0x00000001;
pub const MONITOR_DEFAULTTONEAREST: DWORD = 0x00000002;

pub const DWMWA_USE_IMMERSIVE_DARK_MODE: DWORD = 20;
pub const DWMWA_BORDER_COLOR: DWORD = 34;
pub const DWMWA_CAPTION_COLOR: DWORD = 35;
pub const DWMWA_TEXT_COLOR: DWORD = 36;
pub const DWMWA_SYSTEMBACKDROP_TYPE: DWORD = 38;
pub const DWMWA_COLOR_DEFAULT: COLORREF = 0xFFFFFFFF;

pub const DWMSBT_AUTO: DWORD = 0;
pub const DWMSBT_NONE: DWORD = 1;
pub const DWMSBT_MAINWINDOW: DWORD = 2;
pub const DWMSBT_TRANSIENTWINDOW: DWORD = 3;
pub const DWMSBT_TABBEDWINDOW: DWORD = 4;

pub const MARGINS = extern struct {
    cxLeftWidth: c_int = 0,
    cxRightWidth: c_int = 0,
    cyTopHeight: c_int = 0,
    cyBottomHeight: c_int = 0,
};

pub const MB_OK: UINT = 0x00000000;
pub const MB_ICONERROR: UINT = 0x00000010;
pub const FLASHW_TRAY: DWORD = 0x00000002;

pub const COINIT_APARTMENTTHREADED: DWORD = 0x2;
pub const COINIT_DISABLE_OLE1DDE: DWORD = 0x4;
pub const CLSCTX_INPROC_SERVER: DWORD = 0x1;
pub const CLSCTX_INPROC_HANDLER: DWORD = 0x2;
pub const CLSCTX_LOCAL_SERVER: DWORD = 0x4;
pub const S_OK: HRESULT = 0;
pub const E_NOINTERFACE: HRESULT = @bitCast(@as(u32, 0x80004002));
pub const INVALID_FILE_ATTRIBUTES: DWORD = 0xFFFF_FFFF;
pub const MOVEFILE_REPLACE_EXISTING: DWORD = 0x00000001;
pub const CREATE_NO_WINDOW: DWORD = 0x08000000;

pub const IID_IUnknown: GUID = .{
    .Data1 = 0x00000000,
    .Data2 = 0x0000,
    .Data3 = 0x0000,
    .Data4 = .{ 0xC0, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x46 },
};

pub const MONITORINFO = extern struct {
    cbSize: DWORD = @sizeOf(MONITORINFO),
    rcMonitor: RECT = .{},
    rcWork: RECT = .{},
    dwFlags: DWORD = 0,
};

pub const WINDOWPLACEMENT = extern struct {
    length: UINT = @sizeOf(WINDOWPLACEMENT),
    flags: UINT = 0,
    showCmd: UINT = 0,
    ptMinPosition: POINT = .{},
    ptMaxPosition: POINT = .{},
    rcNormalPosition: RECT = .{},
};

pub const FLASHWINFO = extern struct {
    cbSize: UINT = @sizeOf(FLASHWINFO),
    hwnd: HWND,
    dwFlags: DWORD,
    uCount: UINT,
    dwTimeout: DWORD = 0,
};

pub extern "user32" fn GetWindowPlacement(hwnd: HWND, wp: *WINDOWPLACEMENT) callconv(.winapi) BOOL;
pub extern "user32" fn SetWindowPlacement(hwnd: HWND, wp: *const WINDOWPLACEMENT) callconv(.winapi) BOOL;
pub extern "user32" fn MonitorFromWindow(hwnd: HWND, flags: DWORD) callconv(.winapi) ?HMONITOR;
pub extern "user32" fn GetMonitorInfoW(monitor: HMONITOR, info: *MONITORINFO) callconv(.winapi) BOOL;
pub extern "user32" fn IsZoomed(hwnd: HWND) callconv(.winapi) BOOL;
pub extern "user32" fn IsIconic(hwnd: HWND) callconv(.winapi) BOOL;
pub extern "user32" fn GetWindowRect(hwnd: HWND, rect: *RECT) callconv(.winapi) BOOL;
pub extern "user32" fn GetDesktopWindow() callconv(.winapi) ?HWND;
pub extern "user32" fn GetForegroundWindow() callconv(.winapi) ?HWND;
pub extern "user32" fn MessageBeep(kind: UINT) callconv(.winapi) BOOL;
pub extern "user32" fn FlashWindowEx(info: *const FLASHWINFO) callconv(.winapi) BOOL;
pub const WDA_NONE: DWORD = 0x00000000;
pub const WDA_MONITOR: DWORD = 0x00000001;
pub const WDA_EXCLUDEFROMCAPTURE: DWORD = 0x00000011;
pub extern "user32" fn SetWindowDisplayAffinity(hwnd: HWND, affinity: DWORD) callconv(.winapi) BOOL;
pub extern "user32" fn GetWindowDisplayAffinity(hwnd: HWND, affinity: *DWORD) callconv(.winapi) BOOL;
pub extern "user32" fn SetLayeredWindowAttributes(hwnd: HWND, cr_key: COLORREF, alpha: u8, flags: DWORD) callconv(.winapi) BOOL;
pub const DWM_BB_ENABLE: DWORD = 0x00000001;
pub const DWM_BB_BLURREGION: DWORD = 0x00000002;
pub const DWM_BLURBEHIND = extern struct {
    dwFlags: DWORD = 0,
    fEnable: BOOL = .FALSE,
    hRgnBlur: ?*anyopaque = null,
    fTransitionOnMaximized: BOOL = .FALSE,
};

pub extern "dwmapi" fn DwmSetWindowAttribute(hwnd: HWND, attr: DWORD, value: *const anyopaque, size: DWORD) callconv(.winapi) HRESULT;
pub extern "dwmapi" fn DwmExtendFrameIntoClientArea(hwnd: HWND, margins: *const MARGINS) callconv(.winapi) HRESULT;
pub extern "dwmapi" fn DwmEnableBlurBehindWindow(hwnd: HWND, blur_behind: *const DWM_BLURBEHIND) callconv(.winapi) HRESULT;
pub extern "dwmapi" fn DwmFlush() callconv(.winapi) HRESULT;
pub extern "gdi32" fn CreateRectRgn(x1: c_int, y1: c_int, x2: c_int, y2: c_int) callconv(.winapi) ?*anyopaque;
pub extern "advapi32" fn RegGetValueW(
    key: HKEY,
    sub_key: ?LPCWSTR,
    value: ?LPCWSTR,
    flags: DWORD,
    kind: ?*DWORD,
    data: ?*anyopaque,
    size: ?*DWORD,
) callconv(.winapi) i32;
pub extern "ole32" fn CoInitializeEx(reserved: ?*anyopaque, coinit: DWORD) callconv(.winapi) HRESULT;
pub extern "ole32" fn CoUninitialize() callconv(.winapi) void;
pub extern "shell32" fn SetCurrentProcessExplicitAppUserModelID(id: LPCWSTR) callconv(.winapi) HRESULT;

pub const HKL = *opaque {};

pub const WM_KEYDOWN: UINT = 0x0100;
pub const WM_KEYUP: UINT = 0x0101;
pub const WM_CHAR: UINT = 0x0102;
pub const WM_DEADCHAR: UINT = 0x0103;
pub const WM_SYSKEYDOWN: UINT = 0x0104;
pub const WM_SYSKEYUP: UINT = 0x0105;
pub const WM_SYSCHAR: UINT = 0x0106;
pub const WM_SYSDEADCHAR: UINT = 0x0107;

pub const VK_SPACE: UINT = 0x20;
pub const VK_SHIFT: UINT = 0x10;
pub const VK_CONTROL: UINT = 0x11;
pub const VK_MENU: UINT = 0x12;
pub const VK_PAUSE: UINT = 0x13;
pub const VK_CAPITAL: UINT = 0x14;
pub const VK_SNAPSHOT: UINT = 0x2C;
pub const VK_LWIN: UINT = 0x5B;
pub const VK_RWIN: UINT = 0x5C;
pub const VK_NUMLOCK: UINT = 0x90;
pub const VK_LSHIFT: UINT = 0xA0;
pub const VK_RSHIFT: UINT = 0xA1;
pub const VK_LCONTROL: UINT = 0xA2;
pub const VK_RCONTROL: UINT = 0xA3;
pub const VK_LMENU: UINT = 0xA4;
pub const VK_RMENU: UINT = 0xA5;

pub const MAPVK_VSC_TO_VK_EX: UINT = 3;
pub const MAPVK_VK_TO_VSC_EX: UINT = 4;
pub const VK_PROCESSKEY: UINT = 0xE5;
pub const VK_PACKET: UINT = 0xE7;
pub const WM_INPUTLANGCHANGE: UINT = 0x0051;
pub const WM_HOTKEY: UINT = 0x0312;
pub const MOD_ALT: UINT = 0x0001;
pub const MOD_CONTROL: UINT = 0x0002;
pub const MOD_SHIFT: UINT = 0x0004;
pub const MOD_WIN: UINT = 0x0008;
pub const MOD_NOREPEAT: UINT = 0x4000;
pub const PM_NOREMOVE: UINT = 0;
pub const PM_REMOVE: UINT = 1;
pub const GWLP_WNDPROC: c_int = -4;
pub const KLF_NOTELLSHELL: UINT = 0x80;

pub extern "user32" fn RegisterHotKey(hwnd: ?HWND, id: c_int, fs_modifiers: UINT, vk: UINT) callconv(.winapi) BOOL;
pub extern "user32" fn UnregisterHotKey(hwnd: ?HWND, id: c_int) callconv(.winapi) BOOL;
pub extern "user32" fn VkKeyScanExW(ch: u16, dwhkl: ?HKL) callconv(.winapi) i16;
pub extern "kernel32" fn GetTickCount64() callconv(.winapi) u64;

pub extern "user32" fn PeekMessageW(msg: *MSG, hwnd: ?HWND, min: UINT, max: UINT, remove: UINT) callconv(.winapi) BOOL;
pub extern "user32" fn GetMessageTime() callconv(.winapi) i32;
pub extern "user32" fn GetKeyboardLayoutList(n: c_int, list: ?[*]?HKL) callconv(.winapi) c_int;
pub extern "user32" fn LoadKeyboardLayoutW(id: LPCWSTR, flags: UINT) callconv(.winapi) ?HKL;
pub extern "user32" fn UnloadKeyboardLayout(hkl: HKL) callconv(.winapi) BOOL;

pub extern "user32" fn GetKeyboardState(state: *[256]u8) callconv(.winapi) BOOL;
pub extern "user32" fn GetKeyboardLayout(thread_id: DWORD) callconv(.winapi) ?HKL;
pub extern "user32" fn MapVirtualKeyExW(code: UINT, map_type: UINT, hkl: ?HKL) callconv(.winapi) UINT;
pub extern "user32" fn ToUnicodeEx(
    vk: UINT,
    scancode: UINT,
    state: *const [256]u8,
    buf: [*]u16,
    buf_len: c_int,
    flags: UINT,
    hkl: ?HKL,
) callconv(.winapi) c_int;

pub const HGLOBAL = *opaque {};
pub const CF_UNICODETEXT: UINT = 13;
pub const CF_HDROP: UINT = 15;
pub const GMEM_MOVEABLE: UINT = 0x0002;

pub extern "user32" fn OpenClipboard(owner: ?HWND) callconv(.winapi) BOOL;
pub extern "user32" fn CloseClipboard() callconv(.winapi) BOOL;
pub extern "user32" fn EmptyClipboard() callconv(.winapi) BOOL;
pub extern "user32" fn GetClipboardData(format: UINT) callconv(.winapi) ?HGLOBAL;
pub extern "user32" fn SetClipboardData(format: UINT, mem: ?HGLOBAL) callconv(.winapi) ?HGLOBAL;
pub extern "user32" fn IsClipboardFormatAvailable(format: UINT) callconv(.winapi) BOOL;
pub extern "user32" fn RegisterClipboardFormatW(format: LPCWSTR) callconv(.winapi) UINT;
pub extern "kernel32" fn GlobalAlloc(flags: UINT, bytes: usize) callconv(.winapi) ?HGLOBAL;
pub extern "kernel32" fn GlobalLock(mem: HGLOBAL) callconv(.winapi) ?*anyopaque;
pub extern "kernel32" fn GlobalUnlock(mem: HGLOBAL) callconv(.winapi) BOOL;
pub extern "kernel32" fn GlobalSize(mem: HGLOBAL) callconv(.winapi) usize;
pub extern "kernel32" fn GlobalFree(mem: HGLOBAL) callconv(.winapi) ?HGLOBAL;
pub extern "kernel32" fn Sleep(ms: DWORD) callconv(.winapi) void;
pub extern "user32" fn EnumClipboardFormats(format: UINT) callconv(.winapi) UINT;

pub const HDC = *opaque {};
pub const HGDIOBJ = *opaque {};
pub const HBITMAP = *opaque {};
pub const HFONT = *opaque {};
pub const HPEN = *opaque {};

pub const SW_HIDE: c_int = 0;
pub const SW_SHOWNA: c_int = 8;
pub const TRANSPARENT: c_int = 1;
pub const SRCCOPY: DWORD = 0x00CC0020;
pub const PS_SOLID: c_int = 0;
pub const DT_LEFT: UINT = 0x00000000;
pub const DT_CENTER: UINT = 0x00000001;
pub const DT_RIGHT: UINT = 0x00000002;
pub const DT_VCENTER: UINT = 0x00000004;
pub const DT_SINGLELINE: UINT = 0x00000020;
pub const DT_NOPREFIX: UINT = 0x00000800;
pub const DT_END_ELLIPSIS: UINT = 0x00008000;
pub const SPI_GETNONCLIENTMETRICS: UINT = 0x0029;

pub const PAINTSTRUCT = extern struct {
    hdc: ?HDC = null,
    fErase: BOOL = .FALSE,
    rcPaint: RECT = .{},
    fRestore: BOOL = .FALSE,
    fIncUpdate: BOOL = .FALSE,
    rgbReserved: [32]u8 = @splat(0),
};

pub const LOGFONTW = extern struct {
    lfHeight: i32 = 0,
    lfWidth: i32 = 0,
    lfEscapement: i32 = 0,
    lfOrientation: i32 = 0,
    lfWeight: i32 = 0,
    lfItalic: u8 = 0,
    lfUnderline: u8 = 0,
    lfStrikeOut: u8 = 0,
    lfCharSet: u8 = 0,
    lfOutPrecision: u8 = 0,
    lfClipPrecision: u8 = 0,
    lfQuality: u8 = 0,
    lfPitchAndFamily: u8 = 0,
    lfFaceName: [32]u16 = @splat(0),
};

pub const NONCLIENTMETRICSW = extern struct {
    cbSize: UINT = @sizeOf(NONCLIENTMETRICSW),
    iBorderWidth: c_int = 0,
    iScrollWidth: c_int = 0,
    iScrollHeight: c_int = 0,
    iCaptionWidth: c_int = 0,
    iCaptionHeight: c_int = 0,
    lfCaptionFont: LOGFONTW = .{},
    iSmCaptionWidth: c_int = 0,
    iSmCaptionHeight: c_int = 0,
    lfSmCaptionFont: LOGFONTW = .{},
    iMenuWidth: c_int = 0,
    iMenuHeight: c_int = 0,
    lfMenuFont: LOGFONTW = .{},
    lfStatusFont: LOGFONTW = .{},
    lfMessageFont: LOGFONTW = .{},
    iPaddedBorderWidth: c_int = 0,
};

pub extern "user32" fn BeginPaint(hwnd: HWND, ps: *PAINTSTRUCT) callconv(.winapi) ?HDC;
pub extern "user32" fn EndPaint(hwnd: HWND, ps: *const PAINTSTRUCT) callconv(.winapi) BOOL;
pub extern "user32" fn InvalidateRect(hwnd: ?HWND, rect: ?*const RECT, erase: BOOL) callconv(.winapi) BOOL;
pub extern "user32" fn FillRect(hdc: HDC, rect: *const RECT, brush: HBRUSH) callconv(.winapi) c_int;
pub extern "user32" fn DrawTextW(hdc: HDC, text: [*]const u16, len: c_int, rect: *RECT, format: UINT) callconv(.winapi) c_int;
pub extern "user32" fn IsWindowVisible(hwnd: HWND) callconv(.winapi) BOOL;
pub extern "user32" fn SystemParametersInfoForDpi(action: UINT, param: UINT, pv: ?*anyopaque, win_ini: UINT, dpi: UINT) callconv(.winapi) BOOL;
pub extern "gdi32" fn CreateCompatibleDC(hdc: ?HDC) callconv(.winapi) ?HDC;
pub extern "gdi32" fn CreateCompatibleBitmap(hdc: HDC, w: c_int, h: c_int) callconv(.winapi) ?HBITMAP;
pub extern "gdi32" fn SelectObject(hdc: HDC, obj: *anyopaque) callconv(.winapi) ?HGDIOBJ;
pub extern "gdi32" fn DeleteObject(obj: *anyopaque) callconv(.winapi) BOOL;
pub extern "gdi32" fn DeleteDC(hdc: HDC) callconv(.winapi) BOOL;
pub extern "gdi32" fn BitBlt(dst: HDC, x: c_int, y: c_int, w: c_int, h: c_int, src: ?HDC, sx: c_int, sy: c_int, rop: DWORD) callconv(.winapi) BOOL;
pub const DC_BRUSH: c_int = 18;
pub const DC_PEN: c_int = 19;

pub extern "gdi32" fn CreateSolidBrush(color: COLORREF) callconv(.winapi) ?HBRUSH;
pub extern "gdi32" fn CreatePen(style: c_int, width: c_int, color: COLORREF) callconv(.winapi) ?HPEN;
pub extern "gdi32" fn GetStockObject(index: c_int) callconv(.winapi) ?HGDIOBJ;
pub extern "gdi32" fn SetDCBrushColor(hdc: HDC, color: COLORREF) callconv(.winapi) COLORREF;
pub extern "gdi32" fn SetDCPenColor(hdc: HDC, color: COLORREF) callconv(.winapi) COLORREF;
pub extern "gdi32" fn CreateFontIndirectW(lf: *const LOGFONTW) callconv(.winapi) ?HFONT;
pub extern "gdi32" fn SetBkMode(hdc: HDC, mode: c_int) callconv(.winapi) c_int;
pub extern "gdi32" fn SetBkColor(hdc: HDC, color: COLORREF) callconv(.winapi) COLORREF;
pub extern "gdi32" fn SetTextColor(hdc: HDC, color: COLORREF) callconv(.winapi) COLORREF;
pub extern "gdi32" fn MoveToEx(hdc: HDC, x: c_int, y: c_int, prev: ?*POINT) callconv(.winapi) BOOL;
pub extern "gdi32" fn LineTo(hdc: HDC, x: c_int, y: c_int) callconv(.winapi) BOOL;

pub const HDWP = *opaque {};
pub const SWP_SHOWWINDOW: UINT = 0x0040;
pub const SWP_HIDEWINDOW: UINT = 0x0080;
pub extern "user32" fn BeginDeferWindowPos(count: c_int) callconv(.winapi) ?HDWP;
pub extern "user32" fn DeferWindowPos(hdwp: HDWP, hwnd: HWND, after: ?HWND, x: c_int, y: c_int, cx: c_int, cy: c_int, flags: UINT) callconv(.winapi) ?HDWP;
pub extern "user32" fn EndDeferWindowPos(hdwp: HDWP) callconv(.winapi) BOOL;
pub extern "user32" fn GetCursorPos(pt: *POINT) callconv(.winapi) BOOL;
pub extern "user32" fn ScreenToClient(hwnd: HWND, pt: *POINT) callconv(.winapi) BOOL;
pub extern "user32" fn CreatePopupMenu() callconv(.winapi) ?HMENU;
pub extern "user32" fn DestroyMenu(menu: HMENU) callconv(.winapi) BOOL;
pub extern "user32" fn AppendMenuW(menu: HMENU, flags: UINT, id: UINT_PTR, item: ?LPCWSTR) callconv(.winapi) BOOL;
pub extern "user32" fn TrackPopupMenuEx(menu: HMENU, flags: UINT, x: c_int, y: c_int, hwnd: HWND, params: ?*const anyopaque) callconv(.winapi) BOOL;

pub const POINTL = extern struct {
    x: i32 = 0,
    y: i32 = 0,
};

pub const DVASPECT_CONTENT: DWORD = 1;
pub const TYMED_HGLOBAL: DWORD = 1;
pub const DROPEFFECT_NONE: DWORD = 0;
pub const DROPEFFECT_COPY: DWORD = 1;

pub const FORMATETC = extern struct {
    cfFormat: u16,
    ptd: ?*anyopaque = null,
    dwAspect: DWORD = DVASPECT_CONTENT,
    lindex: i32 = -1,
    tymed: DWORD = TYMED_HGLOBAL,
};

pub const STGMEDIUM = extern struct {
    tymed: DWORD = 0,
    hGlobal: ?HGLOBAL = null,
    pUnkForRelease: ?*anyopaque = null,
};

pub const HDROP = *opaque {};

pub extern "ole32" fn OleInitialize(reserved: ?*anyopaque) callconv(.winapi) HRESULT;
pub extern "ole32" fn OleUninitialize() callconv(.winapi) void;
pub extern "ole32" fn RegisterDragDrop(hwnd: HWND, drop_target: *anyopaque) callconv(.winapi) HRESULT;
pub extern "ole32" fn RevokeDragDrop(hwnd: HWND) callconv(.winapi) HRESULT;
pub extern "ole32" fn ReleaseStgMedium(medium: *STGMEDIUM) callconv(.winapi) void;
pub extern "shell32" fn DragQueryFileW(hdrop: HDROP, index: UINT, buf: ?[*]u16, cch: UINT) callconv(.winapi) UINT;

pub const HMODULE = *opaque {};
pub const FARPROC = *const anyopaque;
pub const LOAD_LIBRARY_SEARCH_SYSTEM32: DWORD = 0x00000800;

pub extern "kernel32" fn LoadLibraryExW(name: LPCWSTR, file: ?*anyopaque, flags: DWORD) callconv(.winapi) ?HMODULE;
pub extern "kernel32" fn FreeLibrary(module: HMODULE) callconv(.winapi) BOOL;
pub extern "kernel32" fn GetProcAddress(module: HMODULE, proc_name: [*:0]const u8) callconv(.winapi) ?FARPROC;

pub const HPOWERNOTIFY = *opaque {};
pub const WM_POWERBROADCAST: UINT = 0x0218;
pub const PBT_APMSUSPEND: WPARAM = 0x0004;
pub const PBT_APMRESUMESUSPEND: WPARAM = 0x0007;
pub const PBT_APMRESUMEAUTOMATIC: WPARAM = 0x0012;
pub const PBT_POWERSETTINGCHANGE: WPARAM = 0x8013;
pub const DEVICE_NOTIFY_WINDOW_HANDLE: DWORD = 0x00000000;

pub const POWERBROADCAST_SETTING = extern struct {
    PowerSetting: windows.GUID,
    DataLength: DWORD,
    Data: [1]u8,
};

pub const GUID_CONSOLE_DISPLAY_STATE: windows.GUID = .{
    .Data1 = 0x6FE69556,
    .Data2 = 0x704A,
    .Data3 = 0x47A0,
    .Data4 = .{ 0x8F, 0x24, 0xC2, 0x8D, 0x93, 0x6F, 0xDA, 0x47 },
};

pub extern "user32" fn RegisterPowerSettingNotification(
    recipient: HWND,
    guid: *const windows.GUID,
    flags: DWORD,
) callconv(.winapi) ?HPOWERNOTIFY;
pub extern "user32" fn UnregisterPowerSettingNotification(handle: HPOWERNOTIFY) callconv(.winapi) BOOL;

pub const DLGPROC = *const fn (HWND, UINT, WPARAM, LPARAM) callconv(.winapi) isize;

pub extern "ole32" fn CoCreateInstance(
    rclsid: *const GUID,
    outer: ?*anyopaque,
    clsctx: DWORD,
    riid: *const GUID,
    ppv: *?*anyopaque,
) callconv(.winapi) HRESULT;
pub extern "ole32" fn CoTaskMemFree(pv: ?*anyopaque) callconv(.winapi) void;

pub extern "advapi32" fn RegOpenKeyExW(
    key: HKEY,
    sub_key: ?LPCWSTR,
    options: DWORD,
    sam_desired: DWORD,
    result: *?HKEY,
) callconv(.winapi) i32;
pub extern "advapi32" fn RegEnumKeyExW(
    key: HKEY,
    index: DWORD,
    name: [*]u16,
    name_len: *DWORD,
    reserved: ?*DWORD,
    class: ?[*]u16,
    class_len: ?*DWORD,
    last_write_time: ?*anyopaque,
) callconv(.winapi) i32;
pub extern "advapi32" fn RegCloseKey(key: HKEY) callconv(.winapi) i32;

pub extern "shell32" fn ShellExecuteW(
    hwnd: ?HWND,
    op: ?LPCWSTR,
    file: LPCWSTR,
    params: ?LPCWSTR,
    dir: ?LPCWSTR,
    show: c_int,
) callconv(.winapi) ?HINSTANCE;
pub extern "shell32" fn FindExecutableW(file: LPCWSTR, dir: ?LPCWSTR, result: [*]u16) callconv(.winapi) ?HINSTANCE;
pub extern "shell32" fn Shell_NotifyIconW(message: DWORD, data: *anyopaque) callconv(.winapi) BOOL;

pub extern "kernel32" fn LoadLibraryW(name: LPCWSTR) callconv(.winapi) ?HMODULE;
pub extern "kernel32" fn CreateDirectoryW(path: LPCWSTR, security: ?*anyopaque) callconv(.winapi) BOOL;
pub extern "kernel32" fn DeleteFileW(path: LPCWSTR) callconv(.winapi) BOOL;
pub extern "kernel32" fn MoveFileExW(existing: LPCWSTR, new: ?LPCWSTR, flags: DWORD) callconv(.winapi) BOOL;
pub extern "kernel32" fn GetSystemDirectoryW(buf: [*]u16, size: UINT) callconv(.winapi) UINT;
pub extern "kernel32" fn GetFileAttributesW(name: LPCWSTR) callconv(.winapi) DWORD;

pub extern "user32" fn FindWindowExW(
    parent: ?HWND,
    child_after: ?HWND,
    class: ?LPCWSTR,
    window: ?LPCWSTR,
) callconv(.winapi) ?HWND;
pub extern "user32" fn SendMessageTimeoutW(
    hwnd: HWND,
    msg: UINT,
    wparam: WPARAM,
    lparam: LPARAM,
    flags: UINT,
    timeout: UINT,
    result: ?*usize,
) callconv(.winapi) LRESULT;
pub extern "user32" fn AllowSetForegroundWindow(pid: DWORD) callconv(.winapi) BOOL;
pub extern "user32" fn GetWindowThreadProcessId(hwnd: HWND, pid: ?*DWORD) callconv(.winapi) DWORD;
pub extern "user32" fn DialogBoxIndirectParamW(
    instance: ?HINSTANCE,
    template: *const anyopaque,
    owner: ?HWND,
    proc: DLGPROC,
    param: LPARAM,
) callconv(.winapi) isize;
pub extern "user32" fn EndDialog(hwnd: HWND, result: isize) callconv(.winapi) BOOL;
pub extern "user32" fn GetDlgItem(hwnd: HWND, id: c_int) callconv(.winapi) ?HWND;

pub fn scaleDpi(v: i32, dpi: UINT) i32 {
    return @intCast(@divTrunc(v * @as(i32, @intCast(dpi)), 96));
}

pub fn xFromLparam(lparam: LPARAM) i32 {
    const x: i16 = @bitCast(loword(lparam));
    return x;
}

pub fn yFromLparam(lparam: LPARAM) i32 {
    const y: i16 = @bitCast(hiword(lparam));
    return y;
}

pub fn pointFromLparam(lparam: LPARAM) POINT {
    return .{ .x = xFromLparam(lparam), .y = yFromLparam(lparam) };
}

pub fn rectContains(r: RECT, x: i32, y: i32) bool {
    return x >= r.left and x < r.right and y >= r.top and y < r.bottom;
}

pub fn rectEql(a: RECT, b: RECT) bool {
    return a.left == b.left and a.top == b.top and a.right == b.right and a.bottom == b.bottom;
}

pub fn userData(comptime T: type, hwnd: HWND) ?*T {
    const ptr: usize = @bitCast(GetWindowLongPtrW(hwnd, GWLP_USERDATA));
    if (ptr == 0) return null;
    return @ptrFromInt(ptr);
}

pub fn initUserData(comptime T: type, hwnd: HWND, lparam: LPARAM) *T {
    const cs: *const CREATESTRUCTW = @ptrFromInt(@as(usize, @bitCast(lparam)));
    const self: *T = @ptrCast(@alignCast(cs.lpCreateParams.?));
    _ = SetWindowLongPtrW(hwnd, GWLP_USERDATA, @bitCast(@intFromPtr(self)));
    return self;
}

/// Fill a rectangle with a solid color using Windows' stock `DC_BRUSH`,
/// avoiding per-call `CreateSolidBrush` / `DeleteObject` kernel GDI churn.
pub fn fillRectColor(hdc: HDC, rect: RECT, color: COLORREF) void {
    const brush: HBRUSH = @ptrCast(GetStockObject(DC_BRUSH) orelse return);
    _ = SetDCBrushColor(hdc, color);
    _ = FillRect(hdc, &rect, brush);
}

pub fn drawRectBorder(hdc: HDC, r: RECT, color: COLORREF) void {
    const pen: HPEN = @ptrCast(GetStockObject(DC_PEN) orelse return);
    const old = SelectObject(hdc, pen);
    defer if (old) |o| {
        _ = SelectObject(hdc, o);
    };
    _ = SetDCPenColor(hdc, color);
    _ = MoveToEx(hdc, r.left, r.top, null);
    _ = LineTo(hdc, r.right - 1, r.top);
    _ = LineTo(hdc, r.right - 1, r.bottom - 1);
    _ = LineTo(hdc, r.left, r.bottom - 1);
    _ = LineTo(hdc, r.left, r.top);
}

pub fn drawLine(hdc: HDC, color: COLORREF, width: c_int, x0: i32, y0: i32, x1: i32, y1: i32) void {
    if (width <= 1) {
        const pen: HPEN = @ptrCast(GetStockObject(DC_PEN) orelse return);
        const old = SelectObject(hdc, pen);
        defer if (old) |o| {
            _ = SelectObject(hdc, o);
        };
        _ = SetDCPenColor(hdc, color);
        _ = MoveToEx(hdc, x0, y0, null);
        _ = LineTo(hdc, x1, y1);
        return;
    }
    const pen = CreatePen(PS_SOLID, width, color) orelse return;
    defer _ = DeleteObject(pen);
    const old = SelectObject(hdc, pen);
    defer if (old) |o| {
        _ = SelectObject(hdc, o);
    };
    _ = MoveToEx(hdc, x0, y0, null);
    _ = LineTo(hdc, x1, y1);
}

pub fn drawCrossGlyph(hdc: HDC, r: RECT, color: COLORREF, size: i32, plus: bool) void {
    const cx = @divTrunc(r.left + r.right, 2);
    const cy = @divTrunc(r.top + r.bottom, 2);
    const half = @divTrunc(size, 2);
    const width: c_int = @max(1, @divTrunc(size, 8));
    const owned_pen: ?HPEN = if (width > 1) CreatePen(PS_SOLID, width, color) else null;
    defer if (owned_pen) |p| {
        _ = DeleteObject(p);
    };
    const pen: HPEN = owned_pen orelse @ptrCast(GetStockObject(DC_PEN) orelse return);
    const old = SelectObject(hdc, pen);
    defer if (old) |o| {
        _ = SelectObject(hdc, o);
    };
    if (owned_pen == null) _ = SetDCPenColor(hdc, color);
    if (plus) {
        _ = MoveToEx(hdc, cx - half, cy, null);
        _ = LineTo(hdc, cx + half + 1, cy);
        _ = MoveToEx(hdc, cx, cy - half, null);
        _ = LineTo(hdc, cx, cy + half + 1);
    } else {
        _ = MoveToEx(hdc, cx - half, cy - half, null);
        _ = LineTo(hdc, cx + half + 1, cy + half + 1);
        _ = MoveToEx(hdc, cx + half, cy - half, null);
        _ = LineTo(hdc, cx - half - 1, cy + half + 1);
    }
}

/// Reusable offscreen GDI backbuffer that only recreates its bitmap when the
/// target dimensions change. Call `release()` on hide/destroy to return memory.
pub const Backbuffer = struct {
    dc: ?HDC = null,
    bmp: ?HBITMAP = null,
    old_bmp: ?HGDIOBJ = null,
    w: i32 = 0,
    h: i32 = 0,

    pub fn acquire(self: *Backbuffer, hdc: HDC, w: i32, h: i32) ?HDC {
        if (w <= 0 or h <= 0) return null;
        if (self.dc == null or self.bmp == null or self.w != w or self.h != h) {
            self.release();
            const mem = CreateCompatibleDC(hdc) orelse return null;
            const bmp = CreateCompatibleBitmap(hdc, w, h) orelse {
                _ = DeleteDC(mem);
                return null;
            };
            self.old_bmp = SelectObject(mem, bmp);
            self.dc = mem;
            self.bmp = bmp;
            self.w = w;
            self.h = h;
        }
        return self.dc;
    }

    pub fn release(self: *Backbuffer) void {
        if (self.dc) |mem| {
            if (self.old_bmp) |old| _ = SelectObject(mem, old);
            _ = DeleteDC(mem);
        }
        if (self.bmp) |bmp| _ = DeleteObject(bmp);
        self.* = .{};
    }
};

/// Return the longest valid UTF-8 prefix of `text` of at most `max_bytes` bytes
/// without splitting a multi-byte UTF-8 sequence.
pub fn utf8SafePrefix(text: []const u8, max_bytes: usize) []const u8 {
    if (text.len <= max_bytes) return text;
    var end = max_bytes;
    while (end > 0 and (text[end] & 0xC0) == 0x80) : (end -= 1) {}
    return text[0..end];
}

/// Draw UTF-8 text via a stack UTF-16LE buffer, avoiding per-paint heap allocations.
pub fn drawUtf8Text(hdc: HDC, text: []const u8, rect: *RECT, format: UINT) void {
    if (text.len == 0) return;
    var wide_buf: [512]u16 = undefined;
    // Each UTF-8 byte produces at most 1 UTF-16 code unit (1..3-byte UTF-8 -> 1 u16; 4-byte -> 2 u16).
    const prefix = utf8SafePrefix(text, wide_buf.len);
    const wide_len = std.unicode.utf8ToUtf16Le(&wide_buf, prefix) catch return;
    if (wide_len == 0) return;
    _ = DrawTextW(hdc, &wide_buf, @intCast(wide_len), rect, format);
}

/// Cached solid HBRUSH for `WM_CTLCOLOREDIT` that only recreates the GDI brush
/// when the background color actually changes.
pub const BrushCache = struct {
    brush: ?HBRUSH = null,
    color: COLORREF = 0,

    pub fn get(self: *BrushCache, color: COLORREF) ?HBRUSH {
        if (self.brush != null and self.color == color) return self.brush;
        if (self.brush) |old| _ = DeleteObject(old);
        self.brush = CreateSolidBrush(color);
        self.color = color;
        return self.brush;
    }

    pub fn deinit(self: *BrushCache) void {
        if (self.brush) |old| _ = DeleteObject(old);
        self.* = .{};
    }
};

pub fn getWindowTextUtf8(alloc: std.mem.Allocator, hwnd: HWND) ![:0]u8 {
    const len: usize = @intCast(@max(0, GetWindowTextLengthW(hwnd)));
    if (len == 0) return try alloc.dupeSentinel(u8, "", 0);
    const wide = try alloc.allocSentinel(u16, len, 0);
    defer alloc.free(wide);
    const n: usize = @intCast(@max(0, GetWindowTextW(hwnd, wide.ptr, @intCast(len + 1))));
    return try std.unicode.utf16LeToUtf8AllocZ(alloc, wide[0..n]);
}

pub fn trackMouseLeave(hwnd: ?HWND, tracking: *bool) void {
    if (tracking.*) return;
    var tme: TRACKMOUSEEVENT = .{ .dwFlags = TME_LEAVE, .hwndTrack = hwnd };
    if (TrackMouseEvent(&tme).toBool()) tracking.* = true;
}

pub fn handleCtlColorEdit(
    hdc: HDC,
    text_color: COLORREF,
    bg_color: COLORREF,
    cache: *BrushCache,
) LRESULT {
    _ = SetTextColor(hdc, text_color);
    _ = SetBkColor(hdc, bg_color);
    return @bitCast(@intFromPtr(cache.get(bg_color)));
}

pub fn isSuppressedEditChar(wparam: WPARAM) bool {
    return wparam == VK_RETURN or wparam == VK_ESCAPE;
}

test "utf8SafePrefix respects multi-byte boundaries" {
    const testing = std.testing;
    try testing.expectEqualStrings("hello", utf8SafePrefix("hello", 10));
    try testing.expectEqualStrings("hel", utf8SafePrefix("hello", 3));
    // "a—b" = 'a' (1) + '—' (3 bytes: E2 80 94) + 'b' (1)
    try testing.expectEqualStrings("a", utf8SafePrefix("a—b", 2));
    try testing.expectEqualStrings("a", utf8SafePrefix("a—b", 3));
    try testing.expectEqualStrings("a—", utf8SafePrefix("a—b", 4));
    try testing.expectEqualStrings("", utf8SafePrefix("—", 1));
    try testing.expectEqualStrings("", utf8SafePrefix("", 10));
}

test "rectEql compares all four edges" {
    const testing = std.testing;
    const a: RECT = .{ .left = 1, .top = 2, .right = 100, .bottom = 50 };
    try testing.expect(rectEql(a, .{ .left = 1, .top = 2, .right = 100, .bottom = 50 }));
    try testing.expect(!rectEql(a, .{ .left = 0, .top = 2, .right = 100, .bottom = 50 }));
    try testing.expect(!rectEql(a, .{ .left = 1, .top = 2, .right = 101, .bottom = 50 }));
}
