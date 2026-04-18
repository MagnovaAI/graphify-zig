const std = @import("std");
const fs = std.fs;
const Allocator = std.mem.Allocator;
const IgnoreRules = @import("ignore.zig").IgnoreRules;

pub fn collectZigFiles(allocator: Allocator, dir: *fs.Dir, base_path: []const u8) ![][]const u8 {
    var ignore = IgnoreRules.init();
    defer ignore.deinit(allocator);

    var files = try std.ArrayList([]const u8).initCapacity(allocator, 32);
    errdefer {
        for (files.items) |file| {
            allocator.free(file);
        }
        files.deinit(allocator);
    }

    var walker = try dir.walk(allocator);
    defer walker.deinit(); // Note: walker.deinit() might have issues in Zig 0.15

    while (try walker.next()) |entry| {
        if (ignore.shouldIgnore(entry.path)) {
            continue;
        }

        if (entry.kind == .file) {
            if (std.mem.endsWith(u8, entry.path, ".zig")) {
                const full_path = try std.fmt.allocPrint(allocator, "{s}/{s}", .{ base_path, entry.path });
                try files.append(allocator, full_path);
            }
        }
    }

    return files.toOwnedSlice(allocator);
}

pub const FileType = enum {
    code,
    document,
    paper,
    image,
    video,
    office,
};

pub fn detectFileType(path: []const u8) FileType {
    if (std.mem.endsWith(u8, path, ".py") or
        std.mem.endsWith(u8, path, ".ts") or
        std.mem.endsWith(u8, path, ".js") or
        std.mem.endsWith(u8, path, ".jsx") or
        std.mem.endsWith(u8, path, ".tsx") or
        std.mem.endsWith(u8, path, ".mjs") or
        std.mem.endsWith(u8, path, ".go") or
        std.mem.endsWith(u8, path, ".rs") or
        std.mem.endsWith(u8, path, ".java") or
        std.mem.endsWith(u8, path, ".cpp") or
        std.mem.endsWith(u8, path, ".c") or
        std.mem.endsWith(u8, path, ".h") or
        std.mem.endsWith(u8, path, ".rb") or
        std.mem.endsWith(u8, path, ".swift") or
        std.mem.endsWith(u8, path, ".kt") or
        std.mem.endsWith(u8, path, ".cs") or
        std.mem.endsWith(u8, path, ".php") or
        std.mem.endsWith(u8, path, ".lua") or
        std.mem.endsWith(u8, path, ".zig"))
    {
        return .code;
    }

    if (std.mem.endsWith(u8, path, ".md") or
        std.mem.endsWith(u8, path, ".txt") or
        std.mem.endsWith(u8, path, ".rst"))
    {
        return .document;
    }

    if (std.mem.endsWith(u8, path, ".pdf")) {
        return .paper;
    }

    if (std.mem.endsWith(u8, path, ".png") or
        std.mem.endsWith(u8, path, ".jpg") or
        std.mem.endsWith(u8, path, ".jpeg") or
        std.mem.endsWith(u8, path, ".gif") or
        std.mem.endsWith(u8, path, ".webp") or
        std.mem.endsWith(u8, path, ".svg"))
    {
        return .image;
    }

    if (std.mem.endsWith(u8, path, ".mp4") or
        std.mem.endsWith(u8, path, ".mov") or
        std.mem.endsWith(u8, path, ".webm") or
        std.mem.endsWith(u8, path, ".mkv") or
        std.mem.endsWith(u8, path, ".avi") or
        std.mem.endsWith(u8, path, ".m4v") or
        std.mem.endsWith(u8, path, ".mp3") or
        std.mem.endsWith(u8, path, ".wav"))
    {
        return .video;
    }

    if (std.mem.endsWith(u8, path, ".docx") or
        std.mem.endsWith(u8, path, ".xlsx"))
    {
        return .office;
    }

    return .document; // Default
}

test "collectZigFiles" {
    const testing = std.testing;
    const allocator = testing.allocator;

    // This test would need a temporary directory with Zig files
    // For now, we'll just test that the function compiles
    _ = allocator;
}
