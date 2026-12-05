//! D3D11 / DXGI Flip-Model + Microsoft WARP Software Fallback Presenter.
//! Provides zero-dependency Zig COM vtable bindings for ID3D11Device,
//! ID3D11DeviceContext, IDXGISwapChain1, and WGL_NV_DX_interop2.
//!
//! Modes (selected via GHOSTTY_WIN32_PRESENTER=wgl|d3d11|warp or automatic):
//! - Hardware D3D11 + WGL_NV_DX_interop2 shared texture when supported
//! - Microsoft WARP software rasterizer (D3D_DRIVER_TYPE_WARP) for GPU-less
//!   VMs, Windows Sandbox, and Remote Desktop (RDP) sessions.

const std = @import("std");
const builtin = @import("builtin");
const windows = @import("../../os/windows.zig");

const log = std.log.scoped(.d3d11_presenter);

pub const HRESULT = c_long;
pub const UINT = u32;
pub const DWORD = u32;
pub const BOOL = windows.BOOL;
pub const HWND = std.os.windows.HWND;
pub const HANDLE = windows.HANDLE;
pub const HMODULE = windows.HMODULE;
pub const GUID = windows.GUID;

pub const IID_IDXGIDevice = GUID{
    .Data1 = 0x54ec77fa,
    .Data2 = 0x1377,
    .Data3 = 0x44e6,
    .Data4 = .{ 0x8c, 0x32, 0x88, 0xfd, 0x5f, 0x44, 0xc8, 0x4c },
};

pub const IID_IDXGIFactory2 = GUID{
    .Data1 = 0x50c83a1c,
    .Data2 = 0xe072,
    .Data3 = 0x4c48,
    .Data4 = .{ 0x87, 0xb0, 0x36, 0x30, 0xfa, 0x36, 0xa6, 0xd0 },
};

pub const IID_ID3D11Texture2D = GUID{
    .Data1 = 0x6f15aaf2,
    .Data2 = 0xd208,
    .Data3 = 0x4e89,
    .Data4 = .{ 0x9a, 0xb4, 0x48, 0x95, 0x35, 0xd3, 0x4f, 0x9c },
};

pub const D3D_DRIVER_TYPE_UNKNOWN: u32 = 0;
pub const D3D_DRIVER_TYPE_HARDWARE: u32 = 1;
pub const D3D_DRIVER_TYPE_WARP: u32 = 5;

pub const D3D_FEATURE_LEVEL_11_1: u32 = 0xb100;
pub const D3D_FEATURE_LEVEL_11_0: u32 = 0xb000;
pub const D3D_FEATURE_LEVEL_10_1: u32 = 0xa100;
pub const D3D_FEATURE_LEVEL_10_0: u32 = 0xa000;

pub const D3D11_SDK_VERSION: u32 = 7;
pub const D3D11_CREATE_DEVICE_BGRA_SUPPORT: u32 = 0x20;
pub const D3D11_USAGE_DEFAULT: u32 = 0;
pub const D3D11_BIND_SHADER_RESOURCE: u32 = 0x8;
pub const D3D11_BIND_RENDER_TARGET: u32 = 0x20;

pub const DXGI_FORMAT_R8G8B8A8_UNORM: u32 = 28;
pub const DXGI_FORMAT_B8G8R8A8_UNORM: u32 = 87;
pub const DXGI_USAGE_RENDER_TARGET_OUTPUT: u32 = 0x20;
pub const DXGI_SCALING_STRETCH: u32 = 0;
pub const DXGI_SWAP_EFFECT_FLIP_DISCARD: u32 = 4;
pub const DXGI_ALPHA_MODE_IGNORE: u32 = 3;

pub const DXGI_SAMPLE_DESC = extern struct {
    Count: u32 = 1,
    Quality: u32 = 0,
};

pub const D3D11_TEXTURE2D_DESC = extern struct {
    Width: u32,
    Height: u32,
    MipLevels: u32 = 1,
    ArraySize: u32 = 1,
    Format: u32 = DXGI_FORMAT_B8G8R8A8_UNORM,
    SampleDesc: DXGI_SAMPLE_DESC = .{},
    Usage: u32 = D3D11_USAGE_DEFAULT,
    BindFlags: u32 = D3D11_BIND_SHADER_RESOURCE | D3D11_BIND_RENDER_TARGET,
    CPUAccessFlags: u32 = 0,
    MiscFlags: u32 = 0,
};

