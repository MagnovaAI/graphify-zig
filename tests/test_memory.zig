const std = @import("std");
const graph_module = @import("graph.zig");
const Graph = graph_module.Graph;
const Node = graph_module.Node;
const Edge = graph_module.Edge;
const Allocator = std.mem.Allocator;

test "Large graph memory allocation" {
    const allocator = std.testing.allocator;
    var graph = try Graph.init(allocator);
    defer graph.deinit(allocator);
    
    // Add many nodes to test memory handling
    var i: usize = 0;
    while (i < 1000) : (i += 1) {
        const node_id = try std.fmt.allocPrint(allocator, "node_{d}", .{i});
        defer allocator.free(node_id);
        
        const node = Node{
            .id = node_id,
            .label = node_id,
            .source_file = "test.zig",
            .source_location = "L1",
            .node_type = "function",
            .degree = 0,
        };
        
        try graph.addNode(allocator, node);
    }
    
    try std.testing.expectEqual(@as(usize, 1000), graph.nodes.count());
}

test "Edge list memory growth" {
    const allocator = std.testing.allocator;
    var graph = try Graph.init(allocator);
    defer graph.deinit(allocator);
    
    const node = Node{
        .id = "source",
        .label = "Source",
        .source_file = "test.zig",
        .source_location = "L1",
        .node_type = "function",
        .degree = 0,
    };
    
    try graph.addNode(allocator, node);
    
    // Add many edges
    var i: usize = 0;
    while (i < 500) : (i += 1) {
        const target_id = try std.fmt.allocPrint(allocator, "target_{d}", .{i});
        defer allocator.free(target_id);
        
        const edge = Edge{
            .source = "source",
            .target = target_id,
            .relation = "calls",
            .confidence = "EXTRACTED",
        };
        
        try graph.addEdge(allocator, edge);
    }
    
    try std.testing.expectEqual(@as(usize, 500), graph.edges.items.len);
}

test "String allocation cleanup" {
    const allocator = std.testing.allocator;
    
    const str1 = try allocator.dupe(u8, "test_string_1");
    defer allocator.free(str1);
    
    const str2 = try allocator.dupe(u8, "test_string_2");
    defer allocator.free(str2);
    
    try std.testing.expectEqualStrings("test_string_1", str1);
    try std.testing.expectEqualStrings("test_string_2", str2);
}
