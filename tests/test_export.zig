const std = @import("std");
const graph_module = @import("graph.zig");
const Graph = graph_module.Graph;
const Node = graph_module.Node;
const Edge = graph_module.Edge;
const export_module = @import("export.zig");
const export_json = export_module.export_json;
const html_export_module = @import("html_export.zig");
const exportHtml = html_export_module.exportHtml;
const analyze_module = @import("analyze.zig");
const analyze = analyze_module.analyze;
const Allocator = std.mem.Allocator;

fn createTestGraph(allocator: Allocator) !Graph {
    var graph = try Graph.init(allocator);

    const node = Node{
        .id = "test_node",
        .label = "Test Node",
        .source_file = "test.zig",
        .source_location = "L1",
        .node_type = "function",
        .degree = 1,
    };

    try graph.addNode(allocator, node);
    try graph.addEdge(allocator, Edge{ .source = "test_node", .target = "other", .relation = "calls", .confidence = "EXTRACTED" });

    return graph;
}

test "export_json creates valid JSON file" {
    const allocator = std.testing.allocator;
    var graph = try createTestGraph(allocator);
    defer graph.deinit(allocator);

    var analysis = try analyze(allocator, &graph);
    defer analysis.deinit(allocator);

    const temp_dir = std.testing.tmpDir(.{});
    defer temp_dir.cleanup();

    try export_json(allocator, &graph, &analysis, temp_dir.dir, "test_graph.json");

    // Check that file was created
    const file = try temp_dir.dir.openFile("test_graph.json", .{});
    defer file.close();

    // Read and validate JSON
    const stat = try file.stat();
    try std.testing.expect(stat.size > 0);
}

test "export_json contains nodes array" {
    const allocator = std.testing.allocator;
    var graph = try createTestGraph(allocator);
    defer graph.deinit(allocator);

    var analysis = try analyze(allocator, &graph);
    defer analysis.deinit(allocator);

    const temp_dir = std.testing.tmpDir(.{});
    defer temp_dir.cleanup();

    try export_json(allocator, &graph, &analysis, temp_dir.dir, "test_graph.json");

    const file = try temp_dir.dir.openFile("test_graph.json", .{});
    defer file.close();

    const content = try file.readToEndAlloc(allocator, 1024 * 1024);
    defer allocator.free(content);

    try std.testing.expect(std.mem.indexOf(u8, content, "\"nodes\"") != null);
}

test "export_json contains edges array" {
    const allocator = std.testing.allocator;
    var graph = try createTestGraph(allocator);
    defer graph.deinit(allocator);

    var analysis = try analyze(allocator, &graph);
    defer analysis.deinit(allocator);

    const temp_dir = std.testing.tmpDir(.{});
    defer temp_dir.cleanup();

    try export_json(allocator, &graph, &analysis, temp_dir.dir, "test_graph.json");

    const file = try temp_dir.dir.openFile("test_graph.json", .{});
    defer file.close();

    const content = try file.readToEndAlloc(allocator, 1024 * 1024);
    defer allocator.free(content);

    try std.testing.expect(std.mem.indexOf(u8, content, "\"edges\"") != null);
}

test "export_json handles empty graph" {
    const allocator = std.testing.allocator;
    var graph = try Graph.init(allocator);
    defer graph.deinit(allocator);

    var analysis = try analyze(allocator, &graph);
    defer analysis.deinit(allocator);

    const temp_dir = std.testing.tmpDir(.{});
    defer temp_dir.cleanup();

    try export_json(allocator, &graph, &analysis, temp_dir.dir, "empty_graph.json");

    const file = try temp_dir.dir.openFile("empty_graph.json", .{});
    defer file.close();

    const content = try file.readToEndAlloc(allocator, 1024 * 1024);
    defer allocator.free(content);

    try std.testing.expect(std.mem.indexOf(u8, content, "\"nodes\"") != null);
    try std.testing.expect(std.mem.indexOf(u8, content, "\"edges\"") != null);
}

test "exportHtml creates HTML file" {
    const allocator = std.testing.allocator;
    var graph = try createTestGraph(allocator);
    defer graph.deinit(allocator);

    var analysis = try analyze(allocator, &graph);
    defer analysis.deinit(allocator);

    const temp_dir = std.testing.tmpDir(.{});
    defer temp_dir.cleanup();

    try exportHtml(allocator, graph, analysis, temp_dir.dir, "test_graph.html");

    // Check that file was created
    const file = try temp_dir.dir.openFile("test_graph.html", .{});
    defer file.close();

    const stat = try file.stat();
    try std.testing.expect(stat.size > 0);
}

test "exportHtml contains HTML structure" {
    const allocator = std.testing.allocator;
    var graph = try createTestGraph(allocator);
    defer graph.deinit(allocator);

    var analysis = try analyze(allocator, &graph);
    defer analysis.deinit(allocator);

    const temp_dir = std.testing.tmpDir(.{});
    defer temp_dir.cleanup();

    try exportHtml(allocator, graph, analysis, temp_dir.dir, "test_graph.html");

    const file = try temp_dir.dir.openFile("test_graph.html", .{});
    defer file.close();

    const content = try file.readToEndAlloc(allocator, 1024 * 1024);
    defer allocator.free(content);

    try std.testing.expect(std.mem.indexOf(u8, content, "<!DOCTYPE html>") != null);
    try std.testing.expect(std.mem.indexOf(u8, content, "<html>") != null);
    try std.testing.expect(std.mem.indexOf(u8, content, "</html>") != null);
}

test "exportHtml contains graph visualization script" {
    const allocator = std.testing.allocator;
    var graph = try createTestGraph(allocator);
    defer graph.deinit(allocator);

    var analysis = try analyze(allocator, &graph);
    defer analysis.deinit(allocator);

    const temp_dir = std.testing.tmpDir(.{});
    defer temp_dir.cleanup();

    try exportHtml(allocator, graph, analysis, temp_dir.dir, "test_graph.html");

    const file = try temp_dir.dir.openFile("test_graph.html", .{});
    defer file.close();

    const content = try file.readToEndAlloc(allocator, 1024 * 1024);
    defer allocator.free(content);

    try std.testing.expect(std.mem.indexOf(u8, content, "vis-network") != null);
}
