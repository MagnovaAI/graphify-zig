const std = @import("std");
const cluster_module = @import("cluster.zig");
const graph_module = @import("graph.zig");
const Graph = graph_module.Graph;
const Node = graph_module.Node;
const Edge = graph_module.Edge;
const Allocator = std.mem.Allocator;

test "Cluster initialization" {
    const allocator = std.testing.allocator;
    var cluster = cluster_module.Cluster.init(allocator, "test_cluster");
    defer cluster.deinit();
    
    try std.testing.expectEqual(@as(usize, 0), cluster.nodes.items.len);
    try std.testing.expectEqualStrings("test_cluster", cluster.id);
}

test "ClusteringResult initialization" {
    const allocator = std.testing.allocator;
    var result = cluster_module.ClusteringResult.init(allocator);
    defer result.deinit();
    
    try std.testing.expectEqual(@as(usize, 0), result.clusters.items.len);
}

test "clusterByComponents creates single cluster for connected graph" {
    const allocator = std.testing.allocator;
    var graph = try Graph.init(allocator);
    defer graph.deinit(allocator);
    
    // Add connected nodes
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
    
    try graph.addNode(allocator, node1);
    try graph.addNode(allocator, node2);
    try graph.addEdge(allocator, Edge{ .source = "node1", .target = "node2", .relation = "calls", .confidence = "EXTRACTED" });
    
    const clustering = try cluster_module.clusterByComponents(allocator, &graph);
    defer clustering.deinit();
    
    try std.testing.expectEqual(@as(usize, 1), clustering.clusters.items.len);
}

test "clusterByComponents handles disconnected components" {
    const allocator = std.testing.allocator;
    var graph = try Graph.init(allocator);
    defer graph.deinit(allocator);
    
    // Add disconnected nodes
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
    
    try graph.addNode(allocator, node1);
    try graph.addNode(allocator, node2);
    
    const clustering = try cluster_module.clusterByComponents(allocator, &graph);
    defer clustering.deinit();
    
    try std.testing.expectEqual(@as(usize, 2), clustering.clusters.items.len);
}

test "Cluster deinit cleanup" {
    const allocator = std.testing.allocator;
    var cluster = cluster_module.Cluster.init(allocator, "test");
    cluster.deinit();
    
    try std.testing.expect(true);
}

test "ClusteringResult deinit cleanup" {
    const allocator = std.testing.allocator;
    var result = cluster_module.ClusteringResult.init(allocator);
    result.deinit();
    
    try std.testing.expect(true);
}
