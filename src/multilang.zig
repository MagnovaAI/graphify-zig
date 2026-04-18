const std = @import("std");
const Allocator = std.mem.Allocator;

pub const Language = enum {
    zig,
    python,
    typescript,
    javascript,
    unknown,
};

pub fn detectLanguage(filename: []const u8) Language {
    if (std.mem.endsWith(u8, filename, ".zig")) return .zig;
    if (std.mem.endsWith(u8, filename, ".py")) return .python;
    if (std.mem.endsWith(u8, filename, ".ts")) return .typescript;
    if (std.mem.endsWith(u8, filename, ".js")) return .javascript;
    return .unknown;
}

pub const ParseResult = struct {
    nodes: std.ArrayList(Node),
    edges: std.ArrayList(Edge),
    
    allocator: Allocator,

    pub fn init(allocator: Allocator) ParseResult {
        return ParseResult{
            .nodes = .empty,
            .edges = .empty,
            .allocator = allocator,
        };
    }

    pub fn deinit(self: *ParseResult) void {
        for (self.nodes.items) |*node| {
            node.deinit();
        }
        self.nodes.deinit(self.allocator);
        self.edges.deinit(self.allocator);
    }
};

pub const Node = struct {
    id: []const u8,
    label: []const u8,
    source_file: []const u8,
    source_location: []const u8,
    node_type: []const u8,
    
    pub fn deinit(_: *Node) void {
        // Strings are owned by caller
    }
};

pub const Edge = struct {
    source: []const u8,
    target: []const u8,
    relation: []const u8,
    confidence: []const u8,
};

/// Simple regex-based parsing for Python functions/classes
pub fn parsePython(allocator: Allocator, content: []const u8, filename: []const u8) !ParseResult {
    var result = ParseResult.init(allocator);
    errdefer result.deinit();
    
    var line_iter = std.mem.splitScalar(u8, content, '\n');
    var line_num: usize = 1;
    
    while (line_iter.next()) |line| {
        // Skip empty lines and comments
        const trimmed = std.mem.trim(u8, line, " \t");
        if (trimmed.len == 0 or std.mem.startsWith(u8, trimmed, "#")) {
            line_num += 1;
            continue;
        }
        
        // Parse function definitions
        if (std.mem.startsWith(u8, trimmed, "def ")) {
            const func_name = extractFunctionName(trimmed);
            if (func_name.len > 0) {
                const node_id = try std.fmt.allocPrint(allocator, "{s}:{d}:{s}", .{filename, line_num, func_name});
                const location = try std.fmt.allocPrint(allocator, "L{d}", .{line_num});
                
                try result.nodes.append(allocator, Node{
                    .id = node_id,
                    .label = func_name,
                    .source_file = filename,
                    .source_location = location,
                    .node_type = "function",
                });
            }
        }
        
        // Parse class definitions
        if (std.mem.startsWith(u8, trimmed, "class ")) {
            const class_name = extractClassName(trimmed);
            if (class_name.len > 0) {
                const node_id = try std.fmt.allocPrint(allocator, "{s}:{d}:{s}", .{filename, line_num, class_name});
                const location = try std.fmt.allocPrint(allocator, "L{d}", .{line_num});
                
                try result.nodes.append(allocator, Node{
                    .id = node_id,
                    .label = class_name,
                    .source_file = filename,
                    .source_location = location,
                    .node_type = "class",
                });
            }
        }
        
        line_num += 1;
    }
    
    return result;
}

