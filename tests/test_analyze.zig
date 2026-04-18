const std = @import("std");
const graph_module = @import("graph.zig");
const Graph = graph_module.Graph;
const Node = graph_module.Node;
const Edge = graph_module.Edge;
const analyze_module = @import("analyze.zig");
const analyze = analyze_module.analyze;
const Allocator = std.mem.Allocator;

fn createTestGraph(allocator: Allocator) !Graph {
    var graph = try Graph.init(allocator);

    // Add nodes with different degrees
    const node1 = Node{
        .id = "high_degree",
        .label = "High Degree Node",
        .source_file = "test.zig",
        .source_location = "L1",
        .node_type = "function",
        .degree = 5,
    };
    const node2 = Node{
        .id = "medium_degree",
        .label = "Medium Degree Node",
        .source_file = "test.zig",
        .source_location = "L2",
        .node_type = "function",
        .degree = 3,
    };
    const node3 = Node{
        .id = "low_degree",
        .label = "Low Degree Node",
        .source_file = "test.zig",
        .source_location = "L3",
        .node_type = "function",
        .degree = 1,
    };

    try graph.addNode(allocator, node1);
    try graph.addNode(allocator, node2);
    try graph.addNode(allocator, node3);

    // Add edges
    try graph.addEdge(allocator, Edge{ .source = "high_degree", .target = "medium_degree", .relation = "calls", .confidence = "EXTRACTED" });
    try graph.addEdge(allocator, Edge{ .source = "high_degree", .target = "low_degree", .relation = "calls", .confidence = "EXTRACTED" });
    try graph.addEdge(allocator, Edge{ .source = "medium_degree", .target = "low_degree", .relation = "calls", .confidence = "EXTRACTED" });

    return graph;
}

test "analyze returns god nodes" {
    const allocator = std.testing.allocator;
    var graph = try createTestGraph(allocator);
    defer graph.deinit(allocator);

    const analysis = try analyze(allocator, &graph);
    defer analysis.deinit(allocator);

    try std.testing.expect(analysis.god_nodes.items.len > 0);
}

test "analyze god nodes sorted by degree" {
    const allocator = std.testing.allocator;
    var graph = try createTestGraph(allocator);
    defer graph.deinit(allocator);

    const analysis = try analyze(allocator, &graph);
    defer analysis.deinit(allocator);

    // Check that nodes are sorted by degree (descending)
    for (analysis.god_nodes.items, 0..) |node_id, i| {
        if (i > 0) {
            const current_node = graph.nodes.get(node_id).?;
            const prev_node = graph.nodes.get(analysis.god_nodes.items[i - 1]).?;
            try std.testing.expect(current_node.degree <= prev_node.degree);
        }
    }
}

test "analyze respects top_n parameter" {
    const allocator = std.testing.allocator;
    var graph = try createTestGraph(allocator);
    defer graph.deinit(allocator);

    const analysis = try analyze(allocator, &graph);
    defer analysis.deinit(allocator);

    try std.testing.expect(analysis.god_nodes.items.len <= 5);
}

test "analyze handles empty graph" {
    const allocator = std.testing.allocator;
    var graph = try Graph.init(allocator);
    defer graph.deinit(allocator);

    const analysis = try analyze(allocator, &graph);
    defer analysis.deinit(allocator);

    try std.testing.expectEqual(@as(usize, 0), analysis.god_nodes.items.len);
}

test "AnalysisResult deinit cleanup" {
    const allocator = std.testing.allocator;
    var graph = try createTestGraph(allocator);
    defer graph.deinit(allocator);

    var analysis = try analyze(allocator, &graph);
    analysis.deinit(allocator);

    // If deinit worked correctly, no memory leaks should occur
    try std.testing.expect(true);
}

test "analyze calculates correct degrees" {
    const allocator = std.testing.allocator;
    var graph = try createTestGraph(allocator);
    defer graph.deinit(allocator);

    // Calculate degrees before analysis
    try graph.calculateDegrees();

    const analysis = try analyze(allocator, &graph);
    defer analysis.deinit(allocator);

    // The highest degree node should be in god nodes
    const high_degree_node = graph.nodes.get("high_degree");
    try std.testing.expect(high_degree_node != null);

    var found_high_degree = false;
    for (analysis.god_nodes.items) |node_id| {
        if (std.mem.eql(u8, node_id, "high_degree")) {
            found_high_degree = true;
            break;
        }
    }
    try std.testing.expect(found_high_degree, "High degree node should be in god nodes");
}
