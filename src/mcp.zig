const std = @import("std");
const Allocator = std.mem.Allocator;
const Graph = @import("graph.zig").Graph;
const analyze_mod = @import("analyze.zig");
const export_json = @import("export.zig").export_json;

// MCP Protocol structures
pub const JsonRpcRequest = struct {
    jsonrpc: []const u8 = "2.0",
    id: ?JsonRpcId = null,
    method: []const u8,
    params: ?JsonRpcValue = null,
};

pub const JsonRpcResponse = struct {
    jsonrpc: []const u8 = "2.0",
    id: ?JsonRpcId = null,
    result: ?JsonRpcValue = null,
    @"error": ?JsonRpcError = null,
};

pub const JsonRpcId = union(enum) {
    string: []const u8,
    number: i64,
};

pub const JsonRpcValue = union(enum) {
    string: []const u8,
    number: f64,
    boolean: bool,
    null: void,
    array: std.ArrayList(JsonRpcValue),
    object: std.StringHashMap(JsonRpcValue),
};

pub const JsonRpcError = struct {
    code: i64,
    message: []const u8,
    data: ?JsonRpcValue = null,
};

// MCP specific structures
pub const Tool = struct {
    name: []const u8,
    description: []const u8,
    inputSchema: JsonRpcValue,
};

pub const Resource = struct {
    uri: []const u8,
    name: []const u8,
    description: []const u8,
    mimeType: []const u8,
};

