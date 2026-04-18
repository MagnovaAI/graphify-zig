const std = @import("std");
const Allocator = std.mem.Allocator;

pub const IgnoreRules = struct {
    patterns: std.ArrayList([]const u8),
    default_ignores: []const []const u8 = &[_][]const u8{
        ".git",
        ".zig-cache",
        "zig-cache",
        "zig-out",
        "target",
        "node_modules",
        ".venv",
        "venv",
        "__pycache__",
        "*.pyc",
        ".DS_Store",
        "build",
        "dist",
    },

    pub fn init() IgnoreRules {
        return IgnoreRules{
            .patterns = std.ArrayList([]const u8).empty,
        };
    }

    pub fn deinit(self: *IgnoreRules, allocator: Allocator) void {
        for (self.patterns.items) |pattern| {
            allocator.free(pattern);
        }
        self.patterns.deinit(allocator);
    }

    pub fn shouldIgnore(self: *IgnoreRules, path: []const u8) bool {
        // Check default ignores
        for (self.default_ignores) |pattern| {
            if (self.matchesPattern(path, pattern)) {
                return true;
            }
        }

        // Check custom patterns
        for (self.patterns.items) |pattern| {
            if (self.matchesPattern(path, pattern)) {
                return true;
            }
        }

        return false;
    }

    fn matchesPattern(self: *IgnoreRules, path: []const u8, pattern: []const u8) bool {
        // Handle wildcard patterns
        const has_wildcard = std.mem.indexOf(u8, pattern, "*");
        if (has_wildcard != null) {
            return self.wildcardMatch(path, pattern);
        }

        // Check if path contains pattern as a path component
        const contains = std.mem.indexOf(u8, path, pattern);
        if (contains != null) {
            // Ensure it's a whole path component, not a substring
            const idx = contains.?;
            const before = if (idx == 0) '/' else path[idx - 1];
            const after = if (idx + pattern.len >= path.len) '/' else path[idx + pattern.len];
            if ((before == '/' or before == 0) and (after == '/' or after == 0)) {
                return true;
            }
        }

        // Check exact match
        if (std.mem.eql(u8, path, pattern)) {
            return true;
        }

        return false;
    }

    fn wildcardMatch(self: *IgnoreRules, text: []const u8, pattern: []const u8) bool {
        _ = self;

        var text_idx: usize = 0;
        var pattern_idx: usize = 0;
        var star_idx: usize = 0;
        var match_idx: usize = 0;

        while (text_idx < text.len) {
            if (pattern_idx < pattern.len and pattern[pattern_idx] == '*') {
                star_idx = pattern_idx;
                match_idx = text_idx;
                pattern_idx += 1;
            } else if (pattern_idx < pattern.len and (pattern[pattern_idx] == text[text_idx] or pattern[pattern_idx] == '?')) {
                text_idx += 1;
                pattern_idx += 1;
            } else if (star_idx > 0) {
                pattern_idx = star_idx + 1;
                match_idx += 1;
                text_idx = match_idx;
            } else {
                return false;
            }
        }

        while (pattern_idx < pattern.len and pattern[pattern_idx] == '*') {
            pattern_idx += 1;
        }

        return pattern_idx == pattern.len;
    }

    pub fn addPattern(self: *IgnoreRules, allocator: Allocator, pattern: []const u8) !void {
        const pattern_copy = try allocator.dupe(u8, pattern);
        try self.patterns.append(allocator, pattern_copy);
    }
};
