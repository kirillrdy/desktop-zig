const std = @import("std");
const builtin = @import("builtin");
const linux = std.os.linux;
const mainloop = @import("desktop-loop");
const oom = mainloop.oom;
const wire = @import("wayland-server-wire");

pub const Rect = struct { x: i32 = 0, y: i32 = 0, width: i32 = 0, height: i32 = 0 };

pub const WindowType = enum { normal, dialog, utility, splash, popup };

pub const StateChange = struct {
    maximized: ?bool = null,
    fullscreen: ?bool = null,
};

pub const Hooks = struct {
    context: ?*anyopaque,
    window_map_request: *const fn (?*anyopaque, *Window) void,
    window_mapped: *const fn (?*anyopaque, *Window, bool) void,
    window_changed: *const fn (?*anyopaque, *Window) void,
    window_focus_request: *const fn (?*anyopaque, *Window) void,
    window_close_request: *const fn (?*anyopaque, *Window) void,
    window_move_resize: *const fn (?*anyopaque, *Window, u32) void,
    window_state_request: *const fn (?*anyopaque, *Window, StateChange) void,
    window_destroyed: *const fn (?*anyopaque, *Window) void,
    pair_surface_serial: *const fn (?*anyopaque, *Window, u64) void,
    pair_surface_id: *const fn (?*anyopaque, *Window, u32) void,
    repaint: *const fn (?*anyopaque) void,
    x11_selection_set: *const fn (?*anyopaque, bool, []const []const u8) void,
    x11_selection_clear: *const fn (?*anyopaque, bool) void,
    wayland_selection_mimes: *const fn (?*anyopaque, bool) []const []const u8,
    wayland_selection_send: *const fn (?*anyopaque, bool, []const u8, linux.fd_t) bool,
};

/// Core X11 wire protocol constants and helpers (shared with tests).
pub const x11 = struct {
    pub const OP_CREATE_WINDOW: u8 = 1;
    pub const OP_CHANGE_WINDOW_ATTRIBUTES: u8 = 2;
    pub const OP_DESTROY_WINDOW: u8 = 4;
    pub const OP_MAP_WINDOW: u8 = 8;
    pub const OP_UNMAP_WINDOW: u8 = 10;
    pub const OP_CONFIGURE_WINDOW: u8 = 12;
    pub const OP_QUERY_TREE: u8 = 15;
    pub const OP_INTERN_ATOM: u8 = 16;
    pub const OP_GET_ATOM_NAME: u8 = 17;
    pub const OP_CHANGE_PROPERTY: u8 = 18;
    pub const OP_DELETE_PROPERTY: u8 = 19;
    pub const OP_GET_PROPERTY: u8 = 20;
    pub const OP_SET_SELECTION_OWNER: u8 = 22;
    pub const OP_CONVERT_SELECTION: u8 = 24;
    pub const OP_SEND_EVENT: u8 = 25;
    pub const OP_SET_INPUT_FOCUS: u8 = 42;
    pub const OP_CREATE_GC: u8 = 55;
    pub const OP_POLY_FILL_RECTANGLE: u8 = 70;
    pub const OP_QUERY_EXTENSION: u8 = 98;
    pub const OP_KILL_CLIENT: u8 = 113;

    pub const EV_KEY_PRESS: u8 = 2;
    pub const EV_KEY_RELEASE: u8 = 3;
    pub const EV_BUTTON_PRESS: u8 = 4;
    pub const EV_BUTTON_RELEASE: u8 = 5;
    pub const EV_MOTION_NOTIFY: u8 = 6;
    pub const EV_EXPOSE: u8 = 12;
    pub const EV_CREATE_NOTIFY: u8 = 16;
    pub const EV_DESTROY_NOTIFY: u8 = 17;
    pub const EV_UNMAP_NOTIFY: u8 = 18;
    pub const EV_MAP_NOTIFY: u8 = 19;
    pub const EV_MAP_REQUEST: u8 = 20;
    pub const EV_CONFIGURE_NOTIFY: u8 = 22;
    pub const EV_CONFIGURE_REQUEST: u8 = 23;
    pub const EV_PROPERTY_NOTIFY: u8 = 28;
    pub const EV_SELECTION_CLEAR: u8 = 29;
    pub const EV_SELECTION_REQUEST: u8 = 30;
    pub const EV_SELECTION_NOTIFY: u8 = 31;
    pub const EV_CLIENT_MESSAGE: u8 = 33;

    pub const ATOM_PRIMARY: u32 = 1;
    pub const ATOM_ATOM: u32 = 4;
    pub const ATOM_CARDINAL: u32 = 6;
    pub const ATOM_INTEGER: u32 = 19;
    pub const ATOM_STRING: u32 = 31;
    pub const ATOM_WINDOW: u32 = 33;
    pub const ATOM_WM_HINTS: u32 = 35;
    pub const ATOM_WM_NAME: u32 = 39;
    pub const ATOM_WM_NORMAL_HINTS: u32 = 40;
    pub const ATOM_WM_CLASS: u32 = 67;
    pub const ATOM_WM_TRANSIENT_FOR: u32 = 68;

    pub const MASK_KEY_PRESS: u32 = 1 << 0;
    pub const MASK_KEY_RELEASE: u32 = 1 << 1;
    pub const MASK_BUTTON_PRESS: u32 = 1 << 2;
    pub const MASK_BUTTON_RELEASE: u32 = 1 << 3;
    pub const MASK_POINTER_MOTION: u32 = 1 << 6;
    pub const MASK_EXPOSURE: u32 = 1 << 15;
    pub const MASK_STRUCTURE_NOTIFY: u32 = 1 << 17;
    pub const MASK_SUBSTRUCTURE_NOTIFY: u32 = 1 << 19;
    pub const MASK_SUBSTRUCTURE_REDIRECT: u32 = 1 << 20;
    pub const MASK_PROPERTY_CHANGE: u32 = 1 << 22;

    pub const ATTR_BACK_PIXEL: u32 = 1 << 1;
    pub const ATTR_OVERRIDE_REDIRECT: u32 = 1 << 9;
    pub const ATTR_EVENT_MASK: u32 = 1 << 11;

    pub const CW_X: u16 = 1 << 0;
    pub const CW_Y: u16 = 1 << 1;
    pub const CW_WIDTH: u16 = 1 << 2;
    pub const CW_HEIGHT: u16 = 1 << 3;
    pub const CW_BORDER_WIDTH: u16 = 1 << 4;
    pub const CW_SIBLING: u16 = 1 << 5;
    pub const CW_STACK_MODE: u16 = 1 << 6;

    pub const STACK_ABOVE: u32 = 0;
    pub const STACK_BELOW: u32 = 1;

    pub const PROP_REPLACE: u8 = 0;
    pub const PROP_APPEND: u8 = 2;

    pub const CLASS_COPY_FROM_PARENT: u16 = 0;
    pub const CLASS_INPUT_OUTPUT: u16 = 1;
    pub const CLASS_INPUT_ONLY: u16 = 2;

    pub const REVERT_NONE: u8 = 0;
    pub const REVERT_POINTER_ROOT: u8 = 1;
    pub const REVERT_PARENT: u8 = 2;

    pub const COMPOSITE_REDIRECT_SUBWINDOWS: u8 = 2;
    pub const COMPOSITE_UPDATE_MANUAL: u8 = 1;

    pub const XFIXES_QUERY_VERSION: u8 = 0;
    pub const XFIXES_SELECT_SELECTION_INPUT: u8 = 2;
    pub const XFIXES_SELECTION_MASK: u32 = (1 << 0) | (1 << 1) | (1 << 2);

    pub const STATE_REMOVE: u32 = 0;
    pub const STATE_ADD: u32 = 1;
    pub const STATE_TOGGLE: u32 = 2;

    pub fn pad4(len: usize) usize {
        return (4 - (len % 4)) % 4;
    }

    pub fn readU16(bytes: []const u8, off: usize) u16 {
        return std.mem.readInt(u16, bytes[off..][0..2], builtin.cpu.arch.endian());
    }

    pub fn readI16(bytes: []const u8, off: usize) i16 {
        return std.mem.readInt(i16, bytes[off..][0..2], builtin.cpu.arch.endian());
    }

    pub fn readU32(bytes: []const u8, off: usize) u32 {
        return std.mem.readInt(u32, bytes[off..][0..4], builtin.cpu.arch.endian());
    }

    pub fn writeU16(bytes: []u8, off: usize, val: u16) void {
        std.mem.writeInt(u16, bytes[off..][0..2], val, builtin.cpu.arch.endian());
    }

    pub fn writeI16(bytes: []u8, off: usize, val: i16) void {
        std.mem.writeInt(i16, bytes[off..][0..2], val, builtin.cpu.arch.endian());
    }

    pub fn writeU32(bytes: []u8, off: usize, val: u32) void {
        std.mem.writeInt(u32, bytes[off..][0..4], val, builtin.cpu.arch.endian());
    }

    pub fn setupRequest() [12]u8 {
        var req: [12]u8 = @splat(0);
        req[0] = if (builtin.cpu.arch.endian() == .little) 'l' else 'B';
        writeU16(&req, 2, 11);
        writeU16(&req, 4, 0);
        return req;
    }

    pub const SetupInfo = struct {
        root: u32,
        resource_id_base: u32,
        resource_id_mask: u32,
        root_depth: u8,
        root_visual: u32,
        screen_width: u16,
        screen_height: u16,
    };

    pub fn parseSetup(reply: []const u8) !SetupInfo {
        if (reply.len < 40) return error.Protocol;
        if (reply[0] != 1) return error.SetupFailed;
        const resource_id_base = readU32(reply, 12);
        const resource_id_mask = readU32(reply, 16);
        const vendor_len: usize = readU16(reply, 24);
        const num_screens = reply[28];
        const num_formats: usize = reply[29];
        if (num_screens == 0) return error.Protocol;
        const vendor_padded = vendor_len + pad4(vendor_len);
        const screen_off = 40 + vendor_padded + num_formats * 8;
        if (screen_off + 40 > reply.len) return error.Protocol;
        return .{
            .root = readU32(reply, screen_off),
            .resource_id_base = resource_id_base,
            .resource_id_mask = resource_id_mask,
            .screen_width = readU16(reply, screen_off + 20),
            .screen_height = readU16(reply, screen_off + 22),
            .root_visual = readU32(reply, screen_off + 32),
            .root_depth = reply[screen_off + 38],
        };
    }
};

const atom_specs = .{
    .{ "wm_protocols", "WM_PROTOCOLS" },
    .{ "wm_delete_window", "WM_DELETE_WINDOW" },
    .{ "wm_take_focus", "WM_TAKE_FOCUS" },
    .{ "wm_state", "WM_STATE" },
    .{ "wm_change_state", "WM_CHANGE_STATE" },
    .{ "wm_s0", "WM_S0" },
    .{ "net_wm_cm_s0", "_NET_WM_CM_S0" },
    .{ "net_supported", "_NET_SUPPORTED" },
    .{ "net_supporting_wm_check", "_NET_SUPPORTING_WM_CHECK" },
    .{ "net_active_window", "_NET_ACTIVE_WINDOW" },
    .{ "net_wm_name", "_NET_WM_NAME" },
    .{ "net_wm_pid", "_NET_WM_PID" },
    .{ "net_wm_state", "_NET_WM_STATE" },
    .{ "net_wm_state_modal", "_NET_WM_STATE_MODAL" },
    .{ "net_wm_state_fullscreen", "_NET_WM_STATE_FULLSCREEN" },
    .{ "net_wm_state_maximized_vert", "_NET_WM_STATE_MAXIMIZED_VERT" },
    .{ "net_wm_state_maximized_horz", "_NET_WM_STATE_MAXIMIZED_HORZ" },
    .{ "net_wm_state_hidden", "_NET_WM_STATE_HIDDEN" },
    .{ "net_wm_state_focused", "_NET_WM_STATE_FOCUSED" },
    .{ "net_wm_window_type", "_NET_WM_WINDOW_TYPE" },
    .{ "net_wm_window_type_normal", "_NET_WM_WINDOW_TYPE_NORMAL" },
    .{ "net_wm_window_type_dialog", "_NET_WM_WINDOW_TYPE_DIALOG" },
    .{ "net_wm_window_type_utility", "_NET_WM_WINDOW_TYPE_UTILITY" },
    .{ "net_wm_window_type_toolbar", "_NET_WM_WINDOW_TYPE_TOOLBAR" },
    .{ "net_wm_window_type_splash", "_NET_WM_WINDOW_TYPE_SPLASH" },
    .{ "net_wm_window_type_menu", "_NET_WM_WINDOW_TYPE_MENU" },
    .{ "net_wm_window_type_dropdown_menu", "_NET_WM_WINDOW_TYPE_DROPDOWN_MENU" },
    .{ "net_wm_window_type_popup_menu", "_NET_WM_WINDOW_TYPE_POPUP_MENU" },
    .{ "net_wm_window_type_tooltip", "_NET_WM_WINDOW_TYPE_TOOLTIP" },
    .{ "net_wm_window_type_notification", "_NET_WM_WINDOW_TYPE_NOTIFICATION" },
    .{ "net_wm_window_type_combo", "_NET_WM_WINDOW_TYPE_COMBO" },
    .{ "net_wm_window_type_dnd", "_NET_WM_WINDOW_TYPE_DND" },
    .{ "net_wm_moveresize", "_NET_WM_MOVERESIZE" },
    .{ "net_close_window", "_NET_CLOSE_WINDOW" },
    .{ "motif_wm_hints", "_MOTIF_WM_HINTS" },
    .{ "wl_surface_id", "WL_SURFACE_ID" },
    .{ "wl_surface_serial", "WL_SURFACE_SERIAL" },
    .{ "utf8_string", "UTF8_STRING" },
    .{ "text", "TEXT" },
    .{ "clipboard", "CLIPBOARD" },
    .{ "targets", "TARGETS" },
    .{ "timestamp", "TIMESTAMP" },
    .{ "incr", "INCR" },
    .{ "multiple", "MULTIPLE" },
    .{ "manager", "MANAGER" },
    .{ "wl_selection", "_WL_SELECTION" },
    .{ "wl_primary_selection", "_WL_PRIMARY_SELECTION" },
    .{ "wl_selection_targets", "_WL_SELECTION_TARGETS" },
    .{ "wl_primary_targets", "_WL_PRIMARY_TARGETS" },
    .{ "mime_utf8", "text/plain;charset=utf-8" },
    .{ "mime_text", "text/plain" },
    .{ "mime_html", "text/html" },
    .{ "mime_uri", "text/uri-list" },
    .{ "mime_png", "image/png" },
    .{ "mime_jpeg", "image/jpeg" },
};

