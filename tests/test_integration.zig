const std = @import("std");
const graph_module = @import("graph.zig");
const Graph = graph_module.Graph;
const Node = graph_module.Node;
const Edge = graph_module.Edge;
const extract_module = @import("extract.zig");
const extract = extract_module.extractZigFile;
const build_graph = @import("build.zig").build_graph;
const analyze_module = @import("analyze.zig");
const analyze = analyze_module.analyze;
const Allocator = std.mem.Allocator;

test "Full pipeline: extract -> build -> analyze" {
    const allocator = std.testing.allocator;
    
    // Extract
    var result = try extract(allocator, "src/main.zig");
    defer result.deinit(allocator);
    
    // Build
    var graph = try build_graph(allocator, &.{result});
    defer graph.deinit(allocator);
    
    // Analyze
    var analysis = try analyze(allocator, &graph);
    defer analysis.deinit(allocator);
    
    // Verify pipeline worked
    try std.testing.expect(graph.nodes.count() > 0);
}

test "Multi-file integration" {
    const allocator = std.testing.allocator;
    
    var result1 = try extract(allocator, "src/graph.zig");
    defer result1.deinit(allocator);
    
    var result2 = try extract(allocator, "src/extract.zig");
    defer result2.deinit(allocator);
    
    var graph = try build_graph(allocator, &.{ result1, result2 });
    defer graph.deinit(allocator);
    
    var analysis = try analyze(allocator, &graph);
    defer analysis.deinit(allocator);
    
    try std.testing.expect(graph.nodes.count() > 0);
    try std.testing.expect(graph.nodes.count() >= result1.nodes.items.len + result2.nodes.items.len);
}

test "Error propagation through pipeline" {
    const allocator = std.testing.allocator;
    
    // Try to extract non-existent file
    const result = extract(allocator, "non_existent.zig") catch |err| {
        try std.testing.expect(err == error.FileNotFound);
        return;
    };
    
    defer result.deinit(allocator);
    try std.testing.expect(false, "Should have failed");
}
