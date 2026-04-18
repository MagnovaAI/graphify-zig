const std = @import("std");
const Allocator = std.mem.Allocator;

pub const CacheEntry = struct {
    key: []const u8,
    value: []const u8,
    timestamp: i64,
};

pub const Cache = struct {
    entries: std.HashMap([]const u8, CacheEntry, std.hash_map.StringContext, std.hash_map.default_max_load),
    allocator: Allocator,
    ttl_seconds: i64,
    
    pub fn init(allocator: Allocator, ttl_seconds: i64) Cache {
        return Cache{
            .entries = std.HashMap([]const u8, CacheEntry, std.hash_map.StringContext, std.hash_map.default_max_load).init(allocator),
            .allocator = allocator,
            .ttl_seconds = ttl_seconds,
        };
    }
    
    pub fn deinit(self: *Cache) void {
        var iter = self.entries.iterator();
        while (iter.next()) |entry| {
            self.allocator.free(entry.value_ptr.key);
            self.allocator.free(entry.value_ptr.value);
        }
        self.entries.deinit();
    }
    
    pub fn get(self: *Cache, key: []const u8) ?[]const u8 {
        const entry = self.entries.get(key) orelse return null;
        
        const now = std.time.timestamp();
        if (now - entry.timestamp > self.ttl_seconds) {
            // Entry expired
            _ = self.entries.remove(key);
            return null;
        }
        
        return entry.value;
    }
    
    pub fn put(self: *Cache, key: []const u8, value: []const u8) !void {
        const key_copy = try self.allocator.dupe(u8, key);
        errdefer self.allocator.free(key_copy);
        
        const value_copy = try self.allocator.dupe(u8, value);
        errdefer self.allocator.free(value_copy);
        
        const entry = CacheEntry{
            .key = key_copy,
            .value = value_copy,
            .timestamp = std.time.timestamp(),
        };
        
        if (self.entries.fetchPut(key_copy, entry)) |old_entry| {
            self.allocator.free(old_entry.value.key);
            self.allocator.free(old_entry.value.value);
        }
    }
    
    pub fn clear(self: *Cache) void {
        var iter = self.entries.iterator();
        while (iter.next()) |entry| {
            self.allocator.free(entry.value_ptr.key);
            self.allocator.free(entry.value_ptr.value);
        }
        self.entries.clear();
    }
}