/// Simple regex-based parsing for TypeScript/JavaScript functions/classes
pub fn parseJavaScript(allocator: Allocator, content: []const u8, filename: []const u8) !ParseResult {
    var result = ParseResult.init(allocator);
    errdefer result.deinit();
    
    var line_iter = std.mem.splitScalar(u8, content, '\n');
    var line_num: usize = 1;
    
    while (line_iter.next()) |line| {
        const trimmed = std.mem.trim(u8, line, " \t");
        if (trimmed.len == 0 or std.mem.startsWith(u8, trimmed, "//")) {
            line_num += 1;
            continue;
        }
        
        // Parse function definitions
        if (std.mem.indexOf(u8, trimmed, "function ") != null or 
            std.mem.indexOf(u8, trimmed, "=>") != null) {
            const func_name = extractJSFunctionName(trimmed);
            if (func_name.len > 0) {
                const node_id = try std.fmt.allocPrint(allocator, "{s}:{d}:{s}", .{filename, line_num, func_name});
                const location = try std.fmt.allocPrint(allocator, "L{d}", .{line_num});
                
                try result.nodes.append(allocator, Node{
                    .id = node_id,
                    .label = func_name,
                    .source_file = filename,
                    .source_location = location,
                    .node_type = "function",
                });
            }
        }
        
        // Parse class definitions
        if (std.mem.startsWith(u8, trimmed, "class ")) {
            const class_name = extractJSClassName(trimmed);
            if (class_name.len > 0) {
                const node_id = try std.fmt.allocPrint(allocator, "{s}:{d}:{s}", .{filename, line_num, class_name});
                const location = try std.fmt.allocPrint(allocator, "L{d}", .{line_num});
                
                try result.nodes.append(allocator, Node{
                    .id = node_id,
                    .label = class_name,
                    .source_file = filename,
                    .source_location = location,
                    .node_type = "class",
                });
            }
        }
        
        line_num += 1;
    }
    
    return result;
}

fn extractFunctionName(line: []const u8) []const u8 {
    const after_def = line[4..];
    const paren_idx = std.mem.indexOfScalar(u8, after_def, '(') orelse return "";
    const func_name = std.mem.trim(u8, after_def[0..paren_idx], " \t");
    return func_name;
}

fn extractClassName(line: []const u8) []const u8 {
    const after_class = line[6..];
    const colon_or_paren = std.mem.indexOfAny(u8, after_class, "(:") orelse return "";
    const class_name = std.mem.trim(u8, after_class[0..colon_or_paren], " \t");
    return class_name;
}

fn extractJSFunctionName(line: []const u8) []const u8 {
    const func_idx = std.mem.indexOf(u8, line, "function ") orelse {
        // Try arrow function: const name = () =>
        const const_idx = std.mem.indexOf(u8, line, "const ") orelse return "";
        const after_const = line[const_idx + 6 ..];
        const equals_idx = std.mem.indexOfScalar(u8, after_const, '=') orelse return "";
        return std.mem.trim(u8, after_const[0..equals_idx], " \t");
    };
    
    const after_func = line[func_idx + 9 ..];
    const paren_idx = std.mem.indexOfScalar(u8, after_func, '(') orelse return "";
    return std.mem.trim(u8, after_func[0..paren_idx], " \t");
}

fn extractJSClassName(line: []const u8) []const u8 {
    const after_class = line[6..];
    const brace_idx = std.mem.indexOfScalar(u8, after_class, '{') orelse return "";
    const class_name = std.mem.trim(u8, after_class[0..brace_idx], " \t");
    return class_name;
}

pub fn parseFile(allocator: Allocator, filename: []const u8) !ParseResult {
    const language = detectLanguage(filename);
    
    const cwd = std.fs.cwd();
    const file = try cwd.openFile(filename, .{});
    defer file.close();
    
    const content = try file.readToEndAlloc(allocator, 10 * 1024 * 1024);
    defer allocator.free(content);
    
    return switch (language) {
        .python => parsePython(allocator, content, filename),
        .typescript, .javascript => parseJavaScript(allocator, content, filename),
        .zig => {
            // Delegate to existing Zig parser
            const extract = @import("extract.zig");
            const result = try extract.extractZigFile(allocator, filename);
            // Convert to ParseResult format
            var parse_result = ParseResult.init(allocator);
            errdefer parse_result.deinit();
            
            for (result.nodes.items) |node| {
                try parse_result.nodes.append(allocator, Node{
                    .id = try allocator.dupe(u8, node.id),
                    .label = try allocator.dupe(u8, node.label),
                    .source_file = try allocator.dupe(u8, node.source_file),
                    .source_location = try allocator.dupe(u8, node.source_location),
                    .node_type = node.node_type,
                });
            }
            
            for (result.edges.items) |edge| {
                try parse_result.edges.append(allocator, Edge{
                    .source = edge.source,
                    .target = edge.target,
                    .relation = edge.relation,
                    .confidence = edge.confidence,
                });
            }
            
            result.deinit(allocator);
            return parse_result;
        },
        .unknown => error.UnknownLanguage,
    };
}