pub const DXGI_SWAP_CHAIN_DESC1 = extern struct {
    Width: u32 = 0,
    Height: u32 = 0,
    Format: u32 = DXGI_FORMAT_B8G8R8A8_UNORM,
    Stereo: BOOL = .FALSE,
    SampleDesc: DXGI_SAMPLE_DESC = .{},
    BufferUsage: u32 = DXGI_USAGE_RENDER_TARGET_OUTPUT,
    BufferCount: u32 = 2,
    Scaling: u32 = DXGI_SCALING_STRETCH,
    SwapEffect: u32 = DXGI_SWAP_EFFECT_FLIP_DISCARD,
    AlphaMode: u32 = DXGI_ALPHA_MODE_IGNORE,
    Flags: u32 = 0,
};

pub const D3D11_BOX = extern struct {
    left: u32,
    top: u32,
    front: u32 = 0,
    right: u32,
    bottom: u32,
    back: u32 = 1,
};

pub const IUnknown = extern struct {
    vtable: *const VTable,

    pub const VTable = extern struct {
        QueryInterface: *const fn (*IUnknown, *const GUID, *?*anyopaque) callconv(.winapi) HRESULT,
        AddRef: *const fn (*IUnknown) callconv(.winapi) u32,
        Release: *const fn (*IUnknown) callconv(.winapi) u32,
    };

    pub fn release(self: *IUnknown) void {
        _ = self.vtable.Release(self);
    }
};

pub const IDXGIAdapter = extern struct {
    vtable: *const VTable,

    pub const VTable = extern struct {
        QueryInterface: *const fn (*IDXGIAdapter, *const GUID, *?*anyopaque) callconv(.winapi) HRESULT,
        AddRef: *const fn (*IDXGIAdapter) callconv(.winapi) u32,
        Release: *const fn (*IDXGIAdapter) callconv(.winapi) u32,
        SetPrivateData: *const anyopaque,
        SetPrivateDataInterface: *const anyopaque,
        GetPrivateData: *const anyopaque,
        GetParent: *const fn (*IDXGIAdapter, *const GUID, *?*anyopaque) callconv(.winapi) HRESULT,
    };

    pub fn release(self: *IDXGIAdapter) void {
        _ = self.vtable.Release(self);
    }
};

pub const IDXGIDevice = extern struct {
    vtable: *const VTable,

    pub const VTable = extern struct {
        QueryInterface: *const fn (*IDXGIDevice, *const GUID, *?*anyopaque) callconv(.winapi) HRESULT,
        AddRef: *const fn (*IDXGIDevice) callconv(.winapi) u32,
        Release: *const fn (*IDXGIDevice) callconv(.winapi) u32,
        SetPrivateData: *const anyopaque,
        SetPrivateDataInterface: *const anyopaque,
        GetPrivateData: *const anyopaque,
        GetParent: *const anyopaque,
        GetAdapter: *const fn (*IDXGIDevice, *?*IDXGIAdapter) callconv(.winapi) HRESULT,
    };

    pub fn release(self: *IDXGIDevice) void {
        _ = self.vtable.Release(self);
    }
};

pub const IDXGISwapChain1 = extern struct {
    vtable: *const VTable,

    pub const VTable = extern struct {
        // IUnknown (0..2)
        QueryInterface: *const fn (*IDXGISwapChain1, *const GUID, *?*anyopaque) callconv(.winapi) HRESULT,
        AddRef: *const fn (*IDXGISwapChain1) callconv(.winapi) u32,
        Release: *const fn (*IDXGISwapChain1) callconv(.winapi) u32,
        // IDXGIObject (3..6)
        SetPrivateData: *const anyopaque,
        SetPrivateDataInterface: *const anyopaque,
        GetPrivateData: *const anyopaque,
        GetParent: *const anyopaque,
        // IDXGIDeviceSubObject (7)
        GetDevice: *const anyopaque,
        // IDXGISwapChain (8..17)
        Present: *const fn (*IDXGISwapChain1, u32, u32) callconv(.winapi) HRESULT,
        GetBuffer: *const fn (*IDXGISwapChain1, u32, *const GUID, *?*anyopaque) callconv(.winapi) HRESULT,
        SetFullscreenState: *const anyopaque,
        GetFullscreenState: *const anyopaque,
        GetDesc: *const anyopaque,
        ResizeBuffers: *const fn (*IDXGISwapChain1, u32, u32, u32, u32, u32) callconv(.winapi) HRESULT,
        ResizeTarget: *const anyopaque,
        GetContainingOutput: *const anyopaque,
        GetFrameStatistics: *const anyopaque,
        GetLastPresentCount: *const anyopaque,
    };

    pub fn release(self: *IDXGISwapChain1) void {
        _ = self.vtable.Release(self);
    }
};

