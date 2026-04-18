const std = @import("std");
const cache_module = @import("cache.zig");
const Allocator = std.mem.Allocator;

test "Cache initialization" {
    const allocator = std.testing.allocator;
    var cache = cache_module.Cache.init(allocator, 60);
    defer cache.deinit();
    
    try std.testing.expectEqual(@as(i64, 60), cache.ttl_seconds);
}

test "Cache put and get" {
    const allocator = std.testing.allocator;
    var cache = cache_module.Cache.init(allocator, 60);
    defer cache.deinit();
    
    try cache.put("key1", "value1");
    
    const value = cache.get("key1");
    try std.testing.expect(value != null);
    try std.testing.expectEqualStrings("value1", value.?);
}

test "Cache get returns null for missing key" {
    const allocator = std.testing.allocator;
    var cache = cache_module.Cache.init(allocator, 60);
    defer cache.deinit();
    
    const value = cache.get("nonexistent");
    try std.testing.expect(value == null);
}

test "Cache put overwrites existing value" {
    const allocator = std.testing.allocator;
    var cache = cache_module.Cache.init(allocator, 60);
    defer cache.deinit();
    
    try cache.put("key1", "value1");
    try cache.put("key1", "value2");
    
    const value = cache.get("key1");
    try std.testing.expect(value != null);
    try std.testing.expectEqualStrings("value2", value.?);
}

test "Cache clear removes all entries" {
    const allocator = std.testing.allocator;
    var cache = cache_module.Cache.init(allocator, 60);
    defer cache.deinit();
    
    try cache.put("key1", "value1");
    try cache.put("key2", "value2");
    
    cache.clear();
    
    try std.testing.expectEqual(@as(usize, 0), cache.entries.count());
}

test "Cache handles TTL expiration" {
    const allocator = std.testing.allocator;
    var cache = cache_module.Cache.init(allocator, 0); // 0 TTL means immediate expiration
    defer cache.deinit();
    
    try cache.put("key1", "value1");
    
    // Should be expired immediately
    const value = cache.get("key1");
    try std.testing.expect(value == null);
}

test "Cache deinit cleanup" {
    const allocator = std.testing.allocator;
    var cache = cache_module.Cache.init(allocator, 60);
    
    try cache.put("key1", "value1");
    try cache.put("key2", "value2");
    
    cache.deinit();
    
    try std.testing.expect(true);
}
