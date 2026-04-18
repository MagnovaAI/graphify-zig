const std = @import("std");
const detect = @import("detect.zig");
const Allocator = std.mem.Allocator;
const fs = std.fs;

test "detectFileType identifies Zig files" {
    const file_type = detect.detectFileType("test.zig");
    try std.testing.expectEqual(detect.FileType.Code, file_type);
}

test "detectFileType identifies Python files" {
    const file_type = detect.detectFileType("test.py");
    try std.testing.expectEqual(detect.FileType.Code, file_type);
}

test "detectFileType identifies TypeScript files" {
    const file_type = detect.detectFileType("test.ts");
    try std.testing.expectEqual(detect.FileType.Code, file_type);
}

test "detectFileType identifies JavaScript files" {
    const file_type = detect.detectFileType("test.js");
    try std.testing.expectEqual(detect.FileType.Code, file_type);
}

test "detectFileType identifies Markdown files" {
    const file_type = detect.detectFileType("README.md");
    try std.testing.expectEqual(detect.FileType.Document, file_type);
}

test "detectFileType identifies unknown extensions" {
    const file_type = detect.detectFileType("archive.zip");
    try std.testing.expectEqual(detect.FileType.Unknown, file_type);
}

test "detectFileType handles files without extensions" {
    const file_type = detect.detectFileType("Makefile");
    try std.testing.expectEqual(detect.FileType.Unknown, file_type);
}

test "collectZigFiles finds Zig files in directory" {
    const allocator = std.testing.allocator;
    var root_dir = try fs.cwd().openDir("src", .{ .iterate = true });
    defer root_dir.close();

    const files = try detect.collectZigFiles(allocator, &root_dir, "src");
    defer {
        for (files) |f| allocator.free(f);
        allocator.free(files);
    }

    try std.testing.expect(files.len > 0);

    // Check that at least main.zig is found
    var found_main = false;
    for (files) |file| {
        if (std.mem.endsWith(u8, file, "main.zig")) {
            found_main = true;
            break;
        }
    }
    try std.testing.expect(found_main, "main.zig should be found in src directory");
}

test "collectZigFiles skips zig-cache directory" {
    const allocator = std.testing.allocator;
    var root_dir = try fs.cwd().openDir(".", .{ .iterate = true });
    defer root_dir.close();

    const files = try detect.collectZigFiles(allocator, &root_dir, ".");
    defer {
        for (files) |f| allocator.free(f);
        allocator.free(files);
    }

    // Ensure no zig-cache files are included
    for (files) |file| {
        try std.testing.expect(!std.mem.contains(u8, file, "zig-cache"), "zig-cache should be skipped");
    }
}

test "collectZigFiles handles empty directory" {
    const allocator = std.testing.allocator;

    // Create a temporary empty directory
    const temp_dir = std.testing.tmpDir(.{});
    defer temp_dir.cleanup();

    var root_dir = temp_dir.dir;
    const files = try detect.collectZigFiles(allocator, &root_dir, temp_dir.path);
    defer {
        for (files) |f| allocator.free(f);
        allocator.free(files);
    }

    try std.testing.expectEqual(@as(usize, 0), files.len);
}

test "collectZigFiles handles non-existent directory" {
    const allocator = std.testing.allocator;
    const result = fs.cwd().openDir("non_existent_dir", .{ .iterate = true }) catch |err| {
        try std.testing.expect(err == error.FileNotFound);
        return;
    };
    defer result.close();

    // Should not reach here
    try std.testing.expect(false, "Should have returned error for non-existent directory");
}