pub const IDXGIFactory2 = extern struct {
    vtable: *const VTable,

    pub const VTable = extern struct {
        // IUnknown (0..2)
        QueryInterface: *const fn (*IDXGIFactory2, *const GUID, *?*anyopaque) callconv(.winapi) HRESULT,
        AddRef: *const fn (*IDXGIFactory2) callconv(.winapi) u32,
        Release: *const fn (*IDXGIFactory2) callconv(.winapi) u32,
        // IDXGIObject (3..6)
        SetPrivateData: *const anyopaque,
        SetPrivateDataInterface: *const anyopaque,
        GetPrivateData: *const anyopaque,
        GetParent: *const anyopaque,
        // IDXGIFactory (7..11)
        EnumAdapters: *const anyopaque,
        MakeWindowAssociation: *const anyopaque,
        GetWindowAssociation: *const anyopaque,
        CreateSwapChain: *const anyopaque,
        CreateSoftwareAdapter: *const anyopaque,
        // IDXGIFactory1 (12..13)
        EnumAdapters1: *const anyopaque,
        IsCurrent: *const anyopaque,
        // IDXGIFactory2 (14..15)
        IsWindowedStereoEnabled: *const anyopaque,
        CreateSwapChainForHwnd: *const fn (
            *IDXGIFactory2,
            *anyopaque,
            HWND,
            *const DXGI_SWAP_CHAIN_DESC1,
            ?*const anyopaque,
            ?*anyopaque,
            *?*IDXGISwapChain1,
        ) callconv(.winapi) HRESULT,
    };

    pub fn release(self: *IDXGIFactory2) void {
        _ = self.vtable.Release(self);
    }
};

pub const ID3D11Device = extern struct {
    vtable: *const VTable,

    pub const VTable = extern struct {
        QueryInterface: *const fn (*ID3D11Device, *const GUID, *?*anyopaque) callconv(.winapi) HRESULT,
        AddRef: *const fn (*ID3D11Device) callconv(.winapi) u32,
        Release: *const fn (*ID3D11Device) callconv(.winapi) u32,
        CreateBuffer: *const anyopaque,
        CreateTexture1D: *const anyopaque,
        CreateTexture2D: *const fn (
            *ID3D11Device,
            *const D3D11_TEXTURE2D_DESC,
            ?*const anyopaque,
            *?*IUnknown,
        ) callconv(.winapi) HRESULT,
    };

    pub fn release(self: *ID3D11Device) void {
        _ = self.vtable.Release(self);
    }
};

pub const ID3D11DeviceContext = extern struct {
    vtable: *const VTable,

    pub const VTable = extern struct {
        // IUnknown (0..2)
        QueryInterface: *const fn (*ID3D11DeviceContext, *const GUID, *?*anyopaque) callconv(.winapi) HRESULT,
        AddRef: *const fn (*ID3D11DeviceContext) callconv(.winapi) u32,
        Release: *const fn (*ID3D11DeviceContext) callconv(.winapi) u32,
        // ID3D11DeviceChild (3..6)
        GetDevice: *const anyopaque,
        GetPrivateData: *const anyopaque,
        SetPrivateData: *const anyopaque,
        SetPrivateDataInterface: *const anyopaque,
        // ID3D11DeviceContext (7..48)
        VSSetConstantBuffers: *const anyopaque,
        PSSetShaderResources: *const anyopaque,
        PSSetShader: *const anyopaque,
        PSSetSamplers: *const anyopaque,
        VSSetShader: *const anyopaque,
        DrawIndexed: *const anyopaque,
        Draw: *const anyopaque,
        Map: *const anyopaque,
        Unmap: *const anyopaque,
        PSSetConstantBuffers: *const anyopaque,
        IASetInputLayout: *const anyopaque,
        IASetVertexBuffers: *const anyopaque,
        IASetIndexBuffer: *const anyopaque,
        DrawIndexedInstanced: *const anyopaque,
        DrawInstanced: *const anyopaque,
        GSSetConstantBuffers: *const anyopaque,
        GSSetShader: *const anyopaque,
        IASetPrimitiveTopology: *const anyopaque,
        VSSetShaderResources: *const anyopaque,
        VSSetSamplers: *const anyopaque,
        Begin: *const anyopaque,
        End: *const anyopaque,
        GetData: *const anyopaque,
        SetPredication: *const anyopaque,
        GSSetShaderResources: *const anyopaque,
        GSSetSamplers: *const anyopaque,
        OMSetRenderTargets: *const anyopaque,
        OMSetRenderTargetsAndUnorderedAccessViews: *const anyopaque,
        OMSetBlendState: *const anyopaque,
        OMSetDepthStencilState: *const anyopaque,
        SOSetTargets: *const anyopaque,
        DrawAuto: *const anyopaque,
        DrawIndexedInstancedIndirect: *const anyopaque,
        DrawInstancedIndirect: *const anyopaque,
        Dispatch: *const anyopaque,
        DispatchIndirect: *const anyopaque,
        RSSetState: *const anyopaque,
        RSSetViewports: *const anyopaque,
        RSSetScissorRects: *const anyopaque,
        CopySubresourceRegion: *const anyopaque,
        CopyResource: *const fn (
            *ID3D11DeviceContext,
            *anyopaque,
            *anyopaque,
        ) callconv(.winapi) void,
        UpdateSubresource: *const fn (
            *ID3D11DeviceContext,
            *anyopaque,
            u32,
            ?*const D3D11_BOX,
            *const anyopaque,
            u32,
            u32,
        ) callconv(.winapi) void,
    };

    pub fn release(self: *ID3D11DeviceContext) void {
        _ = self.vtable.Release(self);
    }
};

