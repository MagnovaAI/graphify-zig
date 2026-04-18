const std = @import("std");
const Allocator = std.mem.Allocator;
const StringHashMap = std.StringHashMap;
const ArrayList = std.ArrayList;

pub const Node = struct {
    id: []const u8,
    label: []const u8,
    source_file: []const u8,
    source_location: []const u8,
    node_type: []const u8,
    degree: u32 = 0,

    pub fn deinit(self: *Node, allocator: Allocator) void {
        allocator.free(self.id);
        allocator.free(self.label);
        allocator.free(self.source_file);
        allocator.free(self.source_location);
        allocator.free(self.node_type);
    }
};

pub const Edge = struct {
    source: []const u8,
    target: []const u8,
    relation: []const u8,
    confidence: []const u8,

    pub fn deinit(self: *Edge, allocator: Allocator) void {
        allocator.free(self.source);
        allocator.free(self.target);
        allocator.free(self.relation);
        allocator.free(self.confidence);
    }
};

pub const Graph = struct {
    nodes: StringHashMap(Node),
    edges: ArrayList(Edge),

    pub fn init(allocator: Allocator) Graph {
        return Graph{
            .nodes = StringHashMap(Node).init(allocator),
            .edges = ArrayList(Edge).empty,
        };
    }

    pub fn deinit(self: *Graph, allocator: Allocator) void {
        // Node map keys are shared with node.id; free once via node.deinit.
        var node_iter = self.nodes.iterator();
        while (node_iter.next()) |entry| {
            entry.value_ptr.deinit(allocator);
        }
        self.nodes.deinit();

        for (self.edges.items) |*edge| {
            edge.deinit(allocator);
        }
        self.edges.deinit(allocator);
    }

    pub fn addNode(self: *Graph, allocator: Allocator, node: Node) !void {
        // Check if node already exists to avoid duplicates
        if (self.nodes.get(node.id)) |_| {
            return; // Node already exists, skip
        }

        const id_copy = try allocator.dupe(u8, node.id);
        errdefer allocator.free(id_copy);

        const label_copy = try allocator.dupe(u8, node.label);
        errdefer allocator.free(label_copy);
        const sf_copy = try allocator.dupe(u8, node.source_file);
        errdefer allocator.free(sf_copy);
        const sl_copy = try allocator.dupe(u8, node.source_location);
        errdefer allocator.free(sl_copy);
        const nt_copy = try allocator.dupe(u8, node.node_type);
        errdefer allocator.free(nt_copy);

        const node_copy = Node{
            .id = id_copy,
            .label = label_copy,
            .source_file = sf_copy,
            .source_location = sl_copy,
            .node_type = nt_copy,
            .degree = node.degree,
        };

        try self.nodes.put(id_copy, node_copy);
    }

    pub fn addEdge(self: *Graph, allocator: Allocator, edge: Edge) !void {
        const src_copy = try allocator.dupe(u8, edge.source);
        errdefer allocator.free(src_copy);
        const tgt_copy = try allocator.dupe(u8, edge.target);
        errdefer allocator.free(tgt_copy);
        const rel_copy = try allocator.dupe(u8, edge.relation);
        errdefer allocator.free(rel_copy);
        const conf_copy = try allocator.dupe(u8, edge.confidence);
        errdefer allocator.free(conf_copy);

        const edge_copy = Edge{
            .source = src_copy,
            .target = tgt_copy,
            .relation = rel_copy,
            .confidence = conf_copy,
        };

        try self.edges.append(allocator, edge_copy);

        if (self.nodes.getPtr(edge.source)) |node| {
            node.degree += 1;
        }
        if (self.nodes.getPtr(edge.target)) |node| {
            node.degree += 1;
        }
    }

    pub fn calculateDegrees(self: *Graph) void {
        var node_iter = self.nodes.iterator();
        while (node_iter.next()) |entry| {
            entry.value_ptr.degree = 0;
        }

        for (self.edges.items) |edge| {
            if (self.nodes.getPtr(edge.source)) |node| {
                node.degree += 1;
            }
            if (self.nodes.getPtr(edge.target)) |node| {
                node.degree += 1;
            }
        }
    }
};

test "Graph basic operations" {
    const testing = std.testing;
    const allocator = testing.allocator;

    var graph = Graph.init(allocator);
    defer graph.deinit(allocator);

    const node1 = Node{
        .id = "test_func",
        .label = "test_func",
        .source_file = "test.zig",
        .source_location = "L1",
        .node_type = "function",
    };

    try graph.addNode(allocator, node1);

    const edge1 = Edge{
        .source = "test_func",
        .target = "other_func",
        .relation = "calls",
        .confidence = "EXTRACTED",
    };

    try graph.addEdge(allocator, edge1);

    try testing.expectEqual(@as(usize, 1), graph.nodes.count());
    try testing.expectEqual(@as(usize, 1), graph.edges.items.len);
}
