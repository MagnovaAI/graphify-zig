const std = @import("std");
const ignore_module = @import("ignore.zig");
const IgnoreRules = ignore_module.IgnoreRules;
const Allocator = std.mem.Allocator;

test "IgnoreRules initialization" {
    const allocator = std.testing.allocator;
    var rules = try IgnoreRules.init(allocator);
    defer rules.deinit(allocator);

    try std.testing.expectEqual(@as(usize, 0), rules.patterns.items.len);
}

test "IgnoreRules add pattern" {
    const allocator = std.testing.allocator;
    var rules = try IgnoreRules.init(allocator);
    defer rules.deinit(allocator);

    try rules.addPattern(allocator, "*.zig-cache");
    try std.testing.expectEqual(@as(usize, 1), rules.patterns.items.len);
}

test "IgnoreRules shouldIgnore basic pattern" {
    const allocator = std.testing.allocator;
    var rules = try IgnoreRules.init(allocator);
    defer rules.deinit(allocator);

    try rules.addPattern(allocator, "zig-cache");

    try std.testing.expect(rules.shouldIgnore("zig-cache"));
    try std.testing.expect(!rules.shouldIgnore("src"));
}

test "IgnoreRules wildcard pattern" {
    const allocator = std.testing.allocator;
    var rules = try IgnoreRules.init(allocator);
    defer rules.deinit(allocator);

    try rules.addPattern(allocator, "*.pyc");

    try std.testing.expect(rules.shouldIgnore("module.pyc"));
    try std.testing.expect(!rules.shouldIgnore("module.py"));
}

test "IgnoreRules directory pattern" {
    const allocator = std.testing.allocator;
    var rules = try IgnoreRules.init(allocator);
    defer rules.deinit(allocator);

    try rules.addPattern(allocator, "node_modules/");

    try std.testing.expect(rules.shouldIgnore("node_modules/package"));
    try std.testing.expect(!rules.shouldIgnore("src/node_modules"));
}

test "IgnoreRules multiple patterns" {
    const allocator = std.testing.allocator;
    var rules = try IgnoreRules.init(allocator);
    defer rules.deinit(allocator);

    try rules.addPattern(allocator, "*.zig-cache");
    try rules.addPattern(allocator, "node_modules/");
    try rules.addPattern(allocator, "*.pyc");

    try std.testing.expectEqual(@as(usize, 3), rules.patterns.items.len);
    try std.testing.expect(rules.shouldIgnore("cache.zig-cache"));
    try std.testing.expect(rules.shouldIgnore("node_modules/lib"));
    try std.testing.expect(rules.shouldIgnore("test.pyc"));
}

test "IgnoreRules empty string pattern" {
    const allocator = std.testing.allocator;
    var rules = try IgnoreRules.init(allocator);
    defer rules.deinit(allocator);

    try rules.addPattern(allocator, "");

    // Empty pattern should not match anything
    try std.testing.expect(!rules.shouldIgnore("anything"));
}

test "IgnoreRules complex pattern" {
    const allocator = std.testing.allocator;
    var rules = try IgnoreRules.init(allocator);
    defer rules.deinit(allocator);

    try rules.addPattern(allocator, "build/");
    try rules.addPattern(allocator, "*.o");

    try std.testing.expect(rules.shouldIgnore("build/main.o"));
    try std.testing.expect(rules.shouldIgnore("src/test.o"));
    try std.testing.expect(!rules.shouldIgnore("src/test.zig"));
}

test "IgnoreRules deinit cleanup" {
    const allocator = std.testing.allocator;
    var rules = try IgnoreRules.init(allocator);

    try rules.addPattern(allocator, "*.zig-cache");
    try rules.addPattern(allocator, "node_modules/");

    rules.deinit(allocator);

    // If deinit worked correctly, no memory leaks should occur
    try std.testing.expect(true);
}

test "IgnoreRules handles special characters" {
    const allocator = std.testing.allocator;
    var rules = try IgnoreRules.init(allocator);
    defer rules.deinit(allocator);

    try rules.addPattern(allocator, "#*");

    try std.testing.expect(rules.shouldIgnore("#temp"));
    try std.testing.expect(!rules.shouldIgnore("temp"));
}

test "IgnoreRules case sensitivity" {
    const allocator = std.testing.allocator;
    var rules = try IgnoreRules.init(allocator);
    defer rules.deinit(allocator);

    try rules.addPattern(allocator, "*.ZIG");

    try std.testing.expect(rules.shouldIgnore("FILE.ZIG"));
    try std.testing.expect(!rules.shouldIgnore("file.zig"));
}