const Atoms = struct {
    wm_protocols: u32 = 0,
    wm_delete_window: u32 = 0,
    wm_take_focus: u32 = 0,
    wm_state: u32 = 0,
    wm_change_state: u32 = 0,
    wm_s0: u32 = 0,
    net_wm_cm_s0: u32 = 0,
    net_supported: u32 = 0,
    net_supporting_wm_check: u32 = 0,
    net_active_window: u32 = 0,
    net_wm_name: u32 = 0,
    net_wm_pid: u32 = 0,
    net_wm_state: u32 = 0,
    net_wm_state_modal: u32 = 0,
    net_wm_state_fullscreen: u32 = 0,
    net_wm_state_maximized_vert: u32 = 0,
    net_wm_state_maximized_horz: u32 = 0,
    net_wm_state_hidden: u32 = 0,
    net_wm_state_focused: u32 = 0,
    net_wm_window_type: u32 = 0,
    net_wm_window_type_normal: u32 = 0,
    net_wm_window_type_dialog: u32 = 0,
    net_wm_window_type_utility: u32 = 0,
    net_wm_window_type_toolbar: u32 = 0,
    net_wm_window_type_splash: u32 = 0,
    net_wm_window_type_menu: u32 = 0,
    net_wm_window_type_dropdown_menu: u32 = 0,
    net_wm_window_type_popup_menu: u32 = 0,
    net_wm_window_type_tooltip: u32 = 0,
    net_wm_window_type_notification: u32 = 0,
    net_wm_window_type_combo: u32 = 0,
    net_wm_window_type_dnd: u32 = 0,
    net_wm_moveresize: u32 = 0,
    net_close_window: u32 = 0,
    motif_wm_hints: u32 = 0,
    wl_surface_id: u32 = 0,
    wl_surface_serial: u32 = 0,
    utf8_string: u32 = 0,
    text: u32 = 0,
    clipboard: u32 = 0,
    targets: u32 = 0,
    timestamp: u32 = 0,
    incr: u32 = 0,
    multiple: u32 = 0,
    manager: u32 = 0,
    wl_selection: u32 = 0,
    wl_primary_selection: u32 = 0,
    wl_selection_targets: u32 = 0,
    wl_primary_targets: u32 = 0,
    mime_utf8: u32 = 0,
    mime_text: u32 = 0,
    mime_html: u32 = 0,
    mime_uri: u32 = 0,
    mime_png: u32 = 0,
    mime_jpeg: u32 = 0,
};

pub const Window = struct {
    id: u32,
    override_redirect: bool = false,
    x11_mapped: bool = false,
    x: i32 = 0,
    y: i32 = 0,
    width: i32 = 1,
    height: i32 = 1,
    requested: Rect = .{},
    has_position: bool = false,
    surface_serial: u64 = 0,
    surface_id: u32 = 0,
    user_data: ?*anyopaque = null,
    title: []u8 = &.{},
    net_wm_name_set: bool = false,
    app_id: []u8 = &.{},
    transient_for: u32 = 0,
    window_type: WindowType = .normal,
    min_size: [2]i32 = .{ 0, 0 },
    max_size: [2]i32 = .{ 0, 0 },
    input_hint: bool = true,
    delete_window: bool = false,
    take_focus: bool = false,
    fullscreen: bool = false,
    maximized: bool = false,
    map_requested: bool = false,
    stack_order: u64 = 0,

    pub fn isDialog(self: *const Window) bool {
        if (self.transient_for != 0) return true;
        if (self.window_type != .normal) return true;
        if (self.max_size[0] > 0 and self.max_size[1] > 0 and self.min_size[0] == self.max_size[0] and self.min_size[1] == self.max_size[1]) return true;
        return false;
    }

    fn deinit(self: *Window, allocator: std.mem.Allocator) void {
        allocator.free(self.title);
        allocator.free(self.app_id);
        allocator.destroy(self);
    }
};

const Pending = struct {
    seq: u16,
    kind: union(enum) {
        init_composite,
        init_xfixes,
        init_atom: usize,
        intern_mime: []u8,
        atom_name: u32,
        query_tree,
        window_prop: struct { win_id: u32, prop: PropKind },
        selection_targets: bool,
        selection_data: u64,
    },
};

const PropKind = enum {
    net_wm_name,
    wm_name,
    wm_class,
    wm_transient_for,
    wm_normal_hints,
    wm_protocols,
    wm_hints,
    net_wm_window_type,
    net_wm_state,
};

const SendTransfer = struct {
    xwl: *XWayland,
    requestor: u32,
    selection: u32,
    target: u32,
    property: u32,
    time: u32,
    fd: linux.fd_t,
    source: u32 = 0,
    data: std.ArrayList(u8) = .empty,

    fn deinit(self: *SendTransfer) void {
        const xwl = self.xwl;
        xwl.server.loop.cancel(&self.source);
        if (self.fd >= 0) std.Io.File.close(.{ .handle = self.fd, .flags = .{ .nonblocking = false } }, xwl.io);
        self.fd = -1;
        self.data.deinit(xwl.allocator);
        xwl.allocator.destroy(self);
    }
};

const RecvTransfer = struct {
    id: u64,
    is_primary: bool,
    target: u32,
    property: u32,
    fd: linux.fd_t,
    incr: bool = false,
};

