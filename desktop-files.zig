const std = @import("std");
const mainloop = @import("desktop-loop");
const paths = @import("desktop-paths.zig");
const testing = @import("desktop-testing.zig");
const portal_options = @import("desktop-portal-options.zig");
const DateTime = @import("desktop-datetime.zig").DateTime;
const Zone = @import("desktop-datetime.zig").Zone;
const Resources = @import("desktop-resources.zig").Resources;
const Dialog = @import("desktop-portal-file-chooser.zig").Dialog;

/// The file manager's window: the portal's file chooser without a request to answer.
pub fn open(allocator: std.mem.Allocator, io: std.Io, environ: *const std.process.Environ.Map, loop: *mainloop.MainLoop, resources: *Resources, path: []const u8) !*Dialog {
    const is_file = switch (paths.kind(io, path)) {
        .file, .other => true,
        .directory, .missing => false,
    };
    const folder = try allocator.dupeSentinel(u8, if (is_file) std.fs.path.dirname(path) orelse "/" else path, 0);
    defer allocator.free(folder);
    const options = [_]portal_options.Dict.Entry{.{ .key = "current_folder", .value = .{ .bytes = folder[0 .. folder.len + 1] } }};
    const dialog = try Dialog.create(allocator, io, environ, loop, resources, "Browse", "", "Files", .{ .entries = &options }, null);
    errdefer dialog.destroy();
    if (is_file) try dialog.initial_file.appendSlice(allocator, std.fs.path.basename(path));
    return dialog;
}

pub fn run(allocator: std.mem.Allocator, io: std.Io, environ: *const std.process.Environ.Map, loop: *mainloop.MainLoop, resources: *Resources, target: ?[]const u8) !void {
    const path = if (target) |value| blk: {
        if (try paths.pathFromUri(allocator, value)) |decoded| break :blk decoded;
        const current = try std.process.currentPathAlloc(io, allocator);
        defer allocator.free(current);
        break :blk try std.fs.path.resolve(allocator, &.{ current, value });
    } else try allocator.dupe(u8, resources.dirs().home);
    defer allocator.free(path);
    const dialog = try open(allocator, io, environ, loop, resources, path);
    defer dialog.destroy();
    const term = loop.signal(.TERM, dialog, stop);
    defer _ = loop.remove(term);
    const interrupt = loop.signal(.INT, dialog, stop);
    defer _ = loop.remove(interrupt);
    while (!dialog.finished) _ = loop.iteration(true);
    // A scan in progress still refers to the window.
    while (dialog.pending_count > 0) _ = loop.iteration(true);
    if (dialog.ui.failed) std.process.exit(1);
}

fn stop(dialog: *Dialog) bool {
    dialog.cancel();
    return true;
}

pub fn validName(name: []const u8) bool {
    return name.len > 0 and !std.mem.eql(u8, name, ".") and !std.mem.eql(u8, name, "..") and std.mem.indexOfAny(u8, name, "/\x00") == null;
}

pub fn createFolder(allocator: std.mem.Allocator, io: std.Io, folder: []const u8, name: []const u8) !void {
    if (!validName(name)) return error.InvalidFileName;
    const path = try std.fs.path.join(allocator, &.{ folder, name });
    defer allocator.free(path);
    try std.Io.Dir.cwd().createDir(io, path, .default_dir);
}

/// Never replaces another file.
pub fn rename(allocator: std.mem.Allocator, io: std.Io, folder: []const u8, from: []const u8, to: []const u8) !void {
    if (!validName(from) or !validName(to)) return error.InvalidFileName;
    if (std.mem.eql(u8, from, to)) return;
    const old = try std.fs.path.join(allocator, &.{ folder, from });
    defer allocator.free(old);
    const new = try std.fs.path.join(allocator, &.{ folder, to });
    defer allocator.free(new);
    const cwd = std.Io.Dir.cwd();
    try cwd.renamePreserve(old, cwd, new, io);
}

pub fn trashFiles(allocator: std.mem.Allocator, dirs: *const paths.Dirs) ![]u8 {
    return std.fs.path.join(allocator, &.{ dirs.data, "Trash", "files" });
}

