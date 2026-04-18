const std = @import("std");
const fs = std.fs;
const Allocator = std.mem.Allocator;
const ArrayList = std.ArrayList;
const Node = @import("graph.zig").Node;
const Edge = @import("graph.zig").Edge;

pub const ExtractionResult = struct {
    nodes: ArrayList(Node),
    edges: ArrayList(Edge),

    pub fn init(allocator: Allocator) ExtractionResult {
        _ = allocator;
        return ExtractionResult{
            .nodes = ArrayList(Node).empty,
            .edges = ArrayList(Edge).empty,
        };
    }

    pub fn deinit(self: *ExtractionResult, allocator: Allocator) void {
        for (self.nodes.items) |*node| {
            node.deinit(allocator);
        }
        self.nodes.deinit(allocator);

        for (self.edges.items) |*edge| {
            edge.deinit(allocator);
        }
        self.edges.deinit(allocator);
    }
};

fn makeId(allocator: Allocator, parts: []const []const u8) ![]const u8 {
    var buffer = ArrayList(u8).empty;
    defer buffer.deinit(allocator);

    for (parts, 0..) |part, i| {
        if (i > 0) try buffer.append(allocator, '_');
        for (part) |c| {
            if (std.ascii.isAlphanumeric(c)) {
                try buffer.append(allocator, std.ascii.toLower(c));
            } else if (c == '_') {
                try buffer.append(allocator, '_');
            }
        }
    }

    var cleaned = ArrayList(u8).empty;
    errdefer cleaned.deinit(allocator);
    var prev_underscore = false;
    for (buffer.items) |c| {
        if (c == '_') {
            if (!prev_underscore and cleaned.items.len > 0) {
                try cleaned.append(allocator, c);
            }
            prev_underscore = true;
        } else {
            try cleaned.append(allocator, c);
            prev_underscore = false;
        }
    }

    if (cleaned.items.len > 0 and cleaned.items[cleaned.items.len - 1] == '_') {
        _ = cleaned.pop();
    }

    return cleaned.toOwnedSlice(allocator);
}

fn extractFunctions(allocator: Allocator, source: []const u8, file_path: []const u8, result: *ExtractionResult) !void {
    var line: usize = 0;
    var i: usize = 0;
    var in_string = false;
    var in_line_comment = false;
    var in_multiline_comment = false;

    while (i < source.len) {
        // Track string and comment state
        if (i + 1 < source.len and !in_string and !in_line_comment and !in_multiline_comment) {
            if (source[i] == '/' and source[i + 1] == '/') {
                in_line_comment = true;
                i += 2;
                continue;
            } else if (source[i] == '/' and source[i + 1] == '*') {
                in_multiline_comment = true;
                i += 2;
                continue;
            } else if (source[i] == '"') {
                in_string = true;
                i += 1;
                continue;
            }
        } else if (in_string and source[i] == '"') {
            in_string = false;
            i += 1;
            continue;
        } else if (in_line_comment and source[i] == '\n') {
            in_line_comment = false;
        } else if (in_multiline_comment and i + 1 < source.len and source[i] == '*' and source[i + 1] == '/') {
            in_multiline_comment = false;
            i += 2;
            continue;
        }

        // Skip parsing when inside strings/comments
        if (in_string or in_line_comment or in_multiline_comment) {
            if (source[i] == '\n') line += 1;
            i += 1;
            continue;
        }

        while (i < source.len and std.ascii.isWhitespace(source[i])) : (i += 1) {
            if (source[i] == '\n') line += 1;
        }

        if (i >= source.len) break;

        if (i + 2 < source.len and source[i] == 'p' and source[i + 1] == 'u' and source[i + 2] == 'b') {
            i += 3;
            while (i < source.len and std.ascii.isWhitespace(source[i])) : (i += 1) {
                if (source[i] == '\n') line += 1;
            }
        }

        if (i + 1 < source.len and source[i] == 'f' and source[i + 1] == 'n') {
            i += 2;
            while (i < source.len and std.ascii.isWhitespace(source[i])) : (i += 1) {
                if (source[i] == '\n') line += 1;
            }

            const start_name = i;
            while (i < source.len and !std.ascii.isWhitespace(source[i]) and source[i] != '(') : (i += 1) {}
            const func_name = source[start_name..i];

            if (func_name.len > 0) {
                const id = try makeId(allocator, &[_][]const u8{func_name});
                const location = try std.fmt.allocPrint(allocator, "L{d}", .{line});

                const node = Node{
                    .id = id,
                    .label = try allocator.dupe(u8, func_name),
                    .source_file = try allocator.dupe(u8, file_path),
                    .source_location = location,
                    .node_type = try allocator.dupe(u8, "function"),
                };

                try result.nodes.append(allocator, node);
            }
        } else {
            i += 1;
        }
    }
}

