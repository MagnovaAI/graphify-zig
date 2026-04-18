const std = @import("std");
const Allocator = std.mem.Allocator;

test "Pipeline memory management" {
    const allocator = std.testing.allocator;
    
    // Simulate pipeline allocation and deallocation
    const data = try allocator.alloc(u8, 100);
    defer allocator.free(data);
    
    try std.testing.expectEqual(@as(usize, 100), data.len);
}

test "Pipeline error handling" {
    const allocator = std.testing.allocator;
    
    // Test error propagation
    const result = allocator.alloc(u8, 0) catch |err| {
        try std.testing.expect(err == error.OutOfMemory);
        return;
    };
    
    defer allocator.free(result);
    try std.testing.expect(false, "Should have failed");
}
