const std = @import("std");
const graph_module = @import("graph");
const Graph = graph_module.Graph;
const Node = graph_module.Node;
const Edge = graph_module.Edge;
const Allocator = std.mem.Allocator;

test "Graph initialization" {
    const allocator = std.testing.allocator;
    var graph = Graph.init(allocator);
    defer graph.deinit(allocator);

    try std.testing.expectEqual(@as(usize, 0), graph.nodes.count());
    try std.testing.expectEqual(@as(usize, 0), graph.edges.items.len);
}

test "Add node to graph" {
    const allocator = std.testing.allocator;
    var graph = Graph.init(allocator);
    defer graph.deinit(allocator);

    const node = Node{
        .id = "test_node",
        .label = "Test Node",
        .source_file = "test.zig",
        .source_location = "L1",
        .node_type = "function",
        .degree = 0,
    };

    try graph.addNode(allocator, node);
    try std.testing.expectEqual(@as(usize, 1), graph.nodes.count());

    const retrieved = graph.nodes.get("test_node");
    try std.testing.expect(retrieved != null);
    try std.testing.expectEqualStrings("Test Node", retrieved.?.label);
}

test "Add edge to graph" {
    const allocator = std.testing.allocator;
    var graph = Graph.init(allocator);
    defer graph.deinit(allocator);

    // Add source and target nodes
    const source_node = Node{
        .id = "source",
        .label = "Source",
        .source_file = "test.zig",
        .source_location = "L1",
        .node_type = "function",
        .degree = 0,
    };
    const target_node = Node{
        .id = "target",
        .label = "Target",
        .source_file = "test.zig",
        .source_location = "L2",
        .node_type = "function",
        .degree = 0,
    };

    try graph.addNode(allocator, source_node);
    try graph.addNode(allocator, target_node);

    const edge = Edge{
        .source = "source",
        .target = "target",
        .relation = "calls",
        .confidence = "EXTRACTED",
    };

    try graph.addEdge(allocator, edge);
    try std.testing.expectEqual(@as(usize, 1), graph.edges.items.len);
}

test "Calculate degrees" {
    const allocator = std.testing.allocator;
    var graph = Graph.init(allocator);
    defer graph.deinit(allocator);

    // Add nodes
    const node1 = Node{
        .id = "node1",
        .label = "Node 1",
        .source_file = "test.zig",
        .source_location = "L1",
        .node_type = "function",
        .degree = 0,
    };
    const node2 = Node{
        .id = "node2",
        .label = "Node 2",
        .source_file = "test.zig",
        .source_location = "L2",
        .node_type = "function",
        .degree = 0,
    };
    const node3 = Node{
        .id = "node3",
        .label = "Node 3",
        .source_file = "test.zig",
        .source_location = "L3",
        .node_type = "function",
        .degree = 0,
    };

    try graph.addNode(allocator, node1);
    try graph.addNode(allocator, node2);
    try graph.addNode(allocator, node3);

    // Add edges: node1 -> node2, node1 -> node3
    try graph.addEdge(allocator, Edge{ .source = "node1", .target = "node2", .relation = "calls", .confidence = "EXTRACTED" });
    try graph.addEdge(allocator, Edge{ .source = "node1", .target = "node3", .relation = "calls", .confidence = "EXTRACTED" });

    graph.calculateDegrees();

    const retrieved1 = graph.nodes.get("node1");
    try std.testing.expectEqual(@as(usize, 2), retrieved1.?.degree);

    const retrieved2 = graph.nodes.get("node2");
    try std.testing.expectEqual(@as(usize, 1), retrieved2.?.degree);
}

test "Graph deinit cleanup" {
    const allocator = std.testing.allocator;
    var graph = Graph.init(allocator);

    const node = Node{
        .id = "test_node",
        .label = "Test Node",
        .source_file = "test.zig",
        .source_location = "L1",
        .node_type = "function",
        .degree = 0,
    };

    try graph.addNode(allocator, node);
    // Edge to non-existent node - intentional to test deinit handles orphaned edges
    try graph.addEdge(allocator, Edge{ .source = "test_node", .target = "other", .relation = "calls", .confidence = "EXTRACTED" });

    graph.deinit(allocator);
    // Memory leak detection is automatic via std.testing.allocator
}
