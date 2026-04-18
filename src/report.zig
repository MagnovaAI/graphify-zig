const std = @import("std");
const Allocator = std.mem.Allocator;
const Graph = @import("graph.zig").Graph;
const AnalysisResult = @import("analyze.zig").AnalysisResult;

pub const Report = struct {
    title: []const u8,
    content: std.ArrayList(u8),
    allocator: Allocator,

    pub fn init(allocator: Allocator, title: []const u8) Report {
        return Report{
            .title = title,
            .content = .empty,
            .allocator = allocator,
        };
    }

    pub fn deinit(self: *Report) void {
        self.content.deinit(self.allocator);
    }

    pub fn appendLine(self: *Report, line: []const u8) !void {
        try self.content.appendSlice(self.allocator, line);
        try self.content.append(self.allocator, '\n');
    }
};

pub fn generateReport(allocator: Allocator, graph: *const Graph, analysis: *const AnalysisResult) !Report {
    var report = Report.init(allocator, "Graph Analysis Report");
    errdefer report.deinit();
    
    try report.appendLine("# Graph Analysis Report");
    try report.appendLine("");
    
    // Graph statistics
    try report.appendLine("## Graph Statistics");
    const total_nodes_str = try std.fmt.allocPrint(allocator, "- Total Nodes: {d}", .{graph.nodes.count()});
    defer allocator.free(total_nodes_str);
    try report.appendLine(total_nodes_str);
    const total_edges_str = try std.fmt.allocPrint(allocator, "- Total Edges: {d}", .{graph.edges.items.len});
    defer allocator.free(total_edges_str);
    try report.appendLine(total_edges_str);
    try report.appendLine("");
    
    // God nodes
    try report.appendLine("## God Nodes (Top 5)");
    for (analysis.god_nodes.items, 0..) |node_id, i| {
        if (i >= 5) break;
        if (graph.nodes.get(node_id)) |node| {
            try report.appendLine(try std.fmt.allocPrint(allocator, "{d}. {s} (degree: {d})", .{i + 1, node.label, node.degree}));
        }
    }
    try report.appendLine("");
    
    // Node type distribution
    try report.appendLine("## Node Type Distribution");
    var type_counts = std.StringHashMap(usize).init(allocator);
    defer type_counts.deinit();
    
    var node_iter = graph.nodes.iterator();
    while (node_iter.next()) |entry| {
        const node = entry.value_ptr.*;
        const count = type_counts.get(node.node_type) orelse 0;
        try type_counts.put(node.node_type, count + 1);
    }
    
    var type_iter = type_counts.iterator();
    while (type_iter.next()) |entry| {
        try report.appendLine(try std.fmt.allocPrint(allocator, "- {s}: {d}", .{entry.key_ptr.*, entry.value_ptr.*}));
    }
    
    return report;
}