/// Moves `path` into the home trash of the freedesktop.org Trash specification.
pub fn trash(allocator: std.mem.Allocator, io: std.Io, dirs: *const paths.Dirs, zone: *const Zone, path: []const u8) !void {
    const files = try trashFiles(allocator, dirs);
    defer allocator.free(files);
    const info = try std.fs.path.join(allocator, &.{ dirs.data, "Trash", "info" });
    defer allocator.free(info);
    try paths.makeDirectories(io, files, 0o700);
    try paths.makeDirectories(io, info, 0o700);
    const uri = try paths.fileUri(allocator, path);
    defer allocator.free(uri);
    var date_buffer: [32]u8 = undefined;
    const date = try (try DateTime.now(io, zone)).format(&date_buffer, "%Y-%m-%dT%H:%M:%S");
    const record = try std.fmt.allocPrint(allocator, "[Trash Info]\nPath={s}\nDeletionDate={s}\n", .{ uri["file://".len..], date });
    defer allocator.free(record);
    const cwd = std.Io.Dir.cwd();
    const name = std.fs.path.basename(path);
    const extension = std.fs.path.extension(name);
    const stem = name[0 .. name.len - extension.len];
    for (1..10000) |attempt| {
        const unique = if (attempt == 1) try allocator.dupe(u8, name) else try std.fmt.allocPrint(allocator, "{s}.{d}{s}", .{ stem, attempt, extension });
        defer allocator.free(unique);
        const info_path = try std.fmt.allocPrint(allocator, "{s}/{s}.trashinfo", .{ info, unique });
        defer allocator.free(info_path);
        const target = try std.fs.path.join(allocator, &.{ files, unique });
        defer allocator.free(target);
        // The specification reserves a name by creating its information file first.
        const file = cwd.createFile(io, info_path, .{ .exclusive = true, .permissions = .fromMode(0o600) }) catch |err| switch (err) {
            error.PathAlreadyExists => continue,
            else => |e| return e,
        };
        errdefer cwd.deleteFile(io, info_path) catch {};
        {
            defer file.close(io);
            try file.writeStreamingAll(io, record);
        }
        cwd.renamePreserve(path, cwd, target, io) catch |err| switch (err) {
            error.PathAlreadyExists => {
                cwd.deleteFile(io, info_path) catch {};
                continue;
            },
            else => |e| return e,
        };
        return;
    }
    return error.TooManyExistingFiles;
}

test "folders are created and renamed without replacing files" {
    const allocator = std.testing.allocator;
    const io = std.testing.io;
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    var buffer: [std.fs.max_path_bytes]u8 = undefined;
    const root = buffer[0..try tmp.dir.realPath(io, &buffer)];
    try createFolder(allocator, io, root, "one");
    try std.testing.expectError(error.PathAlreadyExists, createFolder(allocator, io, root, "one"));
    for ([_][]const u8{ "", ".", "..", "a/b" }) |name| {
        try std.testing.expectError(error.InvalidFileName, createFolder(allocator, io, root, name));
        try std.testing.expectError(error.InvalidFileName, rename(allocator, io, root, "one", name));
    }
    try tmp.dir.writeFile(io, .{ .sub_path = "a.txt", .data = "a" });
    try tmp.dir.writeFile(io, .{ .sub_path = "b.txt", .data = "b" });
    try std.testing.expectError(error.PathAlreadyExists, rename(allocator, io, root, "a.txt", "b.txt"));
    try rename(allocator, io, root, "a.txt", "a.txt");
    try rename(allocator, io, root, "a.txt", "c.txt");
    const kept = try tmp.dir.readFileAlloc(io, "b.txt", allocator, .limited(16));
    defer allocator.free(kept);
    try std.testing.expectEqualStrings("b", kept);
    try tmp.dir.access(io, "c.txt", .{});
}

test "trash keeps every file and records where it came from" {
    const allocator = std.testing.allocator;
    const io = std.testing.io;
    var env: testing.Env = undefined;
    try env.init();
    defer env.deinit();
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    var buffer: [std.fs.max_path_bytes]u8 = undefined;
    const root = buffer[0..try tmp.dir.realPath(io, &buffer)];
    const data = try std.fs.path.join(allocator, &.{ root, "data" });
    defer allocator.free(data);
    try env.map.put("XDG_DATA_HOME", data);
    var dirs: paths.Dirs = try .load(allocator, io, &env.map);
    defer dirs.deinit();
    const path = try std.fs.path.join(allocator, &.{ root, "50% off.txt" });
    defer allocator.free(path);
    for ([_][]const u8{ "first", "second" }) |contents| {
        try tmp.dir.writeFile(io, .{ .sub_path = "50% off.txt", .data = contents });
        try trash(allocator, io, &dirs, env.resources.localZone(), path);
        try std.testing.expectEqual(paths.Kind.missing, paths.kind(io, path));
    }
    for ([_][2][]const u8{ .{ "data/Trash/files/50% off.txt", "first" }, .{ "data/Trash/files/50% off.2.txt", "second" } }) |case| {
        const contents = try tmp.dir.readFileAlloc(io, case[0], allocator, .limited(16));
        defer allocator.free(contents);
        try std.testing.expectEqualStrings(case[1], contents);
    }
    const record = try tmp.dir.readFileAlloc(io, "data/Trash/info/50% off.2.txt.trashinfo", allocator, .limited(4096));
    defer allocator.free(record);
    try std.testing.expect(std.mem.startsWith(u8, record, "[Trash Info]\nPath=/"));
    try std.testing.expect(std.mem.indexOf(u8, record, "/50%25%20off.txt\nDeletionDate=2") != null);
    // A failed move leaves no record behind.
    try std.testing.expectError(error.FileNotFound, trash(allocator, io, &dirs, env.resources.localZone(), path));
    try std.testing.expectError(error.FileNotFound, tmp.dir.access(io, "data/Trash/info/50% off.3.txt.trashinfo", .{}));
}
