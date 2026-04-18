const std = @import("std");
const Allocator = std.mem.Allocator;

pub const IngestOptions = struct {
    max_file_size: usize = 10 * 1024 * 1024, // 10MB default
    allowed_extensions: []const []const u8 = &.{".zig", ".py", ".ts", ".js"},
};

pub const IngestResult = struct {
    files_processed: usize,
    total_bytes: usize,
    errors: std.ArrayList([]const u8),
    allocator: Allocator,

    pub fn init(allocator: Allocator) IngestResult {
        return IngestResult{
            .files_processed = 0,
            .total_bytes = 0,
            .errors = .empty,
            .allocator = allocator,
        };
    }

    pub fn deinit(self: *IngestResult) void {
        for (self.errors.items) |err| {
            self.allocator.free(err);
        }
        self.errors.deinit(self.allocator);
    }
};

pub fn ingestDirectory(allocator: Allocator, path: []const u8, options: IngestOptions) !IngestResult {
    var result = IngestResult.init(allocator);
    errdefer result.deinit();
    
    const cwd = std.fs.cwd();
    var dir = try cwd.openDir(path, .{ .iterate = true });
    defer dir.close();
    
    var walker = try dir.walk(allocator);
    defer walker.deinit();
    
    while (try walker.next()) |entry| {
        if (entry.kind == .file) {
            if (try shouldProcessFile(entry.path, options)) {
                const file_size = processFile(allocator, dir, entry.path, options) catch |err| {
                    try result.errors.append(allocator, try std.fmt.allocPrint(allocator, "Error processing {s}: {}", .{entry.path, err}));
                    continue;
                };
                if (file_size) |size| {
                    result.files_processed += 1;
                    result.total_bytes += size;
                }
            }
        }
    }
    
    return result;
}

fn shouldProcessFile(path: []const u8, options: IngestOptions) !bool {
    for (options.allowed_extensions) |ext| {
        if (std.mem.endsWith(u8, path, ext)) {
            return true;
        }
    }
    return false;
}

fn processFile(allocator: Allocator, dir: std.fs.Dir, path: []const u8, options: IngestOptions) !?usize {
    const file = dir.openFile(path, .{}) catch |err| {
        if (err == error.FileNotFound) return null;
        return err;
    };
    defer file.close();
    
    const stat = try file.stat();
    if (stat.size > options.max_file_size) {
        return error.FileTooLarge;
    }
    
    // Read file content
    const content = try file.readToEndAlloc(allocator, options.max_file_size);
    defer allocator.free(content);
    
    return stat.size;
}