pub const XWayland = struct {
    allocator: std.mem.Allocator,
    io: std.Io,
    environ: *const std.process.Environ.Map,
    server: *wire.Server,
    hooks: Hooks,

    binary_path: mainloop.Text(512) = .{},
    display_num: u32 = 0,
    display_name: mainloop.Text(16) = .{},
    lock_path: mainloop.Text(64) = .{},
    socket_path: mainloop.Text(64) = .{},
    abstract_fd: linux.fd_t = -1,
    unix_fd: linux.fd_t = -1,
    abstract_watch: u32 = 0,
    unix_watch: u32 = 0,

    // Live Xwayland process & connections
    child_pid: linux.pid_t = 0,
    wl_client: ?*wire.Client = null,
    wm_fd: linux.fd_t = -1,
    wm_watch: u32 = 0,
    flush_timer: u32 = 0,
    setup_done: bool = false,
    wm_ready: bool = false,
    shutting_down: bool = false,

    // X11 wire state
    in: std.ArrayList(u8) = .empty,
    out: std.ArrayList(u8) = .empty,
    seq: u16 = 0,
    pending: std.ArrayList(Pending) = .empty,
    info: x11.SetupInfo = undefined,
    next_xid: u32 = 1,
    atoms: Atoms = .{},
    init_remaining: usize = 0,
    composite_opcode: u8 = 0,
    xfixes_opcode: u8 = 0,
    xfixes_first_event: u8 = 0,
    wm_window: u32 = 0,
    selection_window: u32 = 0,
    active_window: u32 = 0,

    // Tracked windows & caches
    windows: std.ArrayList(*Window) = .empty,
    stack_seq: u64 = 0,
    atom_names: std.AutoHashMapUnmanaged(u32, []u8) = .empty,
    name_atoms: std.StringHashMapUnmanaged(u32) = .empty,

    // Clipboard bridge state
    x11_owns: [2]bool = .{ false, false },
    x11_targets: [2]std.ArrayList(u32) = .{ .empty, .empty },
    pending_target_names: [2]usize = .{ 0, 0 },
    wayland_owns: [2]bool = .{ false, false },
    send_transfers: std.ArrayList(*SendTransfer) = .empty,
    recv_transfers: std.ArrayList(RecvTransfer) = .empty,
    next_transfer: u64 = 1,

    pub fn create(allocator: std.mem.Allocator, io: std.Io, environ: *const std.process.Environ.Map, server: *wire.Server, hooks: Hooks) !*XWayland {
        var bin_buf: [512]u8 = undefined;
        const bin = findBinary(environ, &bin_buf) orelse return error.NoXwayland;

        const self = try allocator.create(XWayland);
        errdefer allocator.destroy(self);
        self.* = .{
            .allocator = allocator,
            .io = io,
            .environ = environ,
            .server = server,
            .hooks = hooks,
        };
        self.binary_path.set(bin);
        try self.bindDisplay();
        errdefer self.closeDisplaySockets();
        self.armListeners();
        return self;
    }

    pub fn display(self: *const XWayland) []const u8 {
        return self.display_name.slice();
    }

    pub fn isClient(self: *const XWayland, client: *wire.Client) bool {
        return self.wl_client != null and self.wl_client.? == client;
    }

    pub fn destroy(self: *XWayland) void {
        self.shutting_down = true;
        self.disarmListeners();
        self.teardownSession(true);
        self.closeDisplaySockets();
        self.in.deinit(self.allocator);
        self.out.deinit(self.allocator);
        self.pending.deinit(self.allocator);
        self.windows.deinit(self.allocator);
        for (&self.x11_targets) |*list| list.deinit(self.allocator);
        self.send_transfers.deinit(self.allocator);
        self.recv_transfers.deinit(self.allocator);
        self.clearAtomCache();
        self.allocator.destroy(self);
    }

    fn clearAtomCache(self: *XWayland) void {
        var it = self.atom_names.valueIterator();
        while (it.next()) |name| self.allocator.free(name.*);
        self.atom_names.deinit(self.allocator);
        self.atom_names = .empty;
        self.name_atoms.deinit(self.allocator);
        self.name_atoms = .empty;
    }

    fn bindDisplay(self: *XWayland) !void {
        _ = linux.mkdir("/tmp/.X11-unix", 0o1777);
        const my_pid = linux.getpid();
        var num: u32 = 0;
        while (num < 32) : (num += 1) {
            var lock_buf: [64]u8 = undefined;
            const lock_z = bufPrintZ(&lock_buf, "/tmp/.X{d}-lock", .{num}) catch continue;
            if (!acquireLock(self.io, lock_z, my_pid)) continue;
            errdefer _ = linux.unlink(lock_z);

            var sock_buf: [64]u8 = undefined;
            const sock_path = bufPrintZ(&sock_buf, "/tmp/.X11-unix/X{d}", .{num}) catch continue;

            const abs_fd = bindAbstract(sock_path) catch {
                _ = linux.unlink(lock_z);
                continue;
            };
            _ = linux.unlink(sock_path);
            const unix_fd = bindUnix(sock_path) catch {
                closeFd(self.io, abs_fd);
                _ = linux.unlink(lock_z);
                continue;
            };

            self.display_num = num;
            _ = self.display_name.print(":{d}", .{num}) catch unreachable;
            self.lock_path.set(lock_z);
            self.socket_path.set(sock_path);
            self.abstract_fd = abs_fd;
            self.unix_fd = unix_fd;
            return;
        }
        return error.NoFreeDisplay;
    }

    fn closeDisplaySockets(self: *XWayland) void {
        if (self.abstract_fd >= 0) {
            closeFd(self.io, self.abstract_fd);
            self.abstract_fd = -1;
        }
        if (self.unix_fd >= 0) {
            closeFd(self.io, self.unix_fd);
            self.unix_fd = -1;
        }
        if (self.socket_path.len > 0) {
            var buf: [65]u8 = undefined;
            @memcpy(buf[0..self.socket_path.len], self.socket_path.slice());
            buf[self.socket_path.len] = 0;
            _ = linux.unlink(@ptrCast(&buf));
            self.socket_path.len = 0;
        }
        if (self.lock_path.len > 0) {
            var buf: [65]u8 = undefined;
            @memcpy(buf[0..self.lock_path.len], self.lock_path.slice());
            buf[self.lock_path.len] = 0;
            _ = linux.unlink(@ptrCast(&buf));
            self.lock_path.len = 0;
        }
    }

    fn armListeners(self: *XWayland) void {
        if (self.shutting_down or self.child_pid != 0) return;
        if (self.abstract_fd >= 0 and self.abstract_watch == 0) {
            self.abstract_watch = self.server.loop.poll(self.abstract_fd, self, onClientConnect);
        }
        if (self.unix_fd >= 0 and self.unix_watch == 0) {
            self.unix_watch = self.server.loop.poll(self.unix_fd, self, onClientConnect);
        }
    }

    fn disarmListeners(self: *XWayland) void {
        self.server.loop.cancel(&self.abstract_watch);
        self.server.loop.cancel(&self.unix_watch);
    }

    fn onClientConnect(self: *XWayland, _: linux.fd_t, _: u32) bool {
        self.disarmListeners();
        if (self.child_pid == 0 and !self.shutting_down) {
            self.spawnXwayland() catch |err| {
                std.log.err("xwayland: failed to start {s}: {s}", .{ self.binary_path.slice(), @errorName(err) });
                self.teardownSession(false);
                self.armListeners();
            };
        }
        return false;
    }

    fn spawnXwayland(self: *XWayland) !void {
        var wl_fds: [2]linux.fd_t = .{ -1, -1 };
        if (linux.errno(linux.socketpair(linux.AF.UNIX, linux.SOCK.STREAM | linux.SOCK.CLOEXEC, 0, &wl_fds)) != .SUCCESS) {
            return error.SocketPairFailed;
        }
        errdefer {
            if (wl_fds[0] >= 0) closeFd(self.io, wl_fds[0]);
            if (wl_fds[1] >= 0) closeFd(self.io, wl_fds[1]);
        }

        var wm_fds: [2]linux.fd_t = .{ -1, -1 };
        if (linux.errno(linux.socketpair(linux.AF.UNIX, linux.SOCK.STREAM | linux.SOCK.CLOEXEC, 0, &wm_fds)) != .SUCCESS) {
            return error.SocketPairFailed;
        }
        errdefer {
            if (wm_fds[0] >= 0) closeFd(self.io, wm_fds[0]);
            if (wm_fds[1] >= 0) closeFd(self.io, wm_fds[1]);
        }

        // Prepare argv and envp entirely before fork so child only runs async-signal-safe syscalls.
        var bin_z: [513]u8 = undefined;
        @memcpy(bin_z[0..self.binary_path.len], self.binary_path.slice());
        bin_z[self.binary_path.len] = 0;

        var disp_z: [20]u8 = undefined;
        const disp_slice = bufPrintZ(&disp_z, ":{d}", .{self.display_num}) catch return error.FormatError;

        var abs_str: [16]u8 = undefined;
        const abs_z = bufPrintZ(&abs_str, "{d}", .{self.abstract_fd}) catch return error.FormatError;
        var unix_str: [16]u8 = undefined;
        const unix_z = bufPrintZ(&unix_str, "{d}", .{self.unix_fd}) catch return error.FormatError;
        var wm_str: [16]u8 = undefined;
        const wm_z = bufPrintZ(&wm_str, "{d}", .{wm_fds[1]}) catch return error.FormatError;

        var argv: [12]?[*:0]const u8 = @splat(null);
        var argc: usize = 0;
        argv[argc] = @ptrCast(&bin_z);
        argc += 1;
        argv[argc] = disp_slice.ptr;
        argc += 1;
        argv[argc] = "-rootless";
        argc += 1;
        argv[argc] = "-core";
        argc += 1;
        if (self.abstract_fd >= 0) {
            argv[argc] = "-listenfd";
            argc += 1;
            argv[argc] = abs_z.ptr;
            argc += 1;
        }
        if (self.unix_fd >= 0) {
            argv[argc] = "-listenfd";
            argc += 1;
            argv[argc] = unix_z.ptr;
            argc += 1;
        }
        argv[argc] = "-wm";
        argc += 1;
        argv[argc] = wm_z.ptr;
        argc += 1;
        argv[argc] = null;

        var env_strings: std.ArrayList([:0]u8) = .empty;
        defer {
            for (env_strings.items) |entry| self.allocator.free(entry);
            env_strings.deinit(self.allocator);
        }
        var it = self.environ.iterator();
        while (it.next()) |entry| {
            if (std.mem.eql(u8, entry.key_ptr.*, "DISPLAY")) continue;
            if (std.mem.eql(u8, entry.key_ptr.*, "WAYLAND_DISPLAY")) continue;
            if (std.mem.eql(u8, entry.key_ptr.*, "WAYLAND_SOCKET")) continue;
            const pair = try std.fmt.allocPrintSentinel(self.allocator, "{s}={s}", .{ entry.key_ptr.*, entry.value_ptr.* }, 0);
            try env_strings.append(self.allocator, pair);
        }
        try env_strings.append(self.allocator, try std.fmt.allocPrintSentinel(self.allocator, "WAYLAND_SOCKET={d}", .{wl_fds[1]}, 0));

        var envp = try self.allocator.alloc(?[*:0]const u8, env_strings.items.len + 1);
        defer self.allocator.free(envp);
        for (env_strings.items, 0..) |entry, i| envp[i] = entry.ptr;
        envp[env_strings.items.len] = null;

        const wl_client = self.server.addClient(wl_fds[0]) orelse return error.ClientFailed;
        wl_fds[0] = -1;
        wl_client.on_disconnect = .{ .data = self, .call = mainloop.erase(onWaylandDisconnect) };
        self.wl_client = wl_client;

        const fork_rc = linux.fork();
        if (linux.errno(fork_rc) != .SUCCESS) {
            self.wl_client = null;
            return error.ForkFailed;
        }
        const pid: linux.pid_t = @intCast(fork_rc);
        if (pid == 0) {
            // Child process: async-signal-safe syscalls only.
            clearCloexec(wl_fds[1]);
            clearCloexec(wm_fds[1]);
            if (self.abstract_fd >= 0) clearCloexec(self.abstract_fd);
            if (self.unix_fd >= 0) clearCloexec(self.unix_fd);
            const devnull = linux.open("/dev/null", .{ .ACCMODE = .RDONLY }, 0);
            if (linux.errno(devnull) == .SUCCESS) {
                const null_fd: linux.fd_t = @intCast(devnull);
                _ = linux.dup2(null_fd, 0);
                if (null_fd > 2) _ = linux.close(null_fd);
            }
            _ = linux.execve(@ptrCast(&bin_z), @ptrCast(&argv), @ptrCast(envp.ptr));
            linux.exit_group(127);
        }

        // Parent process
        closeFd(self.io, wl_fds[1]);
        wl_fds[1] = -1;
        closeFd(self.io, wm_fds[1]);
        wm_fds[1] = -1;

        self.child_pid = pid;
        self.wm_fd = wm_fds[0];
        wm_fds[0] = -1;
        self.setup_done = false;
        self.wm_ready = false;
        self.seq = 0;
        self.next_xid = 1;
        self.in.clearRetainingCapacity();
        self.out.clearRetainingCapacity();
        self.pending.clearRetainingCapacity();
        self.wm_watch = self.server.loop.watch(self.wm_fd, self, wmReadable);

        // Immediately send X11 connection setup request; Xwayland replies once ready.
        const setup = x11.setupRequest();
        self.queueRaw(&setup);
        self.flush();
        std.log.info("xwayland: started on {s} (pid {d})", .{ self.display_name.slice(), pid });
    }

    fn onWaylandDisconnect(self: *XWayland, client: *wire.Client) void {
        if (self.wl_client == client) self.wl_client = null;
    }

    fn teardownSession(self: *XWayland, kill_child: bool) void {
        self.server.loop.cancel(&self.wm_watch);
        self.server.loop.cancel(&self.flush_timer);

        // Cancel pending clipboard transfers
        while (self.send_transfers.items.len > 0) {
            const tr = self.send_transfers.pop().?;
            tr.deinit();
        }
        for (self.recv_transfers.items) |tr| closeFd(self.io, tr.fd);
        self.recv_transfers.clearRetainingCapacity();
        for (0..2) |idx| {
            if (self.x11_owns[idx]) {
                self.x11_owns[idx] = false;
                if (!self.shutting_down) self.hooks.x11_selection_clear(self.hooks.context, idx == 1);
            }
            self.x11_targets[idx].clearRetainingCapacity();
            self.pending_target_names[idx] = 0;
        }

        // Destroy tracked X11 windows
        while (self.windows.items.len > 0) {
            const win = self.windows.pop().?;
            self.hooks.window_destroyed(self.hooks.context, win);
            win.deinit(self.allocator);
        }

        for (self.pending.items) |entry| {
            if (entry.kind == .intern_mime) self.allocator.free(entry.kind.intern_mime);
        }
        self.pending.clearRetainingCapacity();
        self.in.clearRetainingCapacity();
        self.out.clearRetainingCapacity();
        self.clearAtomCache();

        if (self.wm_fd >= 0) {
            closeFd(self.io, self.wm_fd);
            self.wm_fd = -1;
        }
        if (self.wl_client) |client| {
            client.on_disconnect = null;
            self.wl_client = null;
        }

        if (self.child_pid > 0) {
            const pid = self.child_pid;
            self.child_pid = 0;
            if (kill_child) {
                _ = linux.kill(pid, .TERM);
                var status: i32 = 0;
                var waited = false;
                for (0..50) |_| {
                    const rc = linux.waitpid(pid, &status, linux.W.NOHANG);
                    if (linux.errno(rc) == .SUCCESS and rc > 0) {
                        waited = true;
                        break;
                    }
                    if (linux.errno(rc) == .CHILD) {
                        waited = true;
                        break;
                    }
                    self.io.sleep(.fromMilliseconds(10), .awake) catch {};
                }
                if (!waited) {
                    _ = linux.kill(pid, .KILL);
                    _ = linux.waitpid(pid, &status, 0);
                }
            } else {
                var status: i32 = 0;
                _ = linux.waitpid(pid, &status, linux.W.NOHANG);
            }
        }

        self.setup_done = false;
        self.wm_ready = false;
        self.wm_window = 0;
        self.selection_window = 0;
        self.active_window = 0;
    }

    fn wmReadable(self: *XWayland, fd: linux.fd_t, events: u32) bool {
        if (events & std.posix.POLL.IN != 0) {
            var buf: [16384]u8 = undefined;
            while (true) {
                const rc = linux.recvfrom(fd, &buf, buf.len, linux.MSG.DONTWAIT, null, null);
                switch (linux.errno(rc)) {
                    .SUCCESS => {
                        if (rc == 0) {
                            self.handleDisconnect();
                            return false;
                        }
                        self.in.appendSlice(self.allocator, buf[0..rc]) catch |err| oom(err);
                    },
                    .AGAIN => break,
                    .INTR => continue,
                    else => {
                        self.handleDisconnect();
                        return false;
                    },
                }
            }
            self.processIncoming();
            self.flush();
        }
        if (events & (std.posix.POLL.HUP | std.posix.POLL.ERR) != 0 and self.wm_fd >= 0) {
            self.handleDisconnect();
            return false;
        }
        return self.wm_fd >= 0;
    }

    fn handleDisconnect(self: *XWayland) void {
        if (self.shutting_down) return;
        std.log.info("xwayland: disconnected on {s}", .{self.display_name.slice()});
        self.teardownSession(false);
        self.armListeners();
    }

    // ---- X11 Wire I/O ----

    fn queueRaw(self: *XWayland, bytes: []const u8) void {
        self.out.appendSlice(self.allocator, bytes) catch |err| oom(err);
    }

    fn nextSeq(self: *XWayland) u16 {
        self.seq +%= 1;
        return self.seq;
    }

    fn allocXid(self: *XWayland) u32 {
        const id = self.info.resource_id_base | (self.next_xid & self.info.resource_id_mask);
        self.next_xid +%= 1;
        return id;
    }

    fn flush(self: *XWayland) void {
        if (self.wm_fd < 0 or self.out.items.len == 0) return;
        while (self.out.items.len > 0) {
            const iov = [_]std.posix.iovec_const{.{ .base = self.out.items.ptr, .len = self.out.items.len }};
            const header: linux.msghdr_const = .{ .name = null, .namelen = 0, .iov = &iov, .iovlen = 1, .control = null, .controllen = 0, .flags = 0 };
            const rc = linux.sendmsg(self.wm_fd, &header, linux.MSG.NOSIGNAL | linux.MSG.DONTWAIT);
            switch (linux.errno(rc)) {
                .SUCCESS => {
                    if (rc == 0) break;
                    self.out.replaceRange(self.allocator, 0, rc, &.{}) catch |err| oom(err);
                },
                .INTR => continue,
                .AGAIN => {
                    if (self.flush_timer == 0) self.flush_timer = self.server.loop.timeout(5, self, retryFlush);
                    return;
                },
                else => {
                    self.out.clearRetainingCapacity();
                    return;
                },
            }
        }
        self.server.loop.cancel(&self.flush_timer);
    }

    fn retryFlush(self: *XWayland) bool {
        self.flush();
        if (self.out.items.len == 0) {
            self.flush_timer = 0;
            return false;
        }
        return true;
    }

    fn processIncoming(self: *XWayland) void {
        if (!self.setup_done) {
            if (self.in.items.len < 8) return;
            const additional = @as(usize, x11.readU16(self.in.items, 6)) * 4;
            const total = 8 + additional;
            if (self.in.items.len < total) return;
            const info = x11.parseSetup(self.in.items[0..total]) catch |err| {
                std.log.err("xwayland: X11 setup failed: {s}", .{@errorName(err)});
                self.handleDisconnect();
                return;
            };
            self.info = info;
            self.setup_done = true;
            self.in.replaceRange(self.allocator, 0, total, &.{}) catch |err| oom(err);
            self.beginInit();
        }

        while (self.wm_fd >= 0 and self.in.items.len >= 32) {
            const response_type = self.in.items[0] & 0x7f;
            if (response_type == 1) {
                // Reply: 32 + reply_len * 4 bytes
                const extra = @as(usize, x11.readU32(self.in.items, 4)) * 4;
                const total = 32 + extra;
                if (self.in.items.len < total) break;
                const reply = self.allocator.dupe(u8, self.in.items[0..total]) catch |err| oom(err);
                defer self.allocator.free(reply);
                self.in.replaceRange(self.allocator, 0, total, &.{}) catch |err| oom(err);
                self.handleReply(reply);
            } else {
                var packet: [32]u8 = undefined;
                @memcpy(&packet, self.in.items[0..32]);
                self.in.replaceRange(self.allocator, 0, 32, &.{}) catch |err| oom(err);
                if (response_type == 0) {
                    self.handleError(packet);
                } else {
                    self.handleEvent(response_type, packet);
                }
            }
        }
    }

    // ---- X11 Request Senders ----

    fn sendQueryExtension(self: *XWayland, name: []const u8, kind: @FieldType(Pending, "kind")) void {
        const pad = x11.pad4(name.len);
        const words: u16 = @intCast((8 + name.len + pad) / 4);
        var hdr: [8]u8 = @splat(0);
        hdr[0] = x11.OP_QUERY_EXTENSION;
        x11.writeU16(&hdr, 2, words);
        x11.writeU16(&hdr, 4, @intCast(name.len));
        self.queueRaw(&hdr);
        self.queueRaw(name);
        const zeros = [3]u8{ 0, 0, 0 };
        if (pad > 0) self.queueRaw(zeros[0..pad]);
        const seq = self.nextSeq();
        self.pending.append(self.allocator, .{ .seq = seq, .kind = kind }) catch |err| oom(err);
    }

    fn sendInternAtom(self: *XWayland, only_if_exists: bool, name: []const u8, kind: @FieldType(Pending, "kind")) void {
        const pad = x11.pad4(name.len);
        const words: u16 = @intCast((8 + name.len + pad) / 4);
        var hdr: [8]u8 = @splat(0);
        hdr[0] = x11.OP_INTERN_ATOM;
        hdr[1] = @intFromBool(only_if_exists);
        x11.writeU16(&hdr, 2, words);
        x11.writeU16(&hdr, 4, @intCast(name.len));
        self.queueRaw(&hdr);
        self.queueRaw(name);
        const zeros = [3]u8{ 0, 0, 0 };
        if (pad > 0) self.queueRaw(zeros[0..pad]);
        const seq = self.nextSeq();
        self.pending.append(self.allocator, .{ .seq = seq, .kind = kind }) catch |err| oom(err);
    }

    fn sendGetAtomName(self: *XWayland, atom: u32) void {
        var req: [8]u8 = @splat(0);
        req[0] = x11.OP_GET_ATOM_NAME;
        x11.writeU16(&req, 2, 2);
        x11.writeU32(&req, 4, atom);
        self.queueRaw(&req);
        const seq = self.nextSeq();
        self.pending.append(self.allocator, .{ .seq = seq, .kind = .{ .atom_name = atom } }) catch |err| oom(err);
    }

    fn sendCreateWindow(self: *XWayland, wid: u32, parent: u32, x: i16, y: i16, w: u16, h: u16, class: u16, mask: u32, values: []const u32) void {
        const words: u16 = @intCast(8 + values.len);
        var hdr: [32]u8 = @splat(0);
        hdr[0] = x11.OP_CREATE_WINDOW;
        hdr[1] = 0; // CopyFromParent depth
        x11.writeU16(&hdr, 2, words);
        x11.writeU32(&hdr, 4, wid);
        x11.writeU32(&hdr, 8, parent);
        x11.writeI16(&hdr, 12, x);
        x11.writeI16(&hdr, 14, y);
        x11.writeU16(&hdr, 16, w);
        x11.writeU16(&hdr, 18, h);
        x11.writeU16(&hdr, 20, 0); // border_width
        x11.writeU16(&hdr, 22, class);
        x11.writeU32(&hdr, 24, 0); // CopyFromParent visual
        x11.writeU32(&hdr, 28, mask);
        self.queueRaw(&hdr);
        for (values) |v| {
            var b: [4]u8 = undefined;
            x11.writeU32(&b, 0, v);
            self.queueRaw(&b);
        }
        _ = self.nextSeq();
    }

    fn sendChangeWindowAttributes(self: *XWayland, wid: u32, mask: u32, values: []const u32) void {
        const words: u16 = @intCast(3 + values.len);
        var hdr: [12]u8 = @splat(0);
        hdr[0] = x11.OP_CHANGE_WINDOW_ATTRIBUTES;
        x11.writeU16(&hdr, 2, words);
        x11.writeU32(&hdr, 4, wid);
        x11.writeU32(&hdr, 8, mask);
        self.queueRaw(&hdr);
        for (values) |v| {
            var b: [4]u8 = undefined;
            x11.writeU32(&b, 0, v);
            self.queueRaw(&b);
        }
        _ = self.nextSeq();
    }

    fn sendMapWindow(self: *XWayland, wid: u32) void {
        var req: [8]u8 = @splat(0);
        req[0] = x11.OP_MAP_WINDOW;
        x11.writeU16(&req, 2, 2);
        x11.writeU32(&req, 4, wid);
        self.queueRaw(&req);
        _ = self.nextSeq();
    }

    fn sendConfigureWindow(self: *XWayland, wid: u32, mask: u16, values: []const u32) void {
        const words: u16 = @intCast(3 + values.len);
        var hdr: [12]u8 = @splat(0);
        hdr[0] = x11.OP_CONFIGURE_WINDOW;
        x11.writeU16(&hdr, 2, words);
        x11.writeU32(&hdr, 4, wid);
        x11.writeU16(&hdr, 8, mask);
        self.queueRaw(&hdr);
        for (values) |v| {
            var b: [4]u8 = undefined;
            x11.writeU32(&b, 0, v);
            self.queueRaw(&b);
        }
        _ = self.nextSeq();
    }

    fn sendSyntheticConfigureNotify(self: *XWayland, win: *const Window) void {
        var ev: [32]u8 = @splat(0);
        ev[0] = x11.EV_CONFIGURE_NOTIFY;
        x11.writeU32(&ev, 4, win.id);
        x11.writeU32(&ev, 8, win.id);
        x11.writeU32(&ev, 12, 0);
        x11.writeI16(&ev, 16, @intCast(std.math.clamp(win.x, -32768, 32767)));
        x11.writeI16(&ev, 18, @intCast(std.math.clamp(win.y, -32768, 32767)));
        x11.writeU16(&ev, 20, @intCast(std.math.clamp(win.width, 1, 65535)));
        x11.writeU16(&ev, 22, @intCast(std.math.clamp(win.height, 1, 65535)));
        x11.writeU16(&ev, 24, 0);
        ev[26] = @intFromBool(win.override_redirect);
        self.sendEvent(false, win.id, x11.MASK_STRUCTURE_NOTIFY, ev);
    }

    fn sendChangeProperty(self: *XWayland, mode: u8, wid: u32, prop: u32, prop_type: u32, format: u8, data: []const u8) void {
        const unit: usize = format / 8;
        const count: u32 = @intCast(data.len / unit);
        const pad = x11.pad4(data.len);
        const words: u16 = @intCast((24 + data.len + pad) / 4);
        var hdr: [24]u8 = @splat(0);
        hdr[0] = x11.OP_CHANGE_PROPERTY;
        hdr[1] = mode;
        x11.writeU16(&hdr, 2, words);
        x11.writeU32(&hdr, 4, wid);
        x11.writeU32(&hdr, 8, prop);
        x11.writeU32(&hdr, 12, prop_type);
        hdr[16] = format;
        x11.writeU32(&hdr, 20, count);
        self.queueRaw(&hdr);
        if (data.len > 0) self.queueRaw(data);
        const zeros = [3]u8{ 0, 0, 0 };
        if (pad > 0) self.queueRaw(zeros[0..pad]);
        _ = self.nextSeq();
    }

    fn sendChangePropertyU32(self: *XWayland, wid: u32, prop: u32, prop_type: u32, values: []const u32) void {
        var bytes: [256]u8 = undefined;
        const count = @min(values.len, bytes.len / 4);
        for (values[0..count], 0..) |v, i| x11.writeU32(&bytes, i * 4, v);
        self.sendChangeProperty(x11.PROP_REPLACE, wid, prop, prop_type, 32, bytes[0 .. count * 4]);
    }

    fn sendChangePropertyChunked(self: *XWayland, wid: u32, prop: u32, prop_type: u32, data: []const u8) void {
        const max_chunk: usize = 65536;
        if (data.len <= max_chunk) {
            self.sendChangeProperty(x11.PROP_REPLACE, wid, prop, prop_type, 8, data);
            return;
        }
        var offset: usize = 0;
        var mode: u8 = x11.PROP_REPLACE;
        while (offset < data.len) {
            const end = @min(offset + max_chunk, data.len);
            self.sendChangeProperty(mode, wid, prop, prop_type, 8, data[offset..end]);
            mode = x11.PROP_APPEND;
            offset = end;
        }
    }

    fn sendGetProperty(self: *XWayland, delete: bool, wid: u32, prop: u32, prop_type: u32, long_offset: u32, long_length: u32, kind: @FieldType(Pending, "kind")) void {
        var req: [24]u8 = @splat(0);
        req[0] = x11.OP_GET_PROPERTY;
        req[1] = @intFromBool(delete);
        x11.writeU16(&req, 2, 6);
        x11.writeU32(&req, 4, wid);
        x11.writeU32(&req, 8, prop);
        x11.writeU32(&req, 12, prop_type);
        x11.writeU32(&req, 16, long_offset);
        x11.writeU32(&req, 20, long_length);
        self.queueRaw(&req);
        const seq = self.nextSeq();
        self.pending.append(self.allocator, .{ .seq = seq, .kind = kind }) catch |err| oom(err);
    }

    fn sendSetSelectionOwner(self: *XWayland, owner: u32, selection: u32, time: u32) void {
        var req: [16]u8 = @splat(0);
        req[0] = x11.OP_SET_SELECTION_OWNER;
        x11.writeU16(&req, 2, 4);
        x11.writeU32(&req, 4, owner);
        x11.writeU32(&req, 8, selection);
        x11.writeU32(&req, 12, time);
        self.queueRaw(&req);
        _ = self.nextSeq();
    }

    fn sendConvertSelection(self: *XWayland, requestor: u32, selection: u32, target: u32, property: u32, time: u32) void {
        var req: [24]u8 = @splat(0);
        req[0] = x11.OP_CONVERT_SELECTION;
        x11.writeU16(&req, 2, 6);
        x11.writeU32(&req, 4, requestor);
        x11.writeU32(&req, 8, selection);
        x11.writeU32(&req, 12, target);
        x11.writeU32(&req, 16, property);
        x11.writeU32(&req, 20, time);
        self.queueRaw(&req);
        _ = self.nextSeq();
    }

    fn sendEvent(self: *XWayland, propagate: bool, destination: u32, event_mask: u32, event: [32]u8) void {
        var hdr: [12]u8 = @splat(0);
        hdr[0] = x11.OP_SEND_EVENT;
        hdr[1] = @intFromBool(propagate);
        x11.writeU16(&hdr, 2, 11);
        x11.writeU32(&hdr, 4, destination);
        x11.writeU32(&hdr, 8, event_mask);
        self.queueRaw(&hdr);
        self.queueRaw(&event);
        _ = self.nextSeq();
    }

    fn sendClientMessage(self: *XWayland, destination: u32, event_mask: u32, window: u32, msg_type: u32, data: [5]u32) void {
        var ev: [32]u8 = @splat(0);
        ev[0] = x11.EV_CLIENT_MESSAGE;
        ev[1] = 32;
        x11.writeU32(&ev, 4, window);
        x11.writeU32(&ev, 8, msg_type);
        for (data, 0..) |v, i| x11.writeU32(&ev, 12 + i * 4, v);
        self.sendEvent(false, destination, event_mask, ev);
    }

    fn sendSelectionNotify(self: *XWayland, requestor: u32, selection: u32, target: u32, property: u32, time: u32) void {
        var ev: [32]u8 = @splat(0);
        ev[0] = x11.EV_SELECTION_NOTIFY;
        x11.writeU32(&ev, 4, time);
        x11.writeU32(&ev, 8, requestor);
        x11.writeU32(&ev, 12, selection);
        x11.writeU32(&ev, 16, target);
        x11.writeU32(&ev, 20, property);
        self.sendEvent(false, requestor, 0, ev);
    }

    fn sendSetInputFocus(self: *XWayland, revert_to: u8, focus: u32, time: u32) void {
        var req: [12]u8 = @splat(0);
        req[0] = x11.OP_SET_INPUT_FOCUS;
        req[1] = revert_to;
        x11.writeU16(&req, 2, 3);
        x11.writeU32(&req, 4, focus);
        x11.writeU32(&req, 8, time);
        self.queueRaw(&req);
        _ = self.nextSeq();
    }

    fn sendKillClient(self: *XWayland, resource: u32) void {
        var req: [8]u8 = @splat(0);
        req[0] = x11.OP_KILL_CLIENT;
        x11.writeU16(&req, 2, 2);
        x11.writeU32(&req, 4, resource);
        self.queueRaw(&req);
        _ = self.nextSeq();
    }

    fn sendCompositeRedirectSubwindows(self: *XWayland, wid: u32, update: u8) void {
        if (self.composite_opcode == 0) return;
        var req: [12]u8 = @splat(0);
        req[0] = self.composite_opcode;
        req[1] = x11.COMPOSITE_REDIRECT_SUBWINDOWS;
        x11.writeU16(&req, 2, 3);
        x11.writeU32(&req, 4, wid);
        req[8] = update;
        self.queueRaw(&req);
        _ = self.nextSeq();
    }

    fn sendXFixesQueryVersion(self: *XWayland) void {
        if (self.xfixes_opcode == 0) return;
        var req: [12]u8 = @splat(0);
        req[0] = self.xfixes_opcode;
        req[1] = x11.XFIXES_QUERY_VERSION;
        x11.writeU16(&req, 2, 3);
        x11.writeU32(&req, 4, 5);
        x11.writeU32(&req, 8, 0);
        self.queueRaw(&req);
        _ = self.nextSeq();
    }

    fn sendXFixesSelectSelectionInput(self: *XWayland, wid: u32, selection: u32, mask: u32) void {
        if (self.xfixes_opcode == 0) return;
        var req: [16]u8 = @splat(0);
        req[0] = self.xfixes_opcode;
        req[1] = x11.XFIXES_SELECT_SELECTION_INPUT;
        x11.writeU16(&req, 2, 4);
        x11.writeU32(&req, 4, wid);
        x11.writeU32(&req, 8, selection);
        x11.writeU32(&req, 12, mask);
        self.queueRaw(&req);
        _ = self.nextSeq();
    }

    fn sendQueryTree(self: *XWayland, wid: u32) void {
        var req: [8]u8 = @splat(0);
        req[0] = x11.OP_QUERY_TREE;
        x11.writeU16(&req, 2, 2);
        x11.writeU32(&req, 4, wid);
        self.queueRaw(&req);
        const seq = self.nextSeq();
        self.pending.append(self.allocator, .{ .seq = seq, .kind = .query_tree }) catch |err| oom(err);
    }

    // ---- Initialization ----

    fn beginInit(self: *XWayland) void {
        self.init_remaining = 2 + atom_specs.len;
        self.sendQueryExtension("Composite", .init_composite);
        self.sendQueryExtension("XFIXES", .init_xfixes);
        inline for (atom_specs, 0..) |spec, idx| {
            self.sendInternAtom(false, spec[1], .{ .init_atom = idx });
        }
        self.flush();
    }

    fn finishInit(self: *XWayland) void {
        self.wm_ready = true;

        // Pre-populate predefined atoms in name cache
        self.cacheAtom(x11.ATOM_STRING, "STRING");

        // Redirect all root subwindows so Xwayland composites each window into its own wl_surface
        self.sendCompositeRedirectSubwindows(self.info.root, x11.COMPOSITE_UPDATE_MANUAL);

        // Select SubstructureRedirect + SubstructureNotify + PropertyChange on root window
        self.sendChangeWindowAttributes(self.info.root, x11.ATTR_EVENT_MASK, &.{
            x11.MASK_SUBSTRUCTURE_REDIRECT | x11.MASK_SUBSTRUCTURE_NOTIFY | x11.MASK_PROPERTY_CHANGE,
        });

        // Create WM selection / EWMH identity window
        self.wm_window = self.allocXid();
        self.sendCreateWindow(
            self.wm_window,
            self.info.root,
            0,
            0,
            1,
            1,
            x11.CLASS_INPUT_ONLY,
            x11.ATTR_OVERRIDE_REDIRECT | x11.ATTR_EVENT_MASK,
            &.{ 1, x11.MASK_PROPERTY_CHANGE },
        );
        self.sendChangePropertyU32(self.info.root, self.atoms.net_supporting_wm_check, x11.ATOM_WINDOW, &.{self.wm_window});
        self.sendChangePropertyU32(self.wm_window, self.atoms.net_supporting_wm_check, x11.ATOM_WINDOW, &.{self.wm_window});
        self.sendChangeProperty(x11.PROP_REPLACE, self.wm_window, self.atoms.net_wm_name, self.atoms.utf8_string, 8, "desktop-zig");
        self.sendChangePropertyU32(self.info.root, self.atoms.net_supported, x11.ATOM_ATOM, &.{
            self.atoms.net_supported,
            self.atoms.net_supporting_wm_check,
            self.atoms.net_active_window,
            self.atoms.net_wm_name,
            self.atoms.net_wm_state,
            self.atoms.net_wm_state_fullscreen,
            self.atoms.net_wm_state_maximized_vert,
            self.atoms.net_wm_state_maximized_horz,
            self.atoms.net_wm_state_focused,
            self.atoms.net_wm_state_modal,
            self.atoms.net_wm_window_type,
            self.atoms.net_wm_window_type_normal,
            self.atoms.net_wm_window_type_dialog,
            self.atoms.net_wm_window_type_utility,
            self.atoms.net_wm_window_type_splash,
            self.atoms.net_wm_moveresize,
            self.atoms.net_close_window,
        });
        self.sendChangePropertyU32(self.info.root, self.atoms.net_active_window, x11.ATOM_WINDOW, &.{0});

        // Claim WM_S0 and _NET_WM_CM_S0
        self.sendSetSelectionOwner(self.wm_window, self.atoms.wm_s0, 0);
        self.sendSetSelectionOwner(self.wm_window, self.atoms.net_wm_cm_s0, 0);
        self.sendClientMessage(self.info.root, x11.MASK_STRUCTURE_NOTIFY, self.info.root, self.atoms.manager, .{ 0, self.atoms.wm_s0, self.wm_window, 0, 0 });

        // Create clipboard selection window and enable XFixes selection notifications
        self.selection_window = self.allocXid();
        self.sendCreateWindow(
            self.selection_window,
            self.info.root,
            0,
            0,
            1,
            1,
            x11.CLASS_INPUT_ONLY,
            x11.ATTR_OVERRIDE_REDIRECT | x11.ATTR_EVENT_MASK,
            &.{ 1, x11.MASK_PROPERTY_CHANGE },
        );
        if (self.xfixes_opcode != 0) {
            self.sendXFixesQueryVersion();
            self.sendXFixesSelectSelectionInput(self.selection_window, self.atoms.clipboard, x11.XFIXES_SELECTION_MASK);
            self.sendXFixesSelectSelectionInput(self.selection_window, x11.ATOM_PRIMARY, x11.XFIXES_SELECTION_MASK);
        }

        // Sync any existing Wayland selections into X11
        self.syncWaylandSelection(false);
        self.syncWaylandSelection(true);

        // Adopt any windows created before SubstructureRedirect took effect
        self.sendQueryTree(self.info.root);
        self.flush();
    }

    fn cacheAtom(self: *XWayland, atom: u32, name: []const u8) void {
        if (atom == 0 or name.len == 0) return;
        if (self.atom_names.contains(atom)) return;
        const copy = self.allocator.dupe(u8, name) catch |err| oom(err);
        self.atom_names.put(self.allocator, atom, copy) catch {
            self.allocator.free(copy);
            return;
        };
        self.name_atoms.put(self.allocator, copy, atom) catch {};
    }

    // ---- Reply & Error Dispatch ----

    fn popPending(self: *XWayland, seq: u16) ?Pending {
        for (self.pending.items, 0..) |entry, i| {
            if (entry.seq == seq) return self.pending.orderedRemove(i);
        }
        return null;
    }

    fn handleError(self: *XWayland, packet: [32]u8) void {
        const seq = x11.readU16(&packet, 2);
        const entry = self.popPending(seq) orelse return;
        switch (entry.kind) {
            .init_composite, .init_xfixes, .init_atom => {
                if (self.init_remaining > 0) self.init_remaining -= 1;
                if (self.init_remaining == 0 and !self.wm_ready) self.finishInit();
            },
            .intern_mime => |name| self.allocator.free(name),
            .atom_name => {
                for (0..2) |idx| {
                    if (self.pending_target_names[idx] > 0) {
                        self.pending_target_names[idx] -= 1;
                        if (self.pending_target_names[idx] == 0) self.publishX11Selection(idx == 1);
                    }
                }
            },
            .selection_data => |tid| self.failRecvTransfer(tid),
            else => {},
        }
    }

    fn handleReply(self: *XWayland, reply: []const u8) void {
        const seq = x11.readU16(reply, 2);
        const entry = self.popPending(seq) orelse return;
        switch (entry.kind) {
            .init_composite => {
                if (reply[8] != 0) self.composite_opcode = reply[9];
                self.initStepDone();
            },
            .init_xfixes => {
                if (reply[8] != 0) {
                    self.xfixes_opcode = reply[9];
                    self.xfixes_first_event = reply[10];
                }
                self.initStepDone();
            },
            .init_atom => |idx| {
                const atom = x11.readU32(reply, 8);
                inline for (atom_specs, 0..) |spec, i| {
                    if (i == idx) {
                        @field(self.atoms, spec[0]) = atom;
                        self.cacheAtom(atom, spec[1]);
                    }
                }
                self.initStepDone();
            },
            .intern_mime => |name| {
                defer self.allocator.free(name);
                const atom = x11.readU32(reply, 8);
                self.cacheAtom(atom, name);
            },
            .atom_name => |atom| {
                const name_len = x11.readU16(reply, 8);
                if (32 + name_len <= reply.len) {
                    self.cacheAtom(atom, reply[32 .. 32 + name_len]);
                }
                for (0..2) |idx| {
                    if (self.pending_target_names[idx] > 0) {
                        self.pending_target_names[idx] -= 1;
                        if (self.pending_target_names[idx] == 0) self.publishX11Selection(idx == 1);
                    }
                }
            },
            .query_tree => {
                const count: usize = x11.readU16(reply, 16);
                if (32 + count * 4 <= reply.len) {
                    for (0..count) |i| {
                        const wid = x11.readU32(reply, 32 + i * 4);
                        if (wid != self.wm_window and wid != self.selection_window and self.findWindow(wid) == null) {
                            _ = self.createWindow(wid, 0, 0, 1, 1, false);
                        }
                    }
                }
            },
            .window_prop => |info| {
                const win = self.findWindow(info.win_id) orelse return;
                self.applyProperty(win, info.prop, reply);
            },
            .selection_targets => |is_primary| {
                self.handleTargetsReply(is_primary, reply);
            },
            .selection_data => |tid| {
                self.handleSelectionDataReply(tid, reply);
            },
        }
    }

    fn initStepDone(self: *XWayland) void {
        if (self.init_remaining > 0) self.init_remaining -= 1;
        if (self.init_remaining == 0 and !self.wm_ready) self.finishInit();
    }

    // ---- Event Dispatch ----

    fn handleEvent(self: *XWayland, code: u8, ev: [32]u8) void {
        if (self.xfixes_first_event != 0 and code == self.xfixes_first_event) {
            self.handleXFixesSelectionNotify(ev);
            return;
        }
        switch (code) {
            x11.EV_CREATE_NOTIFY => self.handleCreateNotify(ev),
            x11.EV_DESTROY_NOTIFY => self.handleDestroyNotify(ev),
            x11.EV_UNMAP_NOTIFY => self.handleUnmapNotify(ev),
            x11.EV_MAP_NOTIFY => self.handleMapNotify(ev),
            x11.EV_MAP_REQUEST => self.handleMapRequest(ev),
            x11.EV_CONFIGURE_NOTIFY => self.handleConfigureNotify(ev),
            x11.EV_CONFIGURE_REQUEST => self.handleConfigureRequest(ev),
            x11.EV_PROPERTY_NOTIFY => self.handlePropertyNotify(ev),
            x11.EV_CLIENT_MESSAGE => self.handleClientMessage(ev),
            x11.EV_SELECTION_REQUEST => self.handleSelectionRequest(ev),
            x11.EV_SELECTION_NOTIFY => self.handleSelectionNotify(ev),
            x11.EV_SELECTION_CLEAR => self.handleSelectionClear(ev),
            else => {},
        }
    }

    pub fn findWindow(self: *XWayland, id: u32) ?*Window {
        for (self.windows.items) |win| if (win.id == id) return win;
        return null;
    }

    fn createWindow(self: *XWayland, id: u32, x: i32, y: i32, w: i32, h: i32, override_redirect: bool) *Window {
        const win = self.allocator.create(Window) catch |err| oom(err);
        self.stack_seq += 1;
        win.* = .{
            .id = id,
            .override_redirect = override_redirect,
            .x = x,
            .y = y,
            .width = @max(1, w),
            .height = @max(1, h),
            .requested = .{ .x = x, .y = y, .width = @max(1, w), .height = @max(1, h) },
            .stack_order = self.stack_seq,
        };
        self.windows.append(self.allocator, win) catch |err| oom(err);
        if (!override_redirect) {
            self.sendChangeWindowAttributes(id, x11.ATTR_EVENT_MASK, &.{x11.MASK_PROPERTY_CHANGE});
        }
        return win;
    }

    fn handleCreateNotify(self: *XWayland, ev: [32]u8) void {
        const parent = x11.readU32(&ev, 4);
        const wid = x11.readU32(&ev, 8);
        if (parent != self.info.root) return;
        if (wid == self.wm_window or wid == self.selection_window) return;
        if (self.findWindow(wid) != null) return;
        const x: i32 = x11.readI16(&ev, 12);
        const y: i32 = x11.readI16(&ev, 14);
        const w: i32 = x11.readU16(&ev, 16);
        const h: i32 = x11.readU16(&ev, 18);
        const override_redirect = ev[22] != 0;
        _ = self.createWindow(wid, x, y, w, h, override_redirect);
    }

    fn handleDestroyNotify(self: *XWayland, ev: [32]u8) void {
        const wid = x11.readU32(&ev, 8);
        for (self.windows.items, 0..) |win, i| {
            if (win.id != wid) continue;
            _ = self.windows.orderedRemove(i);
            if (self.active_window == wid) self.active_window = 0;
            self.hooks.window_destroyed(self.hooks.context, win);
            win.deinit(self.allocator);
            return;
        }
    }

    fn handleMapRequest(self: *XWayland, ev: [32]u8) void {
        const wid = x11.readU32(&ev, 8);
        const win = self.findWindow(wid) orelse self.createWindow(wid, 0, 0, 640, 480, false);
        win.override_redirect = false;
        win.map_requested = true;
        self.requestAllProperties(win.id);
        self.sendChangePropertyU32(win.id, self.atoms.wm_state, self.atoms.wm_state, &.{ 1, 0 });
        self.hooks.window_map_request(self.hooks.context, win);
        win.x11_mapped = true;
        self.sendMapWindow(win.id);
    }

    fn handleMapNotify(self: *XWayland, ev: [32]u8) void {
        const wid = x11.readU32(&ev, 8);
        const override_redirect = ev[12] != 0;
        const win = self.findWindow(wid) orelse return;
        win.override_redirect = override_redirect;
        win.x11_mapped = true;
        self.stack_seq += 1;
        win.stack_order = self.stack_seq;
        if (!override_redirect and !win.map_requested) {
            win.map_requested = true;
            self.requestAllProperties(win.id);
            self.hooks.window_map_request(self.hooks.context, win);
        }
        self.hooks.window_mapped(self.hooks.context, win, true);
        if (override_redirect) self.hooks.repaint(self.hooks.context);
    }

    fn handleUnmapNotify(self: *XWayland, ev: [32]u8) void {
        const wid = x11.readU32(&ev, 8);
        const win = self.findWindow(wid) orelse return;
        win.x11_mapped = false;
        win.map_requested = false;
        if (!win.override_redirect) {
            self.sendChangePropertyU32(win.id, self.atoms.wm_state, self.atoms.wm_state, &.{ 0, 0 });
        }
        self.hooks.window_mapped(self.hooks.context, win, false);
        if (win.override_redirect) self.hooks.repaint(self.hooks.context);
    }

    fn handleConfigureNotify(self: *XWayland, ev: [32]u8) void {
        const wid = x11.readU32(&ev, 8);
        const win = self.findWindow(wid) orelse return;
        const x: i32 = x11.readI16(&ev, 16);
        const y: i32 = x11.readI16(&ev, 18);
        const w: i32 = @max(1, @as(i32, x11.readU16(&ev, 20)));
        const h: i32 = @max(1, @as(i32, x11.readU16(&ev, 22)));
        const override_redirect = ev[26] != 0;
        const changed = win.x != x or win.y != y or win.width != w or win.height != h or win.override_redirect != override_redirect;
        win.x = x;
        win.y = y;
        win.width = w;
        win.height = h;
        win.override_redirect = override_redirect;
        if (override_redirect and x11.readU32(&ev, 12) != 0) {
            self.stack_seq += 1;
            win.stack_order = self.stack_seq;
        }
        if (changed) self.hooks.repaint(self.hooks.context);
    }

    fn handleConfigureRequest(self: *XWayland, ev: [32]u8) void {
        const stack_mode: u32 = ev[1];
        const wid = x11.readU32(&ev, 8);
        const mask = x11.readU16(&ev, 26);
        const win = self.findWindow(wid) orelse return;

        if (mask & x11.CW_X != 0) {
            win.requested.x = x11.readI16(&ev, 16);
            win.has_position = true;
        }
        if (mask & x11.CW_Y != 0) {
            win.requested.y = x11.readI16(&ev, 18);
            win.has_position = true;
        }
        if (mask & x11.CW_WIDTH != 0) win.requested.width = @max(1, @as(i32, x11.readU16(&ev, 20)));
        if (mask & x11.CW_HEIGHT != 0) win.requested.height = @max(1, @as(i32, x11.readU16(&ev, 22)));

        if (!win.x11_mapped or win.override_redirect or (!win.maximized and !win.fullscreen)) {
            if (mask & x11.CW_X != 0) win.x = win.requested.x;
            if (mask & x11.CW_Y != 0) win.y = win.requested.y;
            if (mask & x11.CW_WIDTH != 0) win.width = win.requested.width;
            if (mask & x11.CW_HEIGHT != 0) win.height = win.requested.height;
            var values: [6]u32 = undefined;
            var out_mask: u16 = 0;
            var count: usize = 0;
            if (mask & x11.CW_X != 0) {
                out_mask |= x11.CW_X;
                values[count] = @bitCast(win.x);
                count += 1;
            }
            if (mask & x11.CW_Y != 0) {
                out_mask |= x11.CW_Y;
                values[count] = @bitCast(win.y);
                count += 1;
            }
            if (mask & x11.CW_WIDTH != 0) {
                out_mask |= x11.CW_WIDTH;
                values[count] = @intCast(win.width);
                count += 1;
            }
            if (mask & x11.CW_HEIGHT != 0) {
                out_mask |= x11.CW_HEIGHT;
                values[count] = @intCast(win.height);
                count += 1;
            }
            out_mask |= x11.CW_BORDER_WIDTH;
            values[count] = 0;
            count += 1;
            if (mask & x11.CW_STACK_MODE != 0 and stack_mode == x11.STACK_ABOVE) {
                out_mask |= x11.CW_STACK_MODE;
                values[count] = x11.STACK_ABOVE;
                count += 1;
            }
            self.sendConfigureWindow(win.id, out_mask, values[0..count]);
            self.hooks.window_changed(self.hooks.context, win);
        } else {
            // Maximized/fullscreen windows keep WM-assigned geometry; send ICCCM synthetic ConfigureNotify.
            self.sendSyntheticConfigureNotify(win);
        }
    }

    fn handlePropertyNotify(self: *XWayland, ev: [32]u8) void {
        const wid = x11.readU32(&ev, 4);
        const atom = x11.readU32(&ev, 8);
        const state = ev[16]; // 0 = NewValue, 1 = Delete

        // Check INCR clipboard transfer on our selection window
        if (wid == self.selection_window and state == 0) {
            for (self.recv_transfers.items) |tr| {
                if (tr.incr and tr.property == atom) {
                    self.sendGetProperty(true, self.selection_window, tr.property, 0, 0, 0x100000, .{ .selection_data = tr.id });
                    return;
                }
            }
            return;
        }

        const win = self.findWindow(wid) orelse return;
        const prop: PropKind = if (atom == self.atoms.net_wm_name) .net_wm_name else if (atom == x11.ATOM_WM_NAME) .wm_name else if (atom == x11.ATOM_WM_CLASS) .wm_class else if (atom == x11.ATOM_WM_TRANSIENT_FOR) .wm_transient_for else if (atom == x11.ATOM_WM_NORMAL_HINTS) .wm_normal_hints else if (atom == self.atoms.wm_protocols) .wm_protocols else if (atom == x11.ATOM_WM_HINTS) .wm_hints else if (atom == self.atoms.net_wm_window_type) .net_wm_window_type else if (atom == self.atoms.net_wm_state) .net_wm_state else return;
        self.requestProperty(win.id, prop);
    }

    fn requestAllProperties(self: *XWayland, wid: u32) void {
        inline for (std.meta.tags(PropKind)) |prop| {
            self.requestProperty(wid, prop);
        }
    }

    fn requestProperty(self: *XWayland, wid: u32, prop: PropKind) void {
        const atom: u32 = switch (prop) {
            .net_wm_name => self.atoms.net_wm_name,
            .wm_name => x11.ATOM_WM_NAME,
            .wm_class => x11.ATOM_WM_CLASS,
            .wm_transient_for => x11.ATOM_WM_TRANSIENT_FOR,
            .wm_normal_hints => x11.ATOM_WM_NORMAL_HINTS,
            .wm_protocols => self.atoms.wm_protocols,
            .wm_hints => x11.ATOM_WM_HINTS,
            .net_wm_window_type => self.atoms.net_wm_window_type,
            .net_wm_state => self.atoms.net_wm_state,
        };
        if (atom == 0) return;
        self.sendGetProperty(false, wid, atom, 0, 0, 1024, .{ .window_prop = .{ .win_id = wid, .prop = prop } });
    }

    fn applyProperty(self: *XWayland, win: *Window, prop: PropKind, reply: []const u8) void {
        const format = reply[1];
        const value_len = x11.readU32(reply, 16);
        const unit: usize = format / 8;
        const byte_len: usize = @as(usize, value_len) * unit;
        if (unit == 0 or 32 + byte_len > reply.len) {
            if (prop == .wm_transient_for) win.transient_for = 0;
            return;
        }
        const data = reply[32 .. 32 + byte_len];

        switch (prop) {
            .net_wm_name => {
                if (format != 8) return;
                self.allocator.free(win.title);
                win.title = self.allocator.dupe(u8, data) catch |err| oom(err);
                win.net_wm_name_set = data.len > 0;
            },
            .wm_name => {
                if (format != 8 or win.net_wm_name_set) return;
                self.allocator.free(win.title);
                win.title = self.allocator.dupe(u8, data) catch |err| oom(err);
            },
            .wm_class => {
                if (format != 8) return;
                // WM_CLASS is "instance\0class\0" — prefer class, fallback to instance.
                const first_nul = std.mem.indexOfScalar(u8, data, 0) orelse data.len;
                const instance = data[0..first_nul];
                var class_name: []const u8 = "";
                if (first_nul + 1 < data.len) {
                    const rest = data[first_nul + 1 ..];
                    const second_nul = std.mem.indexOfScalar(u8, rest, 0) orelse rest.len;
                    class_name = rest[0..second_nul];
                }
                const chosen = if (class_name.len > 0) class_name else instance;
                self.allocator.free(win.app_id);
                win.app_id = self.allocator.dupe(u8, chosen) catch |err| oom(err);
            },
            .wm_transient_for => {
                if (format != 32 or data.len < 4) return;
                win.transient_for = x11.readU32(data, 0);
            },
            .wm_normal_hints => {
                if (format != 32 or data.len < 4) return;
                const flags = x11.readU32(data, 0);
                if (flags & (1 << 4) != 0 and data.len >= 28) {
                    // PMinSize: fields 5, 6 (offsets 20, 24)
                    win.min_size = .{ @intCast(x11.readU32(data, 20)), @intCast(x11.readU32(data, 24)) };
                } else {
                    win.min_size = .{ 0, 0 };
                }
                if (flags & (1 << 5) != 0 and data.len >= 36) {
                    // PMaxSize: fields 7, 8 (offsets 28, 32)
                    win.max_size = .{ @intCast(x11.readU32(data, 28)), @intCast(x11.readU32(data, 32)) };
                } else {
                    win.max_size = .{ 0, 0 };
                }
            },
            .wm_protocols => {
                if (format != 32) return;
                win.delete_window = false;
                win.take_focus = false;
                var off: usize = 0;
                while (off + 4 <= data.len) : (off += 4) {
                    const atom = x11.readU32(data, off);
                    if (atom == self.atoms.wm_delete_window) win.delete_window = true;
                    if (atom == self.atoms.wm_take_focus) win.take_focus = true;
                }
            },
            .wm_hints => {
                if (format != 32 or data.len < 8) return;
                const flags = x11.readU32(data, 0);
                if (flags & 1 != 0) {
                    win.input_hint = x11.readU32(data, 4) != 0;
                }
            },
            .net_wm_window_type => {
                if (format != 32 or data.len < 4) return;
                win.window_type = .normal;
                var off: usize = 0;
                while (off + 4 <= data.len) : (off += 4) {
                    const atom = x11.readU32(data, off);
                    if (atom == self.atoms.net_wm_window_type_dialog) {
                        win.window_type = .dialog;
                        break;
                    } else if (atom == self.atoms.net_wm_window_type_utility or atom == self.atoms.net_wm_window_type_toolbar) {
                        win.window_type = .utility;
                        break;
                    } else if (atom == self.atoms.net_wm_window_type_splash) {
                        win.window_type = .splash;
                        break;
                    } else if (atom == self.atoms.net_wm_window_type_menu or atom == self.atoms.net_wm_window_type_dropdown_menu or atom == self.atoms.net_wm_window_type_popup_menu or atom == self.atoms.net_wm_window_type_tooltip or atom == self.atoms.net_wm_window_type_notification or atom == self.atoms.net_wm_window_type_combo or atom == self.atoms.net_wm_window_type_dnd) {
                        win.window_type = .popup;
                        break;
                    } else if (atom == self.atoms.net_wm_window_type_normal) {
                        win.window_type = .normal;
                        break;
                    }
                }
            },
            .net_wm_state => {
                if (format != 32) return;
                var fullscreen = false;
                var max_v = false;
                var max_h = false;
                var off: usize = 0;
                while (off + 4 <= data.len) : (off += 4) {
                    const atom = x11.readU32(data, off);
                    if (atom == self.atoms.net_wm_state_fullscreen) fullscreen = true;
                    if (atom == self.atoms.net_wm_state_maximized_vert) max_v = true;
                    if (atom == self.atoms.net_wm_state_maximized_horz) max_h = true;
                }
                if (!win.x11_mapped) {
                    win.fullscreen = fullscreen;
                    if (max_v and max_h) win.maximized = true;
                }
            },
        }
        self.hooks.window_changed(self.hooks.context, win);
    }

    fn handleClientMessage(self: *XWayland, ev: [32]u8) void {
        const format = ev[1];
        const wid = x11.readU32(&ev, 4);
        const msg_type = x11.readU32(&ev, 8);
        if (format != 32) return;
        const d0 = x11.readU32(&ev, 12);
        const d1 = x11.readU32(&ev, 16);
        const d2 = x11.readU32(&ev, 20);

        const win = self.findWindow(wid) orelse return;
        if (msg_type == self.atoms.wl_surface_serial) {
            const serial: u64 = @as(u64, d0) | (@as(u64, d1) << 32);
            win.surface_serial = serial;
            self.hooks.pair_surface_serial(self.hooks.context, win, serial);
        } else if (msg_type == self.atoms.wl_surface_id) {
            win.surface_id = d0;
            self.hooks.pair_surface_id(self.hooks.context, win, d0);
        } else if (msg_type == self.atoms.net_wm_state) {
            var change: StateChange = .{};
            for ([_]u32{ d1, d2 }) |prop| {
                if (prop == 0) continue;
                if (prop == self.atoms.net_wm_state_fullscreen) {
                    change.fullscreen = switch (d0) {
                        x11.STATE_REMOVE => false,
                        x11.STATE_ADD => true,
                        x11.STATE_TOGGLE => !win.fullscreen,
                        else => null,
                    };
                } else if (prop == self.atoms.net_wm_state_maximized_vert or prop == self.atoms.net_wm_state_maximized_horz) {
                    change.maximized = switch (d0) {
                        x11.STATE_REMOVE => false,
                        x11.STATE_ADD => true,
                        x11.STATE_TOGGLE => !win.maximized,
                        else => null,
                    };
                }
            }
            if (change.fullscreen != null or change.maximized != null) {
                self.hooks.window_state_request(self.hooks.context, win, change);
            }
        } else if (msg_type == self.atoms.net_active_window) {
            self.hooks.window_focus_request(self.hooks.context, win);
        } else if (msg_type == self.atoms.net_close_window) {
            self.hooks.window_close_request(self.hooks.context, win);
        } else if (msg_type == self.atoms.net_wm_moveresize) {
            // d2 = direction: 0..7 resize edges, 8 move
            const edges: ?u32 = switch (d2) {
                0 => 1 | 4, // top | left
                1 => 1, // top
                2 => 1 | 8, // top | right
                3 => 8, // right
                4 => 2 | 8, // bottom | right
                5 => 2, // bottom
                6 => 2 | 4, // bottom | left
                7 => 4, // left
                8 => 0, // move
                else => null,
            };
            if (edges) |e| self.hooks.window_move_resize(self.hooks.context, win, e);
        }
    }

    // ---- Commands from Compositor ----

    pub fn configureWindow(self: *XWayland, win: *Window, x: i32, y: i32, width: i32, height: i32, maximized: bool, fullscreen: bool, activated: bool) void {
        if (self.wm_fd < 0 or !self.wm_ready) return;
        const w = @max(1, width);
        const h = @max(1, height);
        const moved_or_resized = win.x != x or win.y != y or win.width != w or win.height != h;
        win.x = x;
        win.y = y;
        win.width = w;
        win.height = h;
        win.maximized = maximized;
        win.fullscreen = fullscreen;

        if (moved_or_resized) {
            self.sendConfigureWindow(win.id, x11.CW_X | x11.CW_Y | x11.CW_WIDTH | x11.CW_HEIGHT | x11.CW_BORDER_WIDTH, &.{
                @bitCast(x),
                @bitCast(y),
                @intCast(w),
                @intCast(h),
                0,
            });
            self.sendSyntheticConfigureNotify(win);
        }

        // Update _NET_WM_STATE property
        var states: [4]u32 = undefined;
        var count: usize = 0;
        if (fullscreen) {
            states[count] = self.atoms.net_wm_state_fullscreen;
            count += 1;
        }
        if (maximized and !fullscreen) {
            states[count] = self.atoms.net_wm_state_maximized_vert;
            count += 1;
            states[count] = self.atoms.net_wm_state_maximized_horz;
            count += 1;
        }
        if (activated) {
            states[count] = self.atoms.net_wm_state_focused;
            count += 1;
        }
        self.sendChangePropertyU32(win.id, self.atoms.net_wm_state, x11.ATOM_ATOM, states[0..count]);
        self.flush();
    }

    pub fn focusWindow(self: *XWayland, win: ?*Window) void {
        if (self.wm_fd < 0 or !self.wm_ready) return;
        const target_id: u32 = if (win) |w| w.id else 0;
        if (target_id == self.active_window and win == null) return;
        self.active_window = target_id;
        self.sendChangePropertyU32(self.info.root, self.atoms.net_active_window, x11.ATOM_WINDOW, &.{target_id});
        if (win) |w| {
            self.sendConfigureWindow(w.id, x11.CW_STACK_MODE, &.{x11.STACK_ABOVE});
            if (w.input_hint) {
                self.sendSetInputFocus(x11.REVERT_POINTER_ROOT, w.id, 0);
            }
            if (w.take_focus) {
                self.sendClientMessage(w.id, 0, w.id, self.atoms.wm_protocols, .{ self.atoms.wm_take_focus, 0, 0, 0, 0 });
            }
        } else {
            self.sendSetInputFocus(x11.REVERT_NONE, 0, 0);
        }
        self.flush();
    }

    pub fn closeWindow(self: *XWayland, win: *Window) void {
        if (self.wm_fd < 0 or !self.wm_ready) return;
        if (win.delete_window) {
            self.sendClientMessage(win.id, 0, win.id, self.atoms.wm_protocols, .{ self.atoms.wm_delete_window, 0, 0, 0, 0 });
        } else {
            self.sendKillClient(win.id);
        }
        self.flush();
    }

    // ---- Clipboard Bridging (Wayland <-> X11) ----

    pub fn waylandSelectionChanged(self: *XWayland, is_primary: bool, has_source: bool) void {
        const idx: usize = @intFromBool(is_primary);
        self.wayland_owns[idx] = has_source;
        if (has_source) self.x11_owns[idx] = false;
        if (self.wm_fd < 0 or !self.wm_ready) return;
        self.syncWaylandSelection(is_primary);
        self.flush();
    }

    fn syncWaylandSelection(self: *XWayland, is_primary: bool) void {
        const idx: usize = @intFromBool(is_primary);
        const sel_atom = if (is_primary) x11.ATOM_PRIMARY else self.atoms.clipboard;
        if (self.wayland_owns[idx]) {
            const mimes = self.hooks.wayland_selection_mimes(self.hooks.context, is_primary);
            for (mimes) |mime| {
                if (!self.name_atoms.contains(mime)) {
                    const copy = self.allocator.dupe(u8, mime) catch continue;
                    self.sendInternAtom(false, mime, .{ .intern_mime = copy });
                }
            }
            self.sendSetSelectionOwner(self.selection_window, sel_atom, 0);
        } else if (!self.x11_owns[idx]) {
            self.sendSetSelectionOwner(0, sel_atom, 0);
        }
    }

    fn handleSelectionClear(self: *XWayland, ev: [32]u8) void {
        const sel = x11.readU32(&ev, 12);
        if (sel == self.atoms.clipboard) self.wayland_owns[0] = false;
        if (sel == x11.ATOM_PRIMARY) self.wayland_owns[1] = false;
    }

    fn handleSelectionRequest(self: *XWayland, ev: [32]u8) void {
        const time = x11.readU32(&ev, 4);
        const requestor = x11.readU32(&ev, 12);
        const selection = x11.readU32(&ev, 16);
        const target = x11.readU32(&ev, 20);
        const raw_prop = x11.readU32(&ev, 24);
        const property = if (raw_prop != 0) raw_prop else target;

        const is_primary = if (selection == self.atoms.clipboard) false else if (selection == x11.ATOM_PRIMARY) true else {
            self.sendSelectionNotify(requestor, selection, target, 0, time);
            return;
        };
        const mimes = self.hooks.wayland_selection_mimes(self.hooks.context, is_primary);
        if (mimes.len == 0) {
            self.sendSelectionNotify(requestor, selection, target, 0, time);
            return;
        }

        if (target == self.atoms.targets) {
            var atoms_out: [64]u32 = undefined;
            var count: usize = 0;
            const push = struct {
                fn f(list: []u32, n: *usize, atom: u32) void {
                    if (atom == 0 or n.* >= list.len) return;
                    for (list[0..n.*]) |existing| if (existing == atom) return;
                    list[n.*] = atom;
                    n.* += 1;
                }
            }.f;
            push(&atoms_out, &count, self.atoms.targets);
            push(&atoms_out, &count, self.atoms.timestamp);
            for (mimes) |mime| {
                if (std.mem.eql(u8, mime, "text/plain;charset=utf-8") or std.mem.eql(u8, mime, "text/plain") or std.mem.eql(u8, mime, "UTF8_STRING")) {
                    push(&atoms_out, &count, self.atoms.utf8_string);
                    push(&atoms_out, &count, x11.ATOM_STRING);
                    push(&atoms_out, &count, self.atoms.text);
                }
                if (self.name_atoms.get(mime)) |atom| push(&atoms_out, &count, atom);
            }
            self.sendChangePropertyU32(requestor, property, x11.ATOM_ATOM, atoms_out[0..count]);
            self.sendSelectionNotify(requestor, selection, target, property, time);
            return;
        }

        if (target == self.atoms.timestamp) {
            self.sendChangePropertyU32(requestor, property, x11.ATOM_INTEGER, &.{time});
            self.sendSelectionNotify(requestor, selection, target, property, time);
            return;
        }

        const chosen_mime = self.pickWaylandMime(target, mimes) orelse {
            self.sendSelectionNotify(requestor, selection, target, 0, time);
            return;
        };

        var pipe_fds: [2]linux.fd_t = .{ -1, -1 };
        if (linux.errno(linux.pipe2(&pipe_fds, .{ .CLOEXEC = true })) != .SUCCESS) {
            self.sendSelectionNotify(requestor, selection, target, 0, time);
            return;
        }
        const ok = self.hooks.wayland_selection_send(self.hooks.context, is_primary, chosen_mime, pipe_fds[1]);
        closeFd(self.io, pipe_fds[1]);
        if (!ok) {
            closeFd(self.io, pipe_fds[0]);
            self.sendSelectionNotify(requestor, selection, target, 0, time);
            return;
        }

        const transfer = self.allocator.create(SendTransfer) catch |err| oom(err);
        transfer.* = .{
            .xwl = self,
            .requestor = requestor,
            .selection = selection,
            .target = target,
            .property = property,
            .time = time,
            .fd = pipe_fds[0],
        };
        transfer.source = self.server.loop.read(pipe_fds[0], 16384, transfer, sendTransferChunk);
        self.send_transfers.append(self.allocator, transfer) catch |err| oom(err);
    }

    fn pickWaylandMime(self: *XWayland, target: u32, mimes: []const []const u8) ?[]const u8 {
        const has = struct {
            fn f(list: []const []const u8, wanted: []const u8) ?[]const u8 {
                for (list) |m| if (std.mem.eql(u8, m, wanted)) return m;
                return null;
            }
        }.f;
        if (target == self.atoms.utf8_string) {
            return has(mimes, "text/plain;charset=utf-8") orelse has(mimes, "UTF8_STRING") orelse has(mimes, "text/plain");
        }
        if (target == x11.ATOM_STRING or target == self.atoms.text) {
            return has(mimes, "text/plain") orelse has(mimes, "text/plain;charset=utf-8") orelse has(mimes, "STRING");
        }
        if (self.atom_names.get(target)) |name| {
            return has(mimes, name);
        }
        return null;
    }

    fn sendTransferChunk(transfer: *SendTransfer, bytes: []const u8, conditions: u32) bool {
        const xwl = transfer.xwl;
        const max_bytes: usize = 16 * 1024 * 1024;
        if (conditions & std.posix.POLL.IN != 0 and bytes.len > 0) {
            const room = max_bytes -| transfer.data.items.len;
            const take = @min(room, bytes.len);
            if (take > 0) transfer.data.appendSlice(xwl.allocator, bytes[0..take]) catch {};
            if (transfer.data.items.len < max_bytes) return true;
        }
        // EOF or error or cap reached: deliver property to X11 requestor
        if (xwl.wm_fd >= 0 and xwl.wm_ready) {
            xwl.sendChangePropertyChunked(transfer.requestor, transfer.property, transfer.target, transfer.data.items);
            xwl.sendSelectionNotify(transfer.requestor, transfer.selection, transfer.target, transfer.property, transfer.time);
            xwl.flush();
        }
        for (xwl.send_transfers.items, 0..) |candidate, i| if (candidate == transfer) {
            _ = xwl.send_transfers.orderedRemove(i);
            break;
        };
        transfer.source = 0;
        transfer.deinit();
        return false;
    }

    fn handleXFixesSelectionNotify(self: *XWayland, ev: [32]u8) void {
        const subtype = ev[1]; // 0 = SetSelectionOwner, 1 = SelectionWindowDestroy, 2 = SelectionClientClose
        const owner = x11.readU32(&ev, 8);
        const selection = x11.readU32(&ev, 12);
        const is_primary = if (selection == self.atoms.clipboard) false else if (selection == x11.ATOM_PRIMARY) true else return;
        const idx: usize = @intFromBool(is_primary);

        if (owner == self.selection_window) return;
        if (owner == 0 or subtype != 0) {
            if (self.x11_owns[idx]) {
                self.x11_owns[idx] = false;
                self.x11_targets[idx].clearRetainingCapacity();
                self.hooks.x11_selection_clear(self.hooks.context, is_primary);
            }
            return;
        }
        self.wayland_owns[idx] = false;
        self.x11_owns[idx] = true;
        self.x11_targets[idx].clearRetainingCapacity();
        self.pending_target_names[idx] = 0;
        const prop = if (is_primary) self.atoms.wl_primary_targets else self.atoms.wl_selection_targets;
        self.sendConvertSelection(self.selection_window, selection, self.atoms.targets, prop, 0);
    }

    fn handleSelectionNotify(self: *XWayland, ev: [32]u8) void {
        const selection = x11.readU32(&ev, 12);
        const target = x11.readU32(&ev, 16);
        const property = x11.readU32(&ev, 20);
        const is_primary = if (selection == self.atoms.clipboard) false else if (selection == x11.ATOM_PRIMARY) true else return;

        // Check if this is our TARGETS query
        if (target == self.atoms.targets) {
            const prop = if (is_primary) self.atoms.wl_primary_targets else self.atoms.wl_selection_targets;
            if (property == 0 or property != prop) {
                const idx: usize = @intFromBool(is_primary);
                self.x11_owns[idx] = false;
                self.hooks.x11_selection_clear(self.hooks.context, is_primary);
                return;
            }
            self.sendGetProperty(true, self.selection_window, prop, 0, 0, 1024, .{ .selection_targets = is_primary });
            return;
        }

        // Otherwise match the oldest pending RecvTransfer for this selection
        for (self.recv_transfers.items, 0..) |tr, i| {
            if (tr.is_primary != is_primary) continue;
            if (property == 0) {
                closeFd(self.io, tr.fd);
                _ = self.recv_transfers.orderedRemove(i);
                return;
            }
            if (property == tr.property) {
                self.sendGetProperty(true, self.selection_window, tr.property, 0, 0, 0x100000, .{ .selection_data = tr.id });
                return;
            }
        }
    }

    fn handleTargetsReply(self: *XWayland, is_primary: bool, reply: []const u8) void {
        const idx: usize = @intFromBool(is_primary);
        if (!self.x11_owns[idx]) return;
        const format = reply[1];
        const value_len = x11.readU32(reply, 16);
        if (format != 32 or 32 + @as(usize, value_len) * 4 > reply.len) {
            self.publishX11Selection(is_primary);
            return;
        }
        self.x11_targets[idx].clearRetainingCapacity();
        self.pending_target_names[idx] = 0;
        for (0..value_len) |i| {
            const atom = x11.readU32(reply, 32 + i * 4);
            if (atom == 0 or atom == self.atoms.targets or atom == self.atoms.timestamp or atom == self.atoms.multiple) continue;
            self.x11_targets[idx].append(self.allocator, atom) catch continue;
            if (!self.atom_names.contains(atom)) {
                self.pending_target_names[idx] += 1;
                self.sendGetAtomName(atom);
            }
        }
        if (self.pending_target_names[idx] == 0) self.publishX11Selection(is_primary);
    }

    fn publishX11Selection(self: *XWayland, is_primary: bool) void {
        const idx: usize = @intFromBool(is_primary);
        if (!self.x11_owns[idx]) return;
        var mimes: std.ArrayList([]const u8) = .empty;
        defer mimes.deinit(self.allocator);
        const addMime = struct {
            fn f(alloc: std.mem.Allocator, list: *std.ArrayList([]const u8), value: []const u8) void {
                for (list.items) |existing| if (std.mem.eql(u8, existing, value)) return;
                list.append(alloc, value) catch {};
            }
        }.f;

        for (self.x11_targets[idx].items) |atom| {
            if (atom == self.atoms.utf8_string) {
                addMime(self.allocator, &mimes, "text/plain;charset=utf-8");
                addMime(self.allocator, &mimes, "text/plain");
            } else if (atom == x11.ATOM_STRING or atom == self.atoms.text) {
                addMime(self.allocator, &mimes, "text/plain");
            } else if (self.atom_names.get(atom)) |name| {
                if (std.mem.indexOfScalar(u8, name, '/') != null) {
                    addMime(self.allocator, &mimes, name);
                }
            }
        }
        if (mimes.items.len > 0) {
            self.hooks.x11_selection_set(self.hooks.context, is_primary, mimes.items);
        }
    }

    pub fn receiveSelection(self: *XWayland, is_primary: bool, mime_type: []const u8, fd: linux.fd_t) void {
        if (self.wm_fd < 0 or !self.wm_ready) return;
        const idx: usize = @intFromBool(is_primary);
        if (!self.x11_owns[idx]) return;
        const target = self.pickX11Target(idx, mime_type) orelse return;
        const dup_rc = linux.fcntl(fd, linux.F.DUPFD_CLOEXEC, 3);
        if (linux.errno(dup_rc) != .SUCCESS) return;
        const owned_fd: linux.fd_t = @intCast(dup_rc);

        const id = self.next_transfer;
        self.next_transfer +%= 1;
        const sel_atom = if (is_primary) x11.ATOM_PRIMARY else self.atoms.clipboard;
        const prop_atom = if (is_primary) self.atoms.wl_primary_selection else self.atoms.wl_selection;
        self.recv_transfers.append(self.allocator, .{
            .id = id,
            .is_primary = is_primary,
            .target = target,
            .property = prop_atom,
            .fd = owned_fd,
        }) catch {
            closeFd(self.io, owned_fd);
            return;
        };
        self.sendConvertSelection(self.selection_window, sel_atom, target, prop_atom, 0);
        self.flush();
    }

    fn pickX11Target(self: *XWayland, idx: usize, mime_type: []const u8) ?u32 {
        const has = struct {
            fn f(list: []const u32, atom: u32) bool {
                if (atom == 0) return false;
                for (list) |a| if (a == atom) return true;
                return false;
            }
        }.f;
        const targets = self.x11_targets[idx].items;
        if (self.name_atoms.get(mime_type)) |exact| {
            if (has(targets, exact)) return exact;
        }
        if (std.mem.eql(u8, mime_type, "text/plain;charset=utf-8")) {
            if (has(targets, self.atoms.utf8_string)) return self.atoms.utf8_string;
            if (has(targets, x11.ATOM_STRING)) return x11.ATOM_STRING;
        }
        if (std.mem.eql(u8, mime_type, "text/plain")) {
            if (has(targets, self.atoms.utf8_string)) return self.atoms.utf8_string;
            if (has(targets, x11.ATOM_STRING)) return x11.ATOM_STRING;
            if (has(targets, self.atoms.text)) return self.atoms.text;
        }
        return null;
    }

    fn handleSelectionDataReply(self: *XWayland, tid: u64, reply: []const u8) void {
        const tr_idx = for (self.recv_transfers.items, 0..) |tr, i| {
            if (tr.id == tid) break i;
        } else return;
        const tr = &self.recv_transfers.items[tr_idx];

        const format = reply[1];
        const type_atom = x11.readU32(reply, 8);
        const value_len = x11.readU32(reply, 16);
        const unit: usize = format / 8;
        const byte_len: usize = @as(usize, value_len) * unit;

        if (type_atom == self.atoms.incr) {
            tr.incr = true;
            return;
        }
        if (unit > 0 and byte_len > 0 and 32 + byte_len <= reply.len) {
            writeAllPipe(tr.fd, reply[32 .. 32 + byte_len]);
            if (tr.incr) return; // Wait for next PropertyNotify chunk until 0-length chunk
        }
        closeFd(self.io, tr.fd);
        _ = self.recv_transfers.orderedRemove(tr_idx);
    }

    fn failRecvTransfer(self: *XWayland, tid: u64) void {
        for (self.recv_transfers.items, 0..) |tr, i| {
            if (tr.id == tid) {
                closeFd(self.io, tr.fd);
                _ = self.recv_transfers.orderedRemove(i);
                return;
            }
        }
    }
};

