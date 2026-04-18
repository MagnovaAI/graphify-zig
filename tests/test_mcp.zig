const std = @import("std");
const mcp = @import("mcp.zig");
const graph_module = @import("graph.zig");
const Graph = graph_module.Graph;
const Node = graph_module.Node;
const Allocator = std.mem.Allocator;

test "McpServer initialization" {
    const allocator = std.testing.allocator;
    var server = mcp.McpServer.init(allocator);
    defer server.deinit();
    
    try std.testing.expect(server.graph == null);
    try std.testing.expect(server.analysis == null);
}

test "McpServer registerGraph" {
    const allocator = std.testing.allocator;
    var server = mcp.McpServer.init(allocator);
    defer server.deinit();
    
    var graph = try Graph.init(allocator);
    defer graph.deinit(allocator);
    
    server.registerGraph(&graph);
    
    try std.testing.expect(server.graph != null);
}

test "McpServer registerTools" {
    const allocator = std.testing.allocator;
    var server = mcp.McpServer.init(allocator);
    defer server.deinit();
    
    try server.registerTools();
    
    try std.testing.expect(server.tools.items.len > 0);
    try std.testing.expect(server.tools.items.len >= 5); // Should have at least 5 tools
}

test "McpServer tool names" {
    const allocator = std.testing.allocator;
    var server = mcp.McpServer.init(allocator);
    defer server.deinit();
    
    try server.registerTools();
    
    var found_analyze = false;
    var found_get_node = false;
    
    for (server.tools.items) |tool| {
        if (std.mem.eql(u8, tool.name, "analyze_graph")) {
            found_analyze = true;
        }
        if (std.mem.eql(u8, tool.name, "get_node")) {
            found_get_node = true;
        }
    }
    
    try std.testing.expect(found_analyze);
    try std.testing.expect(found_get_node);
}

test "McpServer handleListTools" {
    const allocator = std.testing.allocator;
    var server = mcp.McpServer.init(allocator);
    defer server.deinit();
    
    try server.registerTools();
    
    const request = mcp.JsonRpcRequest{
        .method = "tools/list",
    };
    
    const response = try server.handleRequest(request);
    
    try std.testing.expect(response.error == null);
    try std.testing.expect(response.result != null);
}

test "McpServer handleListResources" {
    const allocator = std.testing.allocator;
    var server = mcp.McpServer.init(allocator);
    defer server.deinit();
    
    var graph = try Graph.init(allocator);
    defer graph.deinit(allocator);
    
    server.registerGraph(&graph);
    try server.registerResources();
    
    const request = mcp.JsonRpcRequest{
        .method = "resources/list",
    };
    
    const response = try server.handleRequest(request);
    
    try std.testing.expect(response.error == null);
    try std.testing.expect(response.result != null);
}

test "McpServer handleUnknownMethod" {
    const allocator = std.testing.allocator;
    var server = mcp.McpServer.init(allocator);
    defer server.deinit();
    
    const request = mcp.JsonRpcRequest{
        .method = "unknown_method",
    };
    
    const response = try server.handleRequest(request);
    
    try std.testing.expect(response.error != null);
    try std.testing.expectEqual(@as(i64, -32601), response.error.?.code);
}

test "McpServer toolAnalyzeGraph with no graph" {
    const allocator = std.testing.allocator;
    var server = mcp.McpServer.init(allocator);
    defer server.deinit();
    
    try server.registerTools();
    
    var params = std.StringHashMap(mcp.JsonRpcValue).init(allocator);
    defer params.deinit();
    
    try params.put("name", mcp.JsonRpcValue{ .string = "analyze_graph" });
    
    const request = mcp.JsonRpcRequest{
        .method = "tools/call",
        .params = mcp.JsonRpcValue{ .object = params },
    };
    
    const response = try server.handleRequest(request);
    
    try std.testing.expect(response.error != null);
    try std.testing.expectEqual(@as(i64, -32000), response.error.?.code);
}

test "JsonRpcRequest initialization" {
    const request = mcp.JsonRpcRequest{
        .method = "test_method",
    };
    
    try std.testing.expectEqualStrings("2.0", request.jsonrpc);
    try std.testing.expectEqualStrings("test_method", request.method);
}

test "JsonRpcResponse initialization" {
    const response = mcp.JsonRpcResponse{
        .result = mcp.JsonRpcValue{ .string = "test_result" },
    };
    
    try std.testing.expectEqualStrings("2.0", response.jsonrpc);
    try std.testing.expect(response.error == null);
}
