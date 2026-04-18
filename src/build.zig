const std = @import("std");
const Allocator = std.mem.Allocator;
const Graph = @import("graph.zig").Graph;
const ExtractionResult = @import("extract.zig").ExtractionResult;

pub fn build_graph(allocator: Allocator, extractions: []const ExtractionResult) !Graph {
    var graph = Graph.init(allocator);
    errdefer graph.deinit(allocator);

    for (extractions) |extraction| {
        for (extraction.nodes.items) |node| {
            try graph.addNode(allocator, node);
        }

        for (extraction.edges.items) |edge| {
            try graph.addEdge(allocator, edge);
        }
    }

    graph.calculateDegrees();
    return graph;
}
