const std = @import("std");
const ingest_module = @import("ingest.zig");
const Allocator = std.mem.Allocator;

test "IngestOptions default values" {
    const options = ingest_module.IngestOptions{};
    try std.testing.expectEqual(@as(usize, 10 * 1024 * 1024), options.max_file_size);
}

test "IngestResult initialization" {
    const allocator = std.testing.allocator;
    var result = ingest_module.IngestResult.init(allocator);
    defer result.deinit();
    
    try std.testing.expectEqual(@as(usize, 0), result.files_processed);
    try std.testing.expectEqual(@as(usize, 0), result.total_bytes);
    try std.testing.expectEqual(@as(usize, 0), result.errors.items.len);
}

test "IngestResult deinit cleanup" {
    const allocator = std.testing.allocator;
    var result = ingest_module.IngestResult.init(allocator);
    
    try result.errors.append(try allocator.dupe(u8, "test error"));
    
    result.deinit();
    
    try std.testing.expect(true);
}

test "shouldProcessFile with allowed extension" {
    const options = ingest_module.IngestOptions{};
    
    const should_process = try ingest_module.shouldProcessFile("test.zig", options);
    try std.testing.expect(should_process);
}

test "shouldProcessFile with disallowed extension" {
    const options = ingest_module.IngestOptions{};
    
    const should_process = try ingest_module.shouldProcessFile("test.txt", options);
    try std.testing.expect(!should_process);
}

test "shouldProcessFile with Python extension" {
    const options = ingest_module.IngestOptions{};
    
    const should_process = try ingest_module.shouldProcessFile("test.py", options);
    try std.testing.expect(should_process);
}

test "shouldProcessFile with TypeScript extension" {
    const options = ingest_module.IngestOptions{};
    
    const should_process = try ingest_module.shouldProcessFile("test.ts", options);
    try std.testing.expect(should_process);
}
