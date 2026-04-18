const std = @import("std");
const Allocator = std.mem.Allocator;
const ArrayList = std.ArrayList;
const Graph = @import("graph.zig").Graph;

pub const AnalysisResult = struct {
    god_nodes: std.ArrayList([]const u8),
    total_nodes: usize,
    total_edges: usize,

    pub fn init(allocator: Allocator) AnalysisResult {
        _ = allocator;
        return AnalysisResult{
            .god_nodes = std.ArrayList([]const u8).empty,
            .total_nodes = 0,
            .total_edges = 0,
        };
    }

    pub fn deinit(self: *AnalysisResult, allocator: Allocator) void {
        for (self.god_nodes.items) |node_id| {
            allocator.free(node_id);
        }
        self.god_nodes.deinit(allocator);
    }
};

const NodeDegreeEntry = struct {
    node_id: []const u8,
    degree: u32,
};

fn compareDegrees(context: void, a: NodeDegreeEntry, b: NodeDegreeEntry) bool {
    _ = context;
    return a.degree > b.degree; // Descending order
}

pub fn analyze(allocator: Allocator, graph: *const Graph) !AnalysisResult {
    var result = AnalysisResult.init(allocator);
    errdefer result.deinit(allocator);

    result.total_nodes = graph.nodes.count();
    result.total_edges = graph.edges.items.len;

    // Collect all nodes with their degrees
    var node_list = std.ArrayList(NodeDegreeEntry).empty;
    defer {
        for (node_list.items) |entry| {
            allocator.free(entry.node_id);
        }
        node_list.deinit(allocator);
    }

    var node_iter = graph.nodes.iterator();
    while (node_iter.next()) |entry| {
        const node_id_copy = try allocator.dupe(u8, entry.key_ptr.*);
        try node_list.append(allocator, NodeDegreeEntry{
            .node_id = node_id_copy,
            .degree = entry.value_ptr.degree,
        });
    }

    // Sort by degree (descending)
    std.sort.insertion(NodeDegreeEntry, node_list.items, {}, compareDegrees);

    // Take top 5 as god nodes
    const top_n = @min(5, node_list.items.len);
    for (node_list.items[0..top_n]) |entry| {
        try result.god_nodes.append(allocator, try allocator.dupe(u8, entry.node_id));
    }

    return result;
}
