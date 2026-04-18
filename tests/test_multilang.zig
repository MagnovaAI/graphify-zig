const std = @import("std");
const multilang = @import("multilang.zig");
const Allocator = std.mem.Allocator;

test "detectLanguage identifies Zig files" {
    const lang = multilang.detectLanguage("test.zig");
    try std.testing.expectEqual(multilang.Language.zig, lang);
}

test "detectLanguage identifies Python files" {
    const lang = multilang.detectLanguage("test.py");
    try std.testing.expectEqual(multilang.Language.python, lang);
}

test "detectLanguage identifies TypeScript files" {
    const lang = multilang.detectLanguage("test.ts");
    try std.testing.expectEqual(multilang.Language.typescript, lang);
}

test "detectLanguage identifies JavaScript files" {
    const lang = multilang.detectLanguage("test.js");
    try std.testing.expectEqual(multilang.Language.javascript, lang);
}

test "detectLanguage handles unknown extensions" {
    const lang = multilang.detectLanguage("test.unknown");
    try std.testing.expectEqual(multilang.Language.unknown, lang);
}

test "parsePython extracts function definitions" {
    const allocator = std.testing.allocator;
    const python_code = 
        \\def my_function():
        \\    pass
        \\
        \\def another_function():
        \\    return 42
    ;
    
    const result = try multilang.parsePython(allocator, python_code, "test.py");
    defer result.deinit();
    
    try std.testing.expect(result.nodes.items.len >= 2);
}

test "parsePython extracts class definitions" {
    const allocator = std.testing.allocator;
    const python_code = 
        \\class MyClass:
        \\    def method(self):
        \\        pass
    ;
    
    const result = try multilang.parsePython(allocator, python_code, "test.py");
    defer result.deinit();
    
    var found_class = false;
    for (result.nodes.items) |node| {
        if (std.mem.eql(u8, node.node_type, "class")) {
            found_class = true;
            break;
        }
    }
    try std.testing.expect(found_class);
}

test "parseJavaScript extracts function definitions" {
    const allocator = std.testing.allocator;
    const js_code = 
        \\function myFunction() {
        \\    return 42;
        \\}
        \\
        \\const arrowFunc = () => {
        \\    return 24;
        \\};
    ;
    
    const result = try multilang.parseJavaScript(allocator, js_code, "test.js");
    defer result.deinit();
    
    try std.testing.expect(result.nodes.items.len >= 1);
}

test "ParseResult initialization" {
    const allocator = std.testing.allocator;
    var result = multilang.ParseResult.init(allocator);
    defer result.deinit();
    
    try std.testing.expectEqual(@as(usize, 0), result.nodes.items.len);
    try std.testing.expectEqual(@as(usize, 0), result.edges.items.len);
}
