const std = @import("std");
const Allocator = std.mem.Allocator;
const mcp = @import("mcp.zig");
const Graph = @import("graph.zig").Graph;
const analyze_mod = @import("analyze.zig");

pub const McpServerRunner = struct {
    allocator: Allocator,
    mcp_server: mcp.McpServer,

    pub fn init(allocator: Allocator) McpServerRunner {
        return McpServerRunner{
            .allocator = allocator,
            .mcp_server = mcp.McpServer.init(allocator),
        };
    }

    pub fn deinit(self: *McpServerRunner) void {
        self.mcp_server.deinit();
    }

    pub fn run(_: *McpServerRunner) !void {
        std.debug.print("Error: MCP server not yet implemented\n", .{});
        return error.NotImplemented;
    }

    fn parseRequest(_: *McpServerRunner, _: []const u8) mcp.JsonRpcRequest {
        return mcp.JsonRpcRequest{
            .method = "tools/list",
        };
    }

    fn sendResponse(_: *McpServerRunner, response: mcp.JsonRpcResponse) !void {
        _ = response;
        const stdout = std.fs.File.stdout();
        try stdout.writeAll("Content-Type: application/json\r\n\r\n");
        try stdout.writeAll("{}\n");
    }

    pub fn setGraph(self: *McpServerRunner, graph: *Graph) void {
        self.mcp_server.registerGraph(graph);
    }

    pub fn setAnalysis(self: *McpServerRunner, analysis: *analyze_mod.AnalysisResult) void {
        self.mcp_server.registerAnalysis(analysis);
    }
};
