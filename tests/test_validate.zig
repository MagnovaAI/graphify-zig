const std = @import("std");
const graph_module = @import("graph.zig");
const Graph = graph_module.Graph;
const Node = graph_module.Node;
const Edge = graph_module.Edge;
const Allocator = std.mem.Allocator;

test "Validate graph structure" {
    const allocator = std.testing.allocator;
    var graph = try Graph.init(allocator);
    defer graph.deinit(allocator);
    
    const node = Node{
        .id = "test",
        .label = "Test",
        .source_file = "test.zig",
        .source_location = "L1",
        .node_type = "function",
        .degree = 0,
    };
    
    try graph.addNode(allocator, node);
    
    // Validate node was added correctly
    const retrieved = graph.nodes.get("test");
    try std.testing.expect(retrieved != null);
    try std.testing.expectEqualStrings("Test", retrieved.?.label);
}

test "Validate edge references" {
    const allocator = std.testing.allocator;
    var graph = try Graph.init(allocator);
    defer graph.deinit(allocator);
    
    const node1 = Node{
        .id = "source",
        .label = "Source",
        .source_file = "test.zig",
        .source_location = "L1",
        .node_type = "function",
        .degree = 0,
    };
    
    const node2 = Node{
        .id = "target",
        .label = "Target",
        .source_file = "test.zig",
        .source_location = "L2",
        .node_type = "function",
        .degree = 0,
    };
    
    try graph.addNode(allocator, node1);
    try graph.addNode(allocator, node2);
    
    const edge = Edge{
        .source = "source",
        .target = "target",
        .relation = "calls",
        .confidence = "EXTRACTED",
    };
    
    try graph.addEdge(allocator, edge);
    
    // Validate edge was added
    try std.testing.expectEqual(@as(usize, 1), graph.edges.items.len);
    try std.testing.expectEqualStrings("source", graph.edges.items[0].source);
}

test "Validate node uniqueness" {
    const allocator = std.testing.allocator;
    var graph = try Graph.init(allocator);
    defer graph.deinit(allocator);
    
    const node1 = Node{
        .id = "duplicate",
        .label = "First",
        .source_file = "test.zig",
        .source_location = "L1",
        .node_type = "function",
        .degree = 0,
    };
    
    const node2 = Node{
        .id = "duplicate",
        .label = "Second",
        .source_file = "test.zig",
        .source_location = "L2",
        .node_type = "function",
        .degree = 0,
    };
    
    try graph.addNode(allocator, node1);
    try graph.addNode(allocator, node2);
    
    // Second add should overwrite first
    const retrieved = graph.nodes.get("duplicate");
    try std.testing.expectEqualStrings("Second", retrieved.?.label);
}