// ---- Helper Functions ----

fn bufPrintZ(buf: []u8, comptime fmt: []const u8, args: anytype) ![:0]u8 {
    if (buf.len == 0) return error.NoSpaceLeft;
    const printed = try std.fmt.bufPrint(buf[0 .. buf.len - 1], fmt, args);
    buf[printed.len] = 0;
    return buf[0..printed.len :0];
}

pub fn findBinary(environ: *const std.process.Environ.Map, buf: []u8) ?[]const u8 {
    if (environ.get("DESKTOP_XWAYLAND")) |override| {
        if (override.len > 0 and override.len < buf.len) {
            @memcpy(buf[0..override.len], override);
            buf[override.len] = 0;
            if (isExecutable(buf[0..override.len :0])) return buf[0..override.len];
        }
        return null;
    }
    if (@import("options").XWAYLAND) |configured| {
        if (configured.len > 0 and configured.len < buf.len) {
            @memcpy(buf[0..configured.len], configured);
            buf[configured.len] = 0;
            if (isExecutable(buf[0..configured.len :0])) return buf[0..configured.len];
        }
    }
    const path_env = environ.get("PATH") orelse return null;
    var it = std.mem.splitScalar(u8, path_env, ':');
    while (it.next()) |dir| {
        if (dir.len == 0) continue;
        const candidate = bufPrintZ(buf, "{s}/Xwayland", .{dir}) catch continue;
        if (isExecutable(candidate)) return candidate;
    }
    return null;
}

