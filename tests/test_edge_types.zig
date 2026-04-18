const std = @import("std");
const graph_module = @import("graph.zig");
const Edge = graph_module.Edge;
const Allocator = std.mem.Allocator;

test "Edge type calls" {
    const edge = Edge{
        .source = "caller",
        .target = "callee",
        .relation = "calls",
        .confidence = "EXTRACTED",
    };
    
    try std.testing.expectEqualStrings("calls", edge.relation);
}

test "Edge type imports" {
    const edge = Edge{
        .source = "module",
        .target = "dependency",
        .relation = "imports",
        .confidence = "EXTRACTED",
    };
    
    try std.testing.expectEqualStrings("imports", edge.relation);
}

test "Edge type contains" {
    const edge = Edge{
        .source = "parent",
        .target = "child",
        .relation = "contains",
        .confidence = "EXTRACTED",
    };
    
    try std.testing.expectEqualStrings("contains", edge.relation);
}

test "Edge type inherits" {
    const edge = Edge{
        .source = "child",
        .target = "parent",
        .relation = "inherits",
        .confidence = "EXTRACTED",
    };
    
    try std.testing.expectEqualStrings("inherits", edge.relation);
}

test "Edge type method" {
    const edge = Edge{
        .source = "class",
        .target = "method",
        .relation = "method",
        .confidence = "EXTRACTED",
    };
    
    try std.testing.expectEqualStrings("method", edge.relation);
}
