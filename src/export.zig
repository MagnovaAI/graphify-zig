const std = @import("std");
const Allocator = std.mem.Allocator;
const fs = std.fs;
const Graph = @import("graph.zig").Graph;
const AnalysisResult = @import("analyze.zig").AnalysisResult;

fn jsonEscape(allocator: Allocator, s: []const u8) ![]const u8 {
    var result = std.ArrayList(u8).empty;
    defer result.deinit(allocator);
    
    for (s) |c| {
        switch (c) {
            '"' => try result.appendSlice(allocator, "\\\""),
            '\\' => try result.appendSlice(allocator, "\\\\"),
            '\n' => try result.appendSlice(allocator, "\\n"),
            '\r' => try result.appendSlice(allocator, "\\r"),
            '\t' => try result.appendSlice(allocator, "\\t"),
            else => try result.append(allocator, c),
        }
    }
    
    return result.toOwnedSlice(allocator);
}

pub fn export_json(allocator: Allocator, graph: *const Graph, analysis: *const AnalysisResult, out_dir: fs.Dir, filename: []const u8) !void {
    var buffer = std.ArrayList(u8).empty;
    defer buffer.deinit(allocator);

    try buffer.appendSlice(allocator, "{\n  \"nodes\": [\n");

    var node_iter = graph.nodes.iterator();
    var first_node = true;
    while (node_iter.next()) |entry| {
        const node = entry.value_ptr.*;
        if (!first_node) try buffer.appendSlice(allocator, ",\n");
        first_node = false;

        const escaped_id = try jsonEscape(allocator, node.id);
        defer allocator.free(escaped_id);
        const escaped_label = try jsonEscape(allocator, node.label);
        defer allocator.free(escaped_label);
        const escaped_source_file = try jsonEscape(allocator, node.source_file);
        defer allocator.free(escaped_source_file);
        const escaped_source_location = try jsonEscape(allocator, node.source_location);
        defer allocator.free(escaped_source_location);
        const escaped_node_type = try jsonEscape(allocator, node.node_type);
        defer allocator.free(escaped_node_type);

        const line = try std.fmt.allocPrint(allocator, "    {{\"id\": \"{s}\", \"label\": \"{s}\", \"source_file\": \"{s}\", \"source_location\": \"{s}\", \"node_type\": \"{s}\", \"degree\": {d}}}", .{ escaped_id, escaped_label, escaped_source_file, escaped_source_location, escaped_node_type, node.degree });
        defer allocator.free(line);
        try buffer.appendSlice(allocator, line);
    }

    try buffer.appendSlice(allocator, "\n  ],\n  \"edges\": [\n");

    for (graph.edges.items, 0..) |edge, i| {
        if (i > 0) try buffer.appendSlice(allocator, ",\n");
        
        const escaped_source = try jsonEscape(allocator, edge.source);
        defer allocator.free(escaped_source);
        const escaped_target = try jsonEscape(allocator, edge.target);
        defer allocator.free(escaped_target);
        const escaped_relation = try jsonEscape(allocator, edge.relation);
        defer allocator.free(escaped_relation);
        const escaped_confidence = try jsonEscape(allocator, edge.confidence);
        defer allocator.free(escaped_confidence);

        const line = try std.fmt.allocPrint(allocator, "    {{\"source\": \"{s}\", \"target\": \"{s}\", \"relation\": \"{s}\", \"confidence\": \"{s}\"}}", .{ escaped_source, escaped_target, escaped_relation, escaped_confidence });
        defer allocator.free(line);
        try buffer.appendSlice(allocator, line);
    }

    try buffer.appendSlice(allocator, "\n  ],\n  \"analysis\": {\n");

    const hdr = try std.fmt.allocPrint(allocator, "    \"total_nodes\": {d},\n    \"total_edges\": {d},\n    \"god_nodes\": [", .{ analysis.total_nodes, analysis.total_edges });
    defer allocator.free(hdr);
    try buffer.appendSlice(allocator, hdr);

    for (analysis.god_nodes.items, 0..) |node_id, i| {
        if (i > 0) try buffer.appendSlice(allocator, ", ");
        const escaped_node_id = try jsonEscape(allocator, node_id);
        defer allocator.free(escaped_node_id);
        const line = try std.fmt.allocPrint(allocator, "\"{s}\"", .{escaped_node_id});
        defer allocator.free(line);
        try buffer.appendSlice(allocator, line);
    }

    try buffer.appendSlice(allocator, "]\n  }\n}\n");

    const file = try out_dir.createFile(filename, .{});
    defer file.close();

    try file.writeAll(buffer.items);
}