fn isExecutable(path: [*:0]const u8) bool {
    return linux.errno(linux.access(path, linux.X_OK)) == .SUCCESS;
}

fn acquireLock(io: std.Io, path: [*:0]const u8, my_pid: linux.pid_t) bool {
    for (0..2) |_| {
        const rc = linux.open(path, .{ .ACCMODE = .WRONLY, .CREAT = true, .EXCL = true, .CLOEXEC = true }, 0o444);
        switch (linux.errno(rc)) {
            .SUCCESS => {
                const fd: linux.fd_t = @intCast(rc);
                defer closeFd(io, fd);
                var text: [16]u8 = undefined;
                const line = std.fmt.bufPrint(&text, "{d: >10}\n", .{my_pid}) catch return false;
                _ = linux.write(fd, line.ptr, line.len);
                return true;
            },
            .EXIST => {
                // Check if the owning PID is stale
                const read_rc = linux.open(path, .{ .ACCMODE = .RDONLY, .CLOEXEC = true }, 0);
                if (linux.errno(read_rc) != .SUCCESS) return false;
                const rfd: linux.fd_t = @intCast(read_rc);
                var buf: [32]u8 = undefined;
                const n_rc = linux.read(rfd, &buf, buf.len);
                closeFd(io, rfd);
                if (linux.errno(n_rc) != .SUCCESS) return false;
                const trimmed = std.mem.trim(u8, buf[0..n_rc], " \t\r\n");
                const owner = std.fmt.parseInt(linux.pid_t, trimmed, 10) catch return false;
                if (owner <= 0) return false;
                if (linux.errno(linux.kill(owner, @enumFromInt(0))) == .SRCH) {
                    _ = linux.unlink(path);
                    continue;
                }
                return false;
            },
            else => return false,
        }
    }
    return false;
}