pub const McpServer = struct {
    allocator: Allocator,
    graph: ?*Graph,
    analysis: ?*analyze_mod.AnalysisResult,
    tools: std.ArrayList(Tool),
    resources: std.ArrayList(Resource),
    
    pub fn init(allocator: Allocator) McpServer {
        return McpServer{
            .allocator = allocator,
            .graph = null,
            .analysis = null,
            .tools = .empty,
            .resources = .empty,
        };
    }

    pub fn deinit(self: *McpServer) void {
        for (self.tools.items) |*tool| {
            if (tool.inputSchema == .object) {
                tool.inputSchema.object.deinit();
            }
        }
        for (self.resources.items) |resource| {
            self.allocator.free(resource.uri);
            self.allocator.free(resource.name);
            self.allocator.free(resource.description);
            self.allocator.free(resource.mimeType);
        }
        self.tools.deinit(self.allocator);
        self.resources.deinit(self.allocator);
    }
    
    pub fn registerGraph(self: *McpServer, graph: *Graph) void {
        self.graph = graph;
    }
    
    pub fn registerAnalysis(self: *McpServer, analysis: *analyze_mod.AnalysisResult) void {
        self.analysis = analysis;
    }
    
    pub fn registerTools(self: *McpServer) !void {
        // Register graph analysis tools
        try self.tools.append(self.allocator, Tool{
            .name = "analyze_graph",
            .description = "Analyze the code graph and return statistics",
            .inputSchema = JsonRpcValue{ .object = std.StringHashMap(JsonRpcValue).init(self.allocator) },
        });
        
        try self.tools.append(self.allocator, Tool{
            .name = "get_node",
            .description = "Get information about a specific node by ID",
            .inputSchema = JsonRpcValue{ .object = std.StringHashMap(JsonRpcValue).init(self.allocator) },
        });
        
        try self.tools.append(self.allocator, Tool{
            .name = "find_path",
            .description = "Find the shortest path between two nodes",
            .inputSchema = JsonRpcValue{ .object = std.StringHashMap(JsonRpcValue).init(self.allocator) },
        });
        
        try self.tools.append(self.allocator, Tool{
            .name = "get_neighbors",
            .description = "Get all neighbors of a specific node",
            .inputSchema = JsonRpcValue{ .object = std.StringHashMap(JsonRpcValue).init(self.allocator) },
        });
        
        try self.tools.append(self.allocator, Tool{
            .name = "search_nodes",
            .description = "Search for nodes by label or type",
            .inputSchema = JsonRpcValue{ .object = std.StringHashMap(JsonRpcValue).init(self.allocator) },
        });
    }
    
    pub fn registerResources(self: *McpServer) !void {
        if (self.graph) |_| {
            // Register graph as a resource
            try self.resources.append(self.allocator, Resource{
                .uri = "graphify://graph/data",
                .name = "Graph Data",
                .description = "Complete graph data structure",
                .mimeType = "application/json",
            });
            
            // Register analysis as a resource
            try self.resources.append(self.allocator, Resource{
                .uri = "graphify://analysis/result",
                .name = "Analysis Result",
                .description = "Graph analysis including god nodes and statistics",
                .mimeType = "application/json",
            });
        }
    }
    
    pub fn handleRequest(self: *McpServer, request: JsonRpcRequest) !JsonRpcResponse {
        if (std.mem.eql(u8, request.method, "tools/list")) {
            return self.handleListTools();
        } else if (std.mem.eql(u8, request.method, "tools/call")) {
            return self.handleToolCall(request);
        } else if (std.mem.eql(u8, request.method, "resources/list")) {
            return self.handleListResources();
        } else if (std.mem.eql(u8, request.method, "resources/read")) {
            return self.handleResourceRead(request);
        } else {
            return JsonRpcResponse{
                .id = request.id,
                .@"error" =JsonRpcError{
                    .code = -32601,
                    .message = "Method not found",
                },
            };
        }
    }
    
    fn handleListTools(self: *McpServer) !JsonRpcResponse {
        var tools_array: std.ArrayList(JsonRpcValue) = .empty;

        for (self.tools.items) |tool| {
            var tool_obj = std.StringHashMap(JsonRpcValue).init(self.allocator);
            try tool_obj.put("name", JsonRpcValue{ .string = tool.name });
            try tool_obj.put("description", JsonRpcValue{ .string = tool.description });
            try tool_obj.put("inputSchema", tool.inputSchema);

            try tools_array.append(self.allocator, JsonRpcValue{ .object = tool_obj });
        }
        
        return JsonRpcResponse{
            .result = JsonRpcValue{ .array = tools_array },
        };
    }
    
    fn handleToolCall(self: *McpServer, request: JsonRpcRequest) !JsonRpcResponse {
        if (request.params) |params| {
            if (params == .object) {
                const obj = params.object;
                const name = obj.get("name");
                
                if (name) |name_val| {
                    if (name_val == .string) {
                        if (std.mem.eql(u8, name_val.string, "analyze_graph")) {
                            return self.toolAnalyzeGraph();
                        } else if (std.mem.eql(u8, name_val.string, "get_node")) {
                            return self.toolGetNode(obj);
                        } else if (std.mem.eql(u8, name_val.string, "find_path")) {
                            return self.toolFindPath(obj);
                        } else if (std.mem.eql(u8, name_val.string, "get_neighbors")) {
                            return self.toolGetNeighbors(obj);
                        } else if (std.mem.eql(u8, name_val.string, "search_nodes")) {
                            return self.toolSearchNodes(obj);
                        }
                    }
                }
            }
        }
        
        return JsonRpcResponse{
            .id = request.id,
            .@"error" =JsonRpcError{
                .code = -32602,
                .message = "Invalid params",
            },
        };
    }
    
    fn toolAnalyzeGraph(self: *McpServer) !JsonRpcResponse {
        if (self.graph == null or self.analysis == null) {
            return JsonRpcResponse{
                .@"error" =JsonRpcError{
                    .code = -32000,
                    .message = "Graph not loaded",
                },
            };
        }
        
        var result_obj = std.StringHashMap(JsonRpcValue).init(self.allocator);
        
        const node_count = self.graph.?.nodes.count();
        const edge_count = self.graph.?.edges.items.len;
        
        try result_obj.put("node_count", JsonRpcValue{ .number = @floatFromInt(node_count) });
        try result_obj.put("edge_count", JsonRpcValue{ .number = @floatFromInt(edge_count) });
        
        return JsonRpcResponse{
            .result = JsonRpcValue{ .object = result_obj },
        };
    }
    
    fn toolGetNode(self: *McpServer, params: std.StringHashMap(JsonRpcValue)) !JsonRpcResponse {
        const node_id = params.get("id");
        if (node_id == null or node_id.? != .string) {
            return JsonRpcResponse{
                .@"error" =JsonRpcError{
                    .code = -32602,
                    .message = "Missing or invalid node id",
                },
            };
        }
        
        if (self.graph) |graph| {
            if (graph.nodes.get(node_id.?.string)) |node| {
                var node_obj = std.StringHashMap(JsonRpcValue).init(self.allocator);
                try node_obj.put("id", JsonRpcValue{ .string = node.id });
                try node_obj.put("label", JsonRpcValue{ .string = node.label });
                try node_obj.put("type", JsonRpcValue{ .string = node.node_type });
                try node_obj.put("source_file", JsonRpcValue{ .string = node.source_file });
                try node_obj.put("degree", JsonRpcValue{ .number = @floatFromInt(node.degree) });
                
                return JsonRpcResponse{
                    .result = JsonRpcValue{ .object = node_obj },
                };
            }
        }
        
        return JsonRpcResponse{
            .@"error" =JsonRpcError{
                .code = -32001,
                .message = "Node not found",
            },
        };
    }
    
    fn toolFindPath(_: *McpServer, params: std.StringHashMap(JsonRpcValue)) !JsonRpcResponse {
        _ = params;
        return JsonRpcResponse{
            .result = JsonRpcValue{ .string = "Path finding not yet implemented" },
        };
    }
    
    fn toolGetNeighbors(_: *McpServer, params: std.StringHashMap(JsonRpcValue)) !JsonRpcResponse {
        _ = params;
        return JsonRpcResponse{
            .result = JsonRpcValue{ .string = "Neighbor lookup not yet implemented" },
        };
    }
    
    fn toolSearchNodes(_: *McpServer, params: std.StringHashMap(JsonRpcValue)) !JsonRpcResponse {
        _ = params;
        return JsonRpcResponse{
            .result = JsonRpcValue{ .string = "Node search not yet implemented" },
        };
    }
    
    fn handleListResources(self: *McpServer) !JsonRpcResponse {
        var resources_array: std.ArrayList(JsonRpcValue) = .empty;

        for (self.resources.items) |resource| {
            var resource_obj = std.StringHashMap(JsonRpcValue).init(self.allocator);
            try resource_obj.put("uri", JsonRpcValue{ .string = resource.uri });
            try resource_obj.put("name", JsonRpcValue{ .string = resource.name });
            try resource_obj.put("description", JsonRpcValue{ .string = resource.description });
            try resource_obj.put("mimeType", JsonRpcValue{ .string = resource.mimeType });

            try resources_array.append(self.allocator, JsonRpcValue{ .object = resource_obj });
        }
        
        return JsonRpcResponse{
            .result = JsonRpcValue{ .array = resources_array },
        };
    }
    
    fn handleResourceRead(self: *McpServer, request: JsonRpcRequest) !JsonRpcResponse {
        _ = self;
        _ = request;
        return JsonRpcResponse{
            .result = JsonRpcValue{ .string = "Resource reading not yet implemented" },
        };
    }
};
