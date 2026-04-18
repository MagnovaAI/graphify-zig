const std = @import("std");
const extract = @import("extract.zig");
const Allocator = std.mem.Allocator;

test "makeId strips dots and underscores" {
    const result1 = extract.makeId("_auth");
    try std.testing.expectEqualStrings("auth", result1);

    const result2 = extract.makeId(".httpx._client");
    try std.testing.expectEqualStrings("httpx_client", result2);
}

test "makeId is consistent" {
    const result1 = extract.makeId("foo");
    const result2 = extract.makeId("foo");
    try std.testing.expectEqualStrings(result1, result2);
}

test "makeId no leading trailing underscores" {
    const result = extract.makeId("__init__");
    try std.testing.expect(!std.mem.startsWith(u8, result, "_"));
    try std.testing.expect(!std.mem.endsWith(u8, result, "_"));
}

test "makeId handles empty string" {
    const result = extract.makeId("");
    try std.testing.expectEqualStrings("", result);
}

test "makeId handles single character" {
    const result = extract.makeId("a");
    try std.testing.expectEqualStrings("a", result);
}

test "extractZigFile finds functions" {
    const allocator = std.testing.allocator;
    const result = try extract.extractZigFile(allocator, "src/extract.zig");
    defer result.deinit(allocator);

    // Check that some functions were found
    try std.testing.expect(result.nodes.items.len > 0);

    // Look for specific function
    var found_extract_functions = false;
    for (result.nodes.items) |node| {
        if (std.mem.eql(u8, node.label, "extractFunctions")) {
            found_extract_functions = true;
            break;
        }
    }
    try std.testing.expect(found_extract_functions, "extractFunctions should be found");
}

test "extractZigFile finds structs" {
    const allocator = std.testing.allocator;
    const result = try extract.extractZigFile(allocator, "src/graph.zig");
    defer result.deinit(allocator);

    // Check that structs were found
    var found_struct = false;
    for (result.nodes.items) |node| {
        if (std.mem.eql(u8, node.node_type, "struct")) {
            found_struct = true;
            break;
        }
    }
    try std.testing.expect(found_struct, "At least one struct should be found");
}

test "extractZigFile handles non-existent file" {
    const allocator = std.testing.allocator;
    const result = extract.extractZigFile(allocator, "non_existent_file.zig") catch |err| {
        try std.testing.expect(err == error.FileNotFound);
        return;
    };

    // Should not reach here
    try std.testing.expect(false, "Should have returned error for non-existent file");
}

test "ExtractionResult deinit cleanup" {
    const allocator = std.testing.allocator;
    var result = try extract.extractZigFile(allocator, "src/main.zig");
    result.deinit(allocator);

    // If deinit worked correctly, no memory leaks should occur
    try std.testing.expect(true);
}

test "makeId handles complex identifiers" {
    const result = extract.makeId("_private__helper_function");
    try std.testing.expectEqualStrings("private_helper_function", result);
}

test "makeId preserves alphanumeric content" {
    const result = extract.makeId("function123_name");
    try std.testing.expectEqualStrings("function123_name", result);
}