fn bindAbstract(path: []const u8) !linux.fd_t {
    const rc = linux.socket(linux.AF.UNIX, linux.SOCK.STREAM | linux.SOCK.CLOEXEC, 0);
    if (linux.errno(rc) != .SUCCESS) return error.SocketFailed;
    const fd: linux.fd_t = @intCast(rc);
    errdefer _ = linux.close(fd);
    var addr: linux.sockaddr.un = .{ .path = @splat(0) };
    if (1 + path.len > addr.path.len) return error.NameTooLong;
    addr.path[0] = 0;
    @memcpy(addr.path[1 .. 1 + path.len], path);
    const len: linux.socklen_t = @intCast(@offsetOf(linux.sockaddr.un, "path") + 1 + path.len);
    if (linux.errno(linux.bind(fd, @ptrCast(&addr), len)) != .SUCCESS) return error.BindFailed;
    if (linux.errno(linux.listen(fd, 128)) != .SUCCESS) return error.ListenFailed;
    return fd;
}

fn bindUnix(path: []const u8) !linux.fd_t {
    const rc = linux.socket(linux.AF.UNIX, linux.SOCK.STREAM | linux.SOCK.CLOEXEC, 0);
    if (linux.errno(rc) != .SUCCESS) return error.SocketFailed;
    const fd: linux.fd_t = @intCast(rc);
    errdefer _ = linux.close(fd);
    var addr: linux.sockaddr.un = .{ .path = @splat(0) };
    if (path.len >= addr.path.len) return error.NameTooLong;
    @memcpy(addr.path[0..path.len], path);
    const len: linux.socklen_t = @intCast(@offsetOf(linux.sockaddr.un, "path") + path.len + 1);
    if (linux.errno(linux.bind(fd, @ptrCast(&addr), len)) != .SUCCESS) return error.BindFailed;
    if (linux.errno(linux.listen(fd, 128)) != .SUCCESS) return error.ListenFailed;
    return fd;
}

