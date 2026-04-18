const std = @import("std");
const Allocator = std.mem.Allocator;
const Graph = @import("graph.zig").Graph;

pub const Cluster = struct {
    id: []const u8,
    nodes: std.ArrayList([]const u8),
    allocator: Allocator,

    pub fn init(allocator: Allocator, id: []const u8) Cluster {
        return Cluster{
            .id = id,
            .nodes = .empty,
            .allocator = allocator,
        };
    }

    pub fn deinit(self: *Cluster) void {
        self.nodes.deinit(self.allocator);
    }
};

pub const ClusteringResult = struct {
    clusters: std.ArrayList(Cluster),
    allocator: Allocator,

    pub fn init(allocator: Allocator) ClusteringResult {
        return ClusteringResult{
            .clusters = .empty,
            .allocator = allocator,
        };
    }

    pub fn deinit(self: *ClusteringResult) void {
        for (self.clusters.items) |*cluster| {
            cluster.deinit();
        }
        self.clusters.deinit(self.allocator);
    }
};

/// Simple clustering based on connected components
pub fn clusterByComponents(allocator: Allocator, graph: *const Graph) !ClusteringResult {
    var result = ClusteringResult.init(allocator);
    errdefer result.deinit();
    
    var visited = std.StringHashMap(void).init(allocator);
    defer visited.deinit();
    
    var node_iter = graph.nodes.iterator();
    while (node_iter.next()) |entry| {
        const node_id = entry.key_ptr.*;
        
        if (visited.get(node_id) == null) {
            const cluster_obj = Cluster.init(allocator, try std.fmt.allocPrint(allocator, "cluster_{d}", .{result.clusters.items.len}));
            try result.clusters.append(allocator, cluster_obj);
            
            const cluster_idx = result.clusters.items.len - 1;
            try visitNode(allocator, graph, node_id, &visited, &result.clusters, cluster_idx);
        }
    }
    
    return result;
}

fn visitNode(allocator: Allocator, graph: *const Graph, start_node_id: []const u8, visited: *std.StringHashMap(void), clusters: *std.ArrayList(Cluster), cluster_idx: usize) !void {
    var stack: std.ArrayList([]const u8) = .empty;
    defer stack.deinit(allocator);

    try stack.append(allocator, start_node_id);

    while (stack.items.len > 0) {
        const node_id = stack.items[stack.items.len - 1];
        stack.items.len -= 1;

        if (visited.contains(node_id)) continue;

        try visited.put(node_id, {});
        try clusters.items[cluster_idx].nodes.append(allocator, try allocator.dupe(u8, node_id));

        // Visit connected nodes
        for (graph.edges.items) |edge| {
            if (std.mem.eql(u8, edge.source, node_id)) {
                try stack.append(allocator, edge.target);
            } else if (std.mem.eql(u8, edge.target, node_id)) {
                try stack.append(allocator, edge.source);
            }
        }
    }
}