const D3D11CreateDeviceFn = *const fn (
    pAdapter: ?*anyopaque,
    DriverType: u32,
    Software: ?HMODULE,
    Flags: u32,
    pFeatureLevels: ?[*]const u32,
    FeatureLevels: u32,
    SDKVersion: u32,
    ppDevice: *?*ID3D11Device,
    pFeatureLevel: ?*u32,
    ppImmediateContext: *?*ID3D11DeviceContext,
) callconv(.winapi) HRESULT;

const GetProcAddressFn = *const fn ([*:0]const u8) callconv(.c) ?*const anyopaque;

const ReadPixelsFn = *const fn (c_int, c_int, c_int, c_int, c_uint, c_uint, ?*anyopaque) callconv(.winapi) void;

const WglDXOpenDeviceNV = *const fn (*anyopaque) callconv(.winapi) ?HANDLE;
const WglDXCloseDeviceNV = *const fn (HANDLE) callconv(.winapi) BOOL;
const WglDXRegisterObjectNV = *const fn (HANDLE, *anyopaque, u32, c_uint, c_uint) callconv(.winapi) ?HANDLE;
const WglDXUnregisterObjectNV = *const fn (HANDLE, HANDLE) callconv(.winapi) BOOL;
const WglDXLockObjectsNV = *const fn (HANDLE, c_int, [*]HANDLE) callconv(.winapi) BOOL;
const WglDXUnlockObjectsNV = *const fn (HANDLE, c_int, [*]HANDLE) callconv(.winapi) BOOL;

const GlGenTexturesFn = *const fn (c_int, [*]u32) callconv(.winapi) void;
const GlDeleteTexturesFn = *const fn (c_int, [*]const u32) callconv(.winapi) void;
const GlGenFramebuffersFn = *const fn (c_int, [*]u32) callconv(.winapi) void;
const GlDeleteFramebuffersFn = *const fn (c_int, [*]const u32) callconv(.winapi) void;
const GlBindFramebufferFn = *const fn (c_uint, u32) callconv(.winapi) void;
const GlFramebufferTexture2DFn = *const fn (c_uint, c_uint, c_uint, u32, c_int) callconv(.winapi) void;
const GlCheckFramebufferStatusFn = *const fn (c_uint) callconv(.winapi) c_uint;
const GlBlitFramebufferFn = *const fn (c_int, c_int, c_int, c_int, c_int, c_int, c_int, c_int, c_uint, c_uint) callconv(.winapi) void;
const GlGetIntegervFn = *const fn (c_uint, [*]c_int) callconv(.winapi) void;

const WGL_ACCESS_WRITE_DISCARD_NV: c_uint = 0x0002;
const GL_TEXTURE_2D: c_uint = 0x0DE1;
const GL_READ_FRAMEBUFFER: c_uint = 0x8CA8;
const GL_DRAW_FRAMEBUFFER: c_uint = 0x8CA9;
const GL_DRAW_FRAMEBUFFER_BINDING: c_uint = 0x8CA6;
const GL_READ_FRAMEBUFFER_BINDING: c_uint = 0x8CAA;
const GL_COLOR_ATTACHMENT0: c_uint = 0x8CE0;
const GL_FRAMEBUFFER_COMPLETE: c_uint = 0x8CD5;
const GL_COLOR_BUFFER_BIT: c_uint = 0x00004000;
const GL_NEAREST: c_uint = 0x2600;