fn extractStructs(allocator: Allocator, source: []const u8, file_path: []const u8, result: *ExtractionResult) !void {
    var line: usize = 0;
    var i: usize = 0;

    while (i < source.len) {
        while (i < source.len and std.ascii.isWhitespace(source[i])) : (i += 1) {
            if (source[i] == '\n') line += 1;
        }

        if (i >= source.len) break;

        const is_pub = (i + 2 < source.len and source[i] == 'p' and source[i + 1] == 'u' and source[i + 2] == 'b');
        if (is_pub) i += 3;

        while (i < source.len and std.ascii.isWhitespace(source[i])) : (i += 1) {
            if (source[i] == '\n') line += 1;
        }

        if (i >= source.len) break;

        if (i + 4 < source.len and source[i] == 'c' and source[i + 1] == 'o' and source[i + 2] == 'n' and source[i + 3] == 's' and source[i + 4] == 't') {
            i += 5;
            while (i < source.len and std.ascii.isWhitespace(source[i])) : (i += 1) {
                if (source[i] == '\n') line += 1;
            }

            const start_name = i;
            while (i < source.len and !std.ascii.isWhitespace(source[i]) and source[i] != '=') : (i += 1) {}
            const struct_name = source[start_name..i];

            if (struct_name.len > 0) {
                while (i < source.len and std.ascii.isWhitespace(source[i])) : (i += 1) {
                    if (source[i] == '\n') line += 1;
                }

                if (i + 5 < source.len and source[i] == 's' and source[i + 1] == 't' and source[i + 2] == 'r' and source[i + 3] == 'u' and source[i + 4] == 'c' and source[i + 5] == 't') {
                    const id = try makeId(allocator, &[_][]const u8{struct_name});
                    const location = try std.fmt.allocPrint(allocator, "L{d}", .{line});

                    const node = Node{
                        .id = id,
                        .label = try allocator.dupe(u8, struct_name),
                        .source_file = try allocator.dupe(u8, file_path),
                        .source_location = location,
                        .node_type = try allocator.dupe(u8, "struct"),
                    };

                    try result.nodes.append(allocator, node);
                }
            }
        } else if (i + 5 < source.len and source[i] == 's' and source[i + 1] == 't' and source[i + 2] == 'r' and source[i + 3] == 'u' and source[i + 4] == 'c' and source[i + 5] == 't') {
            i += 6;
            while (i < source.len and std.ascii.isWhitespace(source[i])) : (i += 1) {
                if (source[i] == '\n') line += 1;
            }

            const start_name = i;
            while (i < source.len and !std.ascii.isWhitespace(source[i]) and source[i] != '{') : (i += 1) {}
            const struct_name = source[start_name..i];

            if (struct_name.len > 0 and struct_name.len < 100) { // Filter out garbage
                const id = try makeId(allocator, &[_][]const u8{struct_name});
                const location = try std.fmt.allocPrint(allocator, "L{d}", .{line});

                const node = Node{
                    .id = id,
                    .label = try allocator.dupe(u8, struct_name),
                    .source_file = try allocator.dupe(u8, file_path),
                    .source_location = location,
                    .node_type = try allocator.dupe(u8, "struct"),
                };

                try result.nodes.append(allocator, node);
            }
        } else {
            i += 1;
        }
    }
}

pub fn extractZigFile(allocator: Allocator, file_path: []const u8) !ExtractionResult {
    var result = ExtractionResult.init(allocator);
    errdefer result.deinit(allocator);

    const cwd = std.fs.cwd();
    const file = try cwd.openFile(file_path, .{});
    defer file.close();

    const source = try file.readToEndAlloc(allocator, 1024 * 1024 * 10);
    defer allocator.free(source);

    try extractFunctions(allocator, source, file_path, &result);
    try extractStructs(allocator, source, file_path, &result);
    try extractCalls(allocator, source, file_path, &result);
    try extractImports(allocator, source, file_path, &result);

    return result;
}

