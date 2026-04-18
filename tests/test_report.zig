const std = @import("std");
const report_module = @import("report.zig");
const graph_module = @import("graph.zig");
const Graph = graph_module.Graph;
const Node = graph_module.Node;
const Edge = graph_module.Edge;
const analyze_module = @import("analyze.zig");
const analyze = analyze_module.analyze;
const Allocator = std.mem.Allocator;

test "Report initialization" {
    const allocator = std.testing.allocator;
    var report = report_module.Report.init(allocator, "Test Report");
    defer report.deinit();
    
    try std.testing.expectEqualStrings("Test Report", report.title);
    try std.testing.expectEqual(@as(usize, 0), report.content.items.len);
}

test "Report appendLine adds content" {
    const allocator = std.testing.allocator;
    var report = report_module.Report.init(allocator, "Test");
    defer report.deinit();
    
    try report.appendLine("Test line");
    
    try std.testing.expectEqual(@as(usize, 10), report.content.items.len); // "Test line\n"
}

test "generateReport creates markdown content" {
    const allocator = std.testing.allocator;
    var graph = try Graph.init(allocator);
    defer graph.deinit(allocator);
    
    const node = Node{
        .id = "test",
        .label = "Test",
        .source_file = "test.zig",
        .source_location = "L1",
        .node_type = "function",
        .degree = 1,
    };
    
    try graph.addNode(allocator, node);
    try graph.addEdge(allocator, Edge{ .source = "test", .target = "other", .relation = "calls", .confidence = "EXTRACTED" });
    
    var analysis = try analyze(allocator, &graph);
    defer analysis.deinit(allocator);
    
    const report = try report_module.generateReport(allocator, &graph, &analysis);
    defer report.deinit();
    
    try std.testing.expect(report.content.items.len > 0);
    try std.testing.expect(std.mem.indexOf(u8, report.content.items, "Graph Analysis Report") != null);
}

test "generateReport includes graph statistics" {
    const allocator = std.testing.allocator;
    var graph = try Graph.init(allocator);
    defer graph.deinit(allocator);
    
    const node = Node{
        .id = "test",
        .label = "Test",
        .source_file = "test.zig",
        .source_location = "L1",
        .node_type = "function",
        .degree = 1,
    };
    
    try graph.addNode(allocator, node);
    try graph.addEdge(allocator, Edge{ .source = "test", .target = "other", .relation = "calls", .confidence = "EXTRACTED" });
    
    var analysis = try analyze(allocator, &graph);
    defer analysis.deinit(allocator);
    
    const report = try report_module.generateReport(allocator, &graph, &analysis);
    defer report.deinit();
    
    try std.testing.expect(std.mem.indexOf(u8, report.content.items, "Total Nodes") != null);
    try std.testing.expect(std.mem.indexOf(u8, report.content.items, "Total Edges") != null);
}