const InteropProcs = struct {
    dxOpenDevice: WglDXOpenDeviceNV,
    dxCloseDevice: WglDXCloseDeviceNV,
    dxRegisterObject: WglDXRegisterObjectNV,
    dxUnregisterObject: WglDXUnregisterObjectNV,
    dxLockObjects: WglDXLockObjectsNV,
    dxUnlockObjects: WglDXUnlockObjectsNV,
    genTextures: GlGenTexturesFn,
    deleteTextures: GlDeleteTexturesFn,
    genFramebuffers: GlGenFramebuffersFn,
    deleteFramebuffers: GlDeleteFramebuffersFn,
    bindFramebuffer: GlBindFramebufferFn,
    framebufferTexture2D: GlFramebufferTexture2DFn,
    checkFramebufferStatus: GlCheckFramebufferStatusFn,
    blitFramebuffer: GlBlitFramebufferFn,
    getIntegerv: GlGetIntegervFn,

    fn load(getProc: GetProcAddressFn) ?InteropProcs {
        return .{
            .dxOpenDevice = @ptrCast(getProc("wglDXOpenDeviceNV") orelse return null),
            .dxCloseDevice = @ptrCast(getProc("wglDXCloseDeviceNV") orelse return null),
            .dxRegisterObject = @ptrCast(getProc("wglDXRegisterObjectNV") orelse return null),
            .dxUnregisterObject = @ptrCast(getProc("wglDXUnregisterObjectNV") orelse return null),
            .dxLockObjects = @ptrCast(getProc("wglDXLockObjectsNV") orelse return null),
            .dxUnlockObjects = @ptrCast(getProc("wglDXUnlockObjectsNV") orelse return null),
            .genTextures = @ptrCast(getProc("glGenTextures") orelse return null),
            .deleteTextures = @ptrCast(getProc("glDeleteTextures") orelse return null),
            .genFramebuffers = @ptrCast(getProc("glGenFramebuffers") orelse return null),
            .deleteFramebuffers = @ptrCast(getProc("glDeleteFramebuffers") orelse return null),
            .bindFramebuffer = @ptrCast(getProc("glBindFramebuffer") orelse return null),
            .framebufferTexture2D = @ptrCast(getProc("glFramebufferTexture2D") orelse return null),
            .checkFramebufferStatus = @ptrCast(getProc("glCheckFramebufferStatus") orelse return null),
            .blitFramebuffer = @ptrCast(getProc("glBlitFramebuffer") orelse return null),
            .getIntegerv = @ptrCast(getProc("glGetIntegerv") orelse return null),
        };
    }
};

var cached_create_device: std.atomic.Value(?D3D11CreateDeviceFn) = .init(null);

fn getD3D11CreateDevice() ?D3D11CreateDeviceFn {
    if (cached_create_device.load(.acquire)) |f| return f;
    const d3d_mod = windows.exp.kernel32.LoadLibraryExW(
        std.unicode.utf8ToUtf16LeStringLiteral("d3d11.dll"),
        null,
        windows.LOAD_LIBRARY_SEARCH_SYSTEM32,
    ) orelse return null;
    const create_fn_ptr = windows.exp.kernel32.GetProcAddress(d3d_mod, "D3D11CreateDevice") orelse
        return null;
    const f: D3D11CreateDeviceFn = @ptrCast(create_fn_ptr);
    cached_create_device.store(f, .release);
    return f;
}

pub const DriverMode = enum {
    disabled,
    hardware,
    warp,
};

pub fn requestedMode() DriverMode {
    if (comptime builtin.os.tag != .windows) return .disabled;
    var buf: [32]u16 = undefined;
    const n = windows.exp.kernel32.GetEnvironmentVariableW(
        std.unicode.utf8ToUtf16LeStringLiteral("GHOSTTY_WIN32_PRESENTER"),
        &buf,
        buf.len,
    );
    if (n == 0 or n >= buf.len) return .disabled;
    var ascii: [32]u8 = undefined;
    for (buf[0..n], 0..) |ch, i| ascii[i] = if (ch < 0x80) @intCast(ch) else '?';
    const val = ascii[0..n];
    if (std.ascii.eqlIgnoreCase(val, "warp")) return .warp;
    if (std.ascii.eqlIgnoreCase(val, "d3d11") or std.ascii.eqlIgnoreCase(val, "dxgi")) return .hardware;
    return .disabled;
}