fn extractCalls(allocator: Allocator, source: []const u8, file_path: []const u8, result: *ExtractionResult) !void {
    _ = file_path;

    // Build function name set for lookup
    var func_set = std.StringHashMap(void).init(allocator);
    defer func_set.deinit();

    for (result.nodes.items) |node| {
        if (std.mem.eql(u8, node.node_type, "function")) {
            try func_set.put(node.label, {});
        }
    }

    var i: usize = 0;
    var current_function: []const u8 = "";
    var line: usize = 0;
    var paren_depth: usize = 0;

    while (i < source.len) {
        if (source[i] == '\n') line += 1;

        // Track function scope
        if (i + 2 < source.len and source[i] == 'f' and source[i + 1] == 'n') {
            var j = i + 2;
            while (j < source.len and std.ascii.isWhitespace(source[j])) : (j += 1) {
                if (source[j] == '\n') line += 1;
            }
            const start_name = j;
            while (j < source.len and !std.ascii.isWhitespace(source[j]) and source[j] != '(') : (j += 1) {}
            current_function = source[start_name..j];
        }

        // Track parentheses for scope
        if (source[i] == '(') paren_depth += 1;
        if (source[i] == ')') {
            if (paren_depth > 0) paren_depth -= 1;
            if (paren_depth == 0) current_function = "";
        }

        // Look for function calls (identifier followed by '(')
        if (std.ascii.isAlphanumeric(source[i]) or source[i] == '_') {
            const start = i;
            while (i < source.len and (std.ascii.isAlphanumeric(source[i]) or source[i] == '_')) : (i += 1) {}

            const identifier = source[start..i];

            // Skip whitespace
            while (i < source.len and std.ascii.isWhitespace(source[i])) : (i += 1) {
                if (source[i] == '\n') line += 1;
            }

            // Check for opening parenthesis (function call)
            if (i < source.len and source[i] == '(' and func_set.get(identifier) != null and current_function.len > 0) {
                const edge = Edge{
                    .source = try allocator.dupe(u8, current_function),
                    .target = try allocator.dupe(u8, identifier),
                    .relation = try allocator.dupe(u8, "calls"),
                    .confidence = try allocator.dupe(u8, "high"),
                };
                try result.edges.append(allocator, edge);
            }
        } else {
            i += 1;
        }
    }
}

fn extractImports(allocator: Allocator, source: []const u8, file_path: []const u8, result: *ExtractionResult) !void {
    var i: usize = 0;
    while (i < source.len) {
        while (i < source.len and std.ascii.isWhitespace(source[i])) : (i += 1) {}

        if (i >= source.len) break;

        // Look for "const std = @import(" pattern
        if (i + 4 < source.len and source[i] == 'c' and source[i + 1] == 'o' and source[i + 2] == 'n' and source[i + 3] == 's' and source[i + 4] == 't') {
            i += 5;
            while (i < source.len and std.ascii.isWhitespace(source[i])) : (i += 1) {}

            const start = i;
            while (i < source.len and !std.ascii.isWhitespace(source[i]) and source[i] != '=') : (i += 1) {}
            const import_name = source[start..i];

            if (import_name.len > 0) {
                while (i < source.len and std.ascii.isWhitespace(source[i])) : (i += 1) {}
                if (i < source.len and source[i] == '=') {
                    i += 1;
                    while (i < source.len and std.ascii.isWhitespace(source[i])) : (i += 1) {}
                    if (i + 7 < source.len and source[i] == '@' and source[i + 1] == 'i' and source[i + 2] == 'm' and source[i + 3] == 'p' and source[i + 4] == 'o' and source[i + 5] == 'r' and source[i + 6] == 't') {
                        // This is an import - create an import node
                        const id = try makeId(allocator, &[_][]const u8{import_name});
                        const node = Node{
                            .id = id,
                            .label = try allocator.dupe(u8, import_name),
                            .source_file = try allocator.dupe(u8, file_path),
                            .source_location = try allocator.dupe(u8, "import"),
                            .node_type = try allocator.dupe(u8, "module"),
                        };
                        try result.nodes.append(allocator, node);
                    }
                }
            }
        } else {
            i += 1;
        }
    }
}
