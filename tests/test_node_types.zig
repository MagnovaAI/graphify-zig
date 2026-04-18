const std = @import("std");
const graph_module = @import("graph.zig");
const Node = graph_module.Node;
const Allocator = std.mem.Allocator;

test "Node type function" {
    const node = Node{
        .id = "test_func",
        .label = "testFunction",
        .source_file = "test.zig",
        .source_location = "L1",
        .node_type = "function",
        .degree = 0,
    };
    
    try std.testing.expectEqualStrings("function", node.node_type);
}

test "Node type struct" {
    const node = Node{
        .id = "test_struct",
        .label = "TestStruct",
        .source_file = "test.zig",
        .source_location = "L1",
        .node_type = "struct",
        .degree = 0,
    };
    
    try std.testing.expectEqualStrings("struct", node.node_type);
}

test "Node type variable" {
    const node = Node{
        .id = "test_var",
        .label = "testVar",
        .source_file = "test.zig",
        .source_location = "L1",
        .node_type = "variable",
        .degree = 0,
    };
    
    try std.testing.expectEqualStrings("variable", node.node_type);
}

test "Node type constant" {
    const node = Node{
        .id = "test_const",
        .label = "TEST_CONST",
        .source_file = "test.zig",
        .source_location = "L1",
        .node_type = "constant",
        .degree = 0,
    };
    
    try std.testing.expectEqualStrings("constant", node.node_type);
}