pub const Presenter = struct {
    device: *ID3D11Device,
    context: *ID3D11DeviceContext,
    swap_chain: *IDXGISwapChain1,
    width: u32,
    height: u32,
    is_warp: bool,
    staging: []u8 = &.{},
    scratch_row: []u8 = &.{},
    read_pixels: ?ReadPixelsFn = null,
    interop_disabled: bool = false,
    interop_procs: ?InteropProcs = null,
    dx_device: ?HANDLE = null,
    interop_tex_d3d: ?*IUnknown = null,
    interop_tex_gl: u32 = 0,
    interop_obj: ?HANDLE = null,
    interop_fbo: u32 = 0,

    pub fn init(hwnd: HWND, force_warp: bool) !Presenter {
        const createDevice = getD3D11CreateDevice() orelse return error.D3D11Unavailable;

        const levels = [_]u32{
            D3D_FEATURE_LEVEL_11_1,
            D3D_FEATURE_LEVEL_11_0,
            D3D_FEATURE_LEVEL_10_1,
            D3D_FEATURE_LEVEL_10_0,
        };

        var device_opt: ?*ID3D11Device = null;
        var context_opt: ?*ID3D11DeviceContext = null;
        var level: u32 = 0;
        var is_warp = force_warp;

        var hr: HRESULT = -1;
        if (!force_warp) {
            hr = createDevice(
                null,
                D3D_DRIVER_TYPE_HARDWARE,
                null,
                D3D11_CREATE_DEVICE_BGRA_SUPPORT,
                &levels,
                levels.len,
                D3D11_SDK_VERSION,
                &device_opt,
                &level,
                &context_opt,
            );
        }
        if (hr < 0 or device_opt == null) {
            is_warp = true;
            hr = createDevice(
                null,
                D3D_DRIVER_TYPE_WARP,
                null,
                D3D11_CREATE_DEVICE_BGRA_SUPPORT,
                &levels,
                levels.len,
                D3D11_SDK_VERSION,
                &device_opt,
                &level,
                &context_opt,
            );
            if (hr < 0) return error.D3D11CreateDeviceFailed;
        }

        const device = device_opt orelse return error.D3D11CreateDeviceFailed;
        errdefer device.release();
        const context = context_opt orelse return error.D3D11CreateDeviceFailed;
        errdefer context.release();

        var dxgi_dev_raw: ?*anyopaque = null;
        if (device.vtable.QueryInterface(device, &IID_IDXGIDevice, &dxgi_dev_raw) < 0) {
            return error.DxgiQueryFailed;
        }
        const dxgi_dev: *IDXGIDevice = @ptrCast(@alignCast(dxgi_dev_raw.?));
        defer dxgi_dev.release();

        var adapter_opt: ?*IDXGIAdapter = null;
        if (dxgi_dev.vtable.GetAdapter(dxgi_dev, &adapter_opt) < 0) return error.DxgiQueryFailed;
        const adapter = adapter_opt orelse return error.DxgiQueryFailed;
        defer adapter.release();

        var factory_raw: ?*anyopaque = null;
        if (adapter.vtable.GetParent(adapter, &IID_IDXGIFactory2, &factory_raw) < 0) {
            return error.DxgiQueryFailed;
        }
        const factory: *IDXGIFactory2 = @ptrCast(@alignCast(factory_raw.?));
        defer factory.release();

        const desc: DXGI_SWAP_CHAIN_DESC1 = .{
            .Width = 64,
            .Height = 64,
            .Format = DXGI_FORMAT_B8G8R8A8_UNORM,
            .BufferUsage = DXGI_USAGE_RENDER_TARGET_OUTPUT,
            .BufferCount = 2,
            .SwapEffect = DXGI_SWAP_EFFECT_FLIP_DISCARD,
        };
        var swap_chain_opt: ?*IDXGISwapChain1 = null;
        if (factory.vtable.CreateSwapChainForHwnd(
            factory,
            device,
            hwnd,
            &desc,
            null,
            null,
            &swap_chain_opt,
        ) < 0) return error.DxgiSwapChainFailed;
        const swap_chain = swap_chain_opt orelse return error.DxgiSwapChainFailed;

        log.info("initialized D3D11 flip-model presenter warp={} feature_level=0x{x}", .{ is_warp, level });
        return .{
            .device = device,
            .context = context,
            .swap_chain = swap_chain,
            .width = 64,
            .height = 64,
            .is_warp = is_warp,
        };
    }

    pub fn deinit(self: *Presenter) void {
        self.deinitInterop(false);
        if (self.staging.len > 0) std.heap.page_allocator.free(self.staging);
        if (self.scratch_row.len > 0) std.heap.page_allocator.free(self.scratch_row);
        self.swap_chain.release();
        self.context.release();
        self.device.release();
        self.* = undefined;
    }

    fn releaseInteropTarget(self: *Presenter, gl_current: bool) void {
        if (self.interop_obj) |obj| {
            if (self.dx_device) |dev| {
                if (self.interop_procs) |procs| _ = procs.dxUnregisterObject(dev, obj);
            }
            self.interop_obj = null;
        }
        if (gl_current) {
            if (self.interop_procs) |procs| {
                if (self.interop_fbo != 0) procs.deleteFramebuffers(1, &.{self.interop_fbo});
                if (self.interop_tex_gl != 0) procs.deleteTextures(1, &.{self.interop_tex_gl});
            }
        }
        self.interop_fbo = 0;
        self.interop_tex_gl = 0;
        if (self.interop_tex_d3d) |tex| {
            tex.release();
            self.interop_tex_d3d = null;
        }
    }

    fn deinitInterop(self: *Presenter, gl_current: bool) void {
        self.releaseInteropTarget(gl_current);
        if (self.dx_device) |dev| {
            if (self.interop_procs) |procs| _ = procs.dxCloseDevice(dev);
            self.dx_device = null;
        }
    }

    fn tryPresentInterop(
        self: *Presenter,
        width: u32,
        height: u32,
        vsync: bool,
        getProc: GetProcAddressFn,
    ) !bool {
        if (self.is_warp or self.interop_disabled) return false;

        const procs = self.interop_procs orelse blk: {
            const loaded = InteropProcs.load(getProc) orelse {
                self.interop_disabled = true;
                return false;
            };
            self.interop_procs = loaded;
            break :blk loaded;
        };

        const dx_dev = self.dx_device orelse blk: {
            const dev = procs.dxOpenDevice(self.device) orelse {
                self.interop_disabled = true;
                return false;
            };
            self.dx_device = dev;
            break :blk dev;
        };

        var prev_read: c_int = 0;
        var prev_draw: c_int = 0;
        procs.getIntegerv(GL_READ_FRAMEBUFFER_BINDING, @ptrCast(&prev_read));
        procs.getIntegerv(GL_DRAW_FRAMEBUFFER_BINDING, @ptrCast(&prev_draw));

        if (self.interop_obj == null) {
            const tex_desc: D3D11_TEXTURE2D_DESC = .{
                .Width = width,
                .Height = height,
            };
            var tex_opt: ?*IUnknown = null;
            if (self.device.vtable.CreateTexture2D(self.device, &tex_desc, null, &tex_opt) < 0) {
                self.deinitInterop(true);
                self.interop_disabled = true;
                return false;
            }
            const tex = tex_opt orelse {
                self.deinitInterop(true);
                self.interop_disabled = true;
                return false;
            };

            var tex_gl: u32 = 0;
            procs.genTextures(1, @ptrCast(&tex_gl));
            if (tex_gl == 0) {
                tex.release();
                self.deinitInterop(true);
                self.interop_disabled = true;
                return false;
            }

            const obj = procs.dxRegisterObject(
                dx_dev,
                tex,
                tex_gl,
                GL_TEXTURE_2D,
                WGL_ACCESS_WRITE_DISCARD_NV,
            ) orelse {
                procs.deleteTextures(1, &.{tex_gl});
                tex.release();
                self.deinitInterop(true);
                self.interop_disabled = true;
                return false;
            };

            var fbo: u32 = 0;
            procs.genFramebuffers(1, @ptrCast(&fbo));
            if (fbo == 0) {
                _ = procs.dxUnregisterObject(dx_dev, obj);
                procs.deleteTextures(1, &.{tex_gl});
                tex.release();
                self.deinitInterop(true);
                self.interop_disabled = true;
                return false;
            }

            self.interop_tex_d3d = tex;
            self.interop_tex_gl = tex_gl;
            self.interop_obj = obj;
            self.interop_fbo = fbo;

            var lock_handles = [_]HANDLE{obj};
            if (!procs.dxLockObjects(dx_dev, 1, &lock_handles).toBool()) {
                self.deinitInterop(true);
                self.interop_disabled = true;
                return false;
            }
            procs.bindFramebuffer(GL_DRAW_FRAMEBUFFER, fbo);
            procs.framebufferTexture2D(GL_DRAW_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, GL_TEXTURE_2D, tex_gl, 0);
            const complete = procs.checkFramebufferStatus(GL_DRAW_FRAMEBUFFER) == GL_FRAMEBUFFER_COMPLETE;
            procs.bindFramebuffer(GL_DRAW_FRAMEBUFFER, @intCast(@max(0, prev_draw)));
            _ = procs.dxUnlockObjects(dx_dev, 1, &lock_handles);
            if (!complete) {
                self.deinitInterop(true);
                self.interop_disabled = true;
                return false;
            }
        }

        const obj = self.interop_obj.?;
        var handles = [_]HANDLE{obj};
        if (!procs.dxLockObjects(dx_dev, 1, &handles).toBool()) {
            self.deinitInterop(true);
            self.interop_disabled = true;
            return false;
        }

        procs.bindFramebuffer(GL_READ_FRAMEBUFFER, 0);
        procs.bindFramebuffer(GL_DRAW_FRAMEBUFFER, self.interop_fbo);
        procs.blitFramebuffer(
            0,
            @intCast(height),
            @intCast(width),
            0,
            0,
            0,
            @intCast(width),
            @intCast(height),
            GL_COLOR_BUFFER_BIT,
            GL_NEAREST,
        );
        procs.bindFramebuffer(GL_READ_FRAMEBUFFER, @intCast(@max(0, prev_read)));
        procs.bindFramebuffer(GL_DRAW_FRAMEBUFFER, @intCast(@max(0, prev_draw)));

        if (!procs.dxUnlockObjects(dx_dev, 1, &handles).toBool()) {
            self.deinitInterop(true);
            self.interop_disabled = true;
            return false;
        }

        var back_buffer_raw: ?*anyopaque = null;
        if (self.swap_chain.vtable.GetBuffer(
            self.swap_chain,
            0,
            &IID_ID3D11Texture2D,
            &back_buffer_raw,
        ) < 0) return error.DxgiBackBufferFailed;
        const back_buffer: *IUnknown = @ptrCast(@alignCast(back_buffer_raw.?));
        defer back_buffer.release();

        self.context.vtable.CopyResource(self.context, back_buffer, self.interop_tex_d3d.?);
        if (self.swap_chain.vtable.Present(self.swap_chain, if (vsync) 1 else 0, 0) < 0) {
            return error.DxgiPresentFailed;
        }
        return true;
    }

    pub fn presentFromGL(
        self: *Presenter,
        width: u32,
        height: u32,
        vsync: bool,
        getProc: GetProcAddressFn,
    ) !void {
        if (width == 0 or height == 0) return;
        if (width != self.width or height != self.height) {
            self.releaseInteropTarget(true);
            if (self.swap_chain.vtable.ResizeBuffers(
                self.swap_chain,
                2,
                width,
                height,
                DXGI_FORMAT_B8G8R8A8_UNORM,
                0,
            ) < 0) return error.DxgiResizeFailed;
            self.width = width;
            self.height = height;
        }

        if (try self.tryPresentInterop(width, height, vsync, getProc)) return;

        const glReadPixels = self.read_pixels orelse blk: {
            const proc = getProc("glReadPixels") orelse return error.GlProcMissing;
            const fn_ptr: ReadPixelsFn = @ptrCast(proc);
            self.read_pixels = fn_ptr;
            break :blk fn_ptr;
        };

        const row_pitch = width * 4;
        const needed = @as(usize, row_pitch) * height;
        if (self.staging.len < needed) {
            if (self.staging.len > 0) std.heap.page_allocator.free(self.staging);
            self.staging = try std.heap.page_allocator.alloc(u8, needed);
        }
        if (self.scratch_row.len < row_pitch) {
            if (self.scratch_row.len > 0) std.heap.page_allocator.free(self.scratch_row);
            self.scratch_row = try std.heap.page_allocator.alloc(u8, row_pitch);
        }

        const GL_BGRA: c_uint = 0x80E1;
        const GL_UNSIGNED_BYTE: c_uint = 0x1401;
        glReadPixels(0, 0, @intCast(width), @intCast(height), GL_BGRA, GL_UNSIGNED_BYTE, self.staging.ptr);

        // Flip vertically in-place so OpenGL bottom-up matches DXGI top-down.
        var y: u32 = 0;
        const half = height / 2;
        const scratch = self.scratch_row[0..row_pitch];
        while (y < half) : (y += 1) {
            const top_row = self.staging[@as(usize, y) * row_pitch ..][0..row_pitch];
            const bot_row = self.staging[@as(usize, height - 1 - y) * row_pitch ..][0..row_pitch];
            @memcpy(scratch, top_row);
            @memcpy(top_row, bot_row);
            @memcpy(bot_row, scratch);
        }

        var back_buffer_raw: ?*anyopaque = null;
        if (self.swap_chain.vtable.GetBuffer(
            self.swap_chain,
            0,
            &IID_ID3D11Texture2D,
            &back_buffer_raw,
        ) < 0) return error.DxgiBackBufferFailed;
        const back_buffer: *IUnknown = @ptrCast(@alignCast(back_buffer_raw.?));
        defer back_buffer.release();

        const box: D3D11_BOX = .{
            .left = 0,
            .top = 0,
            .right = width,
            .bottom = height,
        };
        self.context.vtable.UpdateSubresource(
            self.context,
            back_buffer,
            0,
            &box,
            self.staging.ptr,
            row_pitch,
            0,
        );

        if (self.swap_chain.vtable.Present(self.swap_chain, if (vsync) 1 else 0, 0) < 0) {
            return error.DxgiPresentFailed;
        }
    }
};

test "d3d11 presenter struct layout" {
    const testing = std.testing;
    try testing.expectEqual(@as(usize, 16), @sizeOf(GUID));
    try testing.expectEqual(@as(usize, 48), @sizeOf(DXGI_SWAP_CHAIN_DESC1));
}