fn clearCloexec(fd: linux.fd_t) void {
    const flags = linux.fcntl(fd, linux.F.GETFD, 0);
    if (linux.errno(flags) == .SUCCESS) {
        _ = linux.fcntl(fd, linux.F.SETFD, flags & ~@as(usize, linux.FD_CLOEXEC));
    }
}

fn closeFd(io: std.Io, fd: linux.fd_t) void {
    std.Io.File.close(.{ .handle = fd, .flags = .{ .nonblocking = false } }, io);
}

fn writeAllPipe(fd: linux.fd_t, data: []const u8) void {
    var written: usize = 0;
    while (written < data.len) {
        const rc = linux.write(fd, data[written..].ptr, data.len - written);
        switch (linux.errno(rc)) {
            .SUCCESS => {
                if (rc == 0) return;
                written += rc;
            },
            .INTR => continue,
            else => return,
        }
    }
}

test "X11 setup request and reply parsing handle endianness and screen layout" {
    const req = x11.setupRequest();
    try std.testing.expectEqual(@as(u8, if (builtin.cpu.arch.endian() == .little) 'l' else 'B'), req[0]);
    try std.testing.expectEqual(@as(u16, 11), x11.readU16(&req, 2));

    var reply: [88]u8 = @splat(0);
    reply[0] = 1; // Success
    x11.writeU16(&reply, 6, 20);
    x11.writeU32(&reply, 12, 0x00400000);
    x11.writeU32(&reply, 16, 0x001fffff);
    x11.writeU16(&reply, 24, 0); // vendor_len
    reply[28] = 1; // num_screens
    reply[29] = 1; // num_formats
    // screen starts at 40 + 0 + 8 = 48
    x11.writeU32(&reply, 48, 0x123); // root
    x11.writeU16(&reply, 48 + 20, 1280);
    x11.writeU16(&reply, 48 + 22, 720);
    x11.writeU32(&reply, 48 + 32, 0x21); // root_visual
    reply[48 + 38] = 24; // root_depth

    const info = try x11.parseSetup(&reply);
    try std.testing.expectEqual(@as(u32, 0x123), info.root);
    try std.testing.expectEqual(@as(u32, 0x00400000), info.resource_id_base);
    try std.testing.expectEqual(@as(u32, 0x001fffff), info.resource_id_mask);
    try std.testing.expectEqual(@as(u16, 1280), info.screen_width);
    try std.testing.expectEqual(@as(u16, 720), info.screen_height);
    try std.testing.expectEqual(@as(u8, 24), info.root_depth);
    try std.testing.expectEqual(@as(u32, 0x21), info.root_visual);
}

test "X11 lockfile detects stale PIDs and rejects live PIDs" {
    var path_buf: [64]u8 = undefined;
    const path = try bufPrintZ(&path_buf, "/tmp/.desktop-xwl-lock-test-{d}", .{linux.getpid()});
    defer _ = linux.unlink(path);

    // Acquire fresh lock
    try std.testing.expect(acquireLock(std.testing.io, path, linux.getpid()));
    // Live PID must block re-acquisition
    try std.testing.expect(!acquireLock(std.testing.io, path, linux.getpid()));
    // Overwrite with a dead PID and verify stale lock recovery
    _ = linux.unlink(path);
    try std.testing.expect(acquireLock(std.testing.io, path, 999999));
    try std.testing.expect(acquireLock(std.testing.io, path, linux.getpid()));
}
