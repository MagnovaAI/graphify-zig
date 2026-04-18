const std = @import("std");
const graph_module = @import("graph.zig");
const Edge = graph_module.Edge;
const Allocator = std.mem.Allocator;

test "Edge confidence levels" {
    const edge1 = Edge{
        .source = "a",
        .target = "b",
        .relation = "calls",
        .confidence = "EXTRACTED",
    };
    
    const edge2 = Edge{
        .source = "a",
        .target = "c",
        .relation = "imports",
        .confidence = "INFERRED",
    };
    
    try std.testing.expectEqualStrings("EXTRACTED", edge1.confidence);
    try std.testing.expectEqualStrings("INFERRED", edge2.confidence);
}

test "Edge confidence comparison" {
    const edge1 = Edge{
        .source = "a",
        .target = "b",
        .relation = "calls",
        .confidence = "HIGH",
    };
    
    const edge2 = Edge{
        .source = "a",
        .target = "c",
        .relation = "imports",
        .confidence = "LOW",
    };
    
    try std.testing.expect(!std.mem.eql(u8, edge1.confidence, edge2.confidence));
}
