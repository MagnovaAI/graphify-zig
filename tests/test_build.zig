const std = @import("std");
const graph_module = @import("graph.zig");
const Graph = graph_module.Graph;
const Node = graph_module.Node;
const Edge = graph_module.Edge;
const extract_module = @import("extract.zig");
const extract = extract_module.extractZigFile;
const build_graph = @import("build.zig").build_graph;
const Allocator = std.mem.Allocator;

test "build_graph from empty extractions" {
    const allocator = std.testing.allocator;
    const extractions = extract_module.ExtractionResult{};
    
    var graph = try build_graph(allocator, &.{extractions});
    defer graph.deinit(allocator);
    
    try std.testing.expectEqual(@as(usize, 0), graph.nodes.count());
}

test "build_graph from single extraction" {
    const allocator = std.testing.allocator;
    var result = try extract(allocator, "src/main.zig");
    defer result.deinit(allocator);
    
    var graph = try build_graph(allocator, &.{result});
    defer graph.deinit(allocator);
    
    try std.testing.expect(graph.nodes.count() > 0);
}

test "build_graph preserves node metadata" {
    const allocator = std.testing.allocator;
    var result = try extract(allocator, "src/graph.zig");
    defer result.deinit(allocator);
    
    var graph = try build_graph(allocator, &.{result});
    defer graph.deinit(allocator);
    
    if (graph.nodes.count() > 0) {
        var iter = graph.nodes.iterator();
        const entry = iter.next().?;
        const node = entry.value_ptr.*;
        try std.testing.expect(node.source_file.len > 0);
    }
}

test "build_graph handles multiple extractions" {
    const allocator = std.testing.allocator;
    var result1 = try extract(allocator, "src/main.zig");
    defer result1.deinit(allocator);
    
    var result2 = try extract(allocator, "src/graph.zig");
    defer result2.deinit(allocator);
    
    var graph = try build_graph(allocator, &.{ result1, result2 });
    defer graph.deinit(allocator);
    
    try std.testing.expect(graph.nodes.count() > 0);
}
