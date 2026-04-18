const std = @import("std");
const Allocator = std.mem.Allocator;
const Graph = @import("graph.zig").Graph;

pub const WikiPage = struct {
    title: []const u8,
    content: std.ArrayList(u8),
    metadata: std.StringHashMap([]const u8),
    
    allocator: Allocator,

    pub fn init(allocator: Allocator, title: []const u8) WikiPage {
        return WikiPage{
            .title = title,
            .content = .empty,
            .metadata = std.StringHashMap([]const u8).init(allocator),
            .allocator = allocator,
        };
    }

    pub fn deinit(self: *WikiPage) void {
        self.content.deinit(self.allocator);
        var iter = self.metadata.iterator();
        while (iter.next()) |entry| {
            self.allocator.free(entry.key_ptr.*);
            self.allocator.free(entry.value_ptr.*);
        }
        self.metadata.deinit();
    }

    pub fn append(self: *WikiPage, text: []const u8) !void {
        try self.content.appendSlice(self.allocator, text);
    }

    pub fn setMetadata(self: *WikiPage, key: []const u8, value: []const u8) !void {
        const key_copy = try self.allocator.dupe(u8, key);
        errdefer self.allocator.free(key_copy);
        const value_copy = try self.allocator.dupe(u8, value);
        errdefer self.allocator.free(value_copy);

        if (self.metadata.fetchPut(key_copy, value_copy)) |old_entry| {
            self.allocator.free(old_entry.key);
            self.allocator.free(old_entry.value);
        }
    }
};

pub const Wiki = struct {
    pages: std.StringHashMap(WikiPage),
    allocator: Allocator,
    
    pub fn init(allocator: Allocator) Wiki {
        return Wiki{
            .pages = std.StringHashMap(WikiPage).init(allocator),
            .allocator = allocator,
        };
    }
    
    pub fn deinit(self: *Wiki) void {
        var iter = self.pages.iterator();
        while (iter.next()) |entry| {
            self.allocator.free(entry.key_ptr.*);
            entry.value_ptr.deinit();
        }
        self.pages.deinit();
    }
    
    pub fn createPage(self: *Wiki, title: []const u8) !*WikiPage {
        const title_copy = try self.allocator.dupe(u8, title);
        errdefer self.allocator.free(title_copy);
        
        const page = WikiPage.init(self.allocator, title_copy);
        try self.pages.put(title_copy, page);
        
        return self.pages.getPtr(title_copy).?;
    }
    
    pub fn getPage(self: *Wiki, title: []const u8) ?*WikiPage {
        return self.pages.getPtr(title);
    }
    
    pub fn generateFromGraph(self: *Wiki, graph: *const Graph) !void {
        // Create pages for each node
        var node_iter = graph.nodes.iterator();
        while (node_iter.next()) |entry| {
            const node = entry.value_ptr.*;
            
            var page = try self.createPage(node.label);
            try page.append("# ");
            try page.append(node.label);
            try page.append("\n\n");
            try page.append("**Type**: ");
            try page.append(node.node_type);
            try page.append("\n\n");
            try page.append("**Source**: ");
            try page.append(node.source_file);
            try page.append(" ");
            try page.append(node.source_location);
            try page.append("\n\n");
            try page.append("**Degree**: ");
            const degree_str = try std.fmt.allocPrint(self.allocator, "{d}", .{node.degree});
            defer self.allocator.free(degree_str);
            try page.append(degree_str);
        }
    }
};
