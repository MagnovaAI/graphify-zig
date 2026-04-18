const std = @import("std");
const Allocator = std.mem.Allocator;

pub const FileEvent = struct {
    path: []const u8,
    event_type: EventType,
    
    pub const EventType = enum {
        created,
        modified,
        deleted,
    };
};

pub const Watcher = struct {
    watched_paths: std.ArrayList([]const u8),
    allocator: Allocator,
    
    pub fn init(allocator: Allocator) Watcher {
        return Watcher{
            .watched_paths = .empty,
            .allocator = allocator,
        };
    }

    pub fn deinit(self: *Watcher) void {
        for (self.watched_paths.items) |path| {
            self.allocator.free(path);
        }
        self.watched_paths.deinit(self.allocator);
    }

    pub fn addWatch(self: *Watcher, path: []const u8) !void {
        const path_copy = try self.allocator.dupe(u8, path);
        try self.watched_paths.append(self.allocator, path_copy);
    }
    
    pub fn checkChanges(self: *Watcher, events: *std.ArrayList(FileEvent)) !void {
        // Simple implementation - check file modification times
        for (self.watched_paths.items) |path| {
            const cwd = std.fs.cwd();
            const file = cwd.openFile(path, .{}) catch |err| {
                if (err == error.FileNotFound) {
                    try events.append(self.allocator, FileEvent{
                        .path = try self.allocator.dupe(u8, path),
                        .event_type = .deleted,
                    });
                }
                continue;
            };
            defer file.close();
            
            const stat = file.stat() catch continue;
            const now_ns = std.time.timestamp() * std.time.ns_per_s;
            
            // If file was modified in the last second, consider it changed
            if (now_ns - stat.mtime < std.time.ns_per_s) {
                try events.append(self.allocator, FileEvent{
                    .path = try self.allocator.dupe(u8, path),
                    .event_type = .modified,
                });
            }
        }
    }
};
