const std = @import("std");
const wiki_module = @import("wiki.zig");
const graph_module = @import("graph.zig");
const Graph = graph_module.Graph;
const Node = graph_module.Node;
const Allocator = std.mem.Allocator;

test "WikiPage initialization" {
    const allocator = std.testing.allocator;
    var page = wiki_module.WikiPage.init(allocator, "Test Page");
    defer page.deinit();
    
    try std.testing.expectEqualStrings("Test Page", page.title);
    try std.testing.expectEqual(@as(usize, 0), page.content.items.len);
}

test "WikiPage append adds content" {
    const allocator = std.testing.allocator;
    var page = wiki_module.WikiPage.init(allocator, "Test");
    defer page.deinit();
    
    try page.append("Hello ");
    try page.append("World");
    
    try std.testing.expectEqualStrings("Hello World", page.content.items);
}

test "WikiPage setMetadata" {
    const allocator = std.testing.allocator;
    var page = wiki_module.WikiPage.init(allocator, "Test");
    defer page.deinit();
    
    try page.setMetadata("author", "test");
    
    const value = page.metadata.get("author");
    try std.testing.expect(value != null);
    try std.testing.expectEqualStrings("test", value.?);
}

test "Wiki initialization" {
    const allocator = std.testing.allocator;
    var wiki = wiki_module.Wiki.init(allocator);
    defer wiki.deinit();
    
    try std.testing.expectEqual(@as(usize, 0), wiki.pages.count());
}

test "Wiki createPage adds new page" {
    const allocator = std.testing.allocator;
    var wiki = wiki_module.Wiki.init(allocator);
    defer wiki.deinit();
    
    const page = try wiki.createPage("New Page");
    
    try std.testing.expectEqual(@as(usize, 1), wiki.pages.count());
    try std.testing.expect(page != null);
}

test "Wiki getPage retrieves existing page" {
    const allocator = std.testing.allocator;
    var wiki = wiki_module.Wiki.init(allocator);
    defer wiki.deinit();
    
    _ = try wiki.createPage("Test Page");
    
    const page = wiki.getPage("Test Page");
    try std.testing.expect(page != null);
}

test "Wiki getPage returns null for missing page" {
    const allocator = std.testing.allocator;
    var wiki = wiki_module.Wiki.init(allocator);
    defer wiki.deinit();
    
    const page = wiki.getPage("Nonexistent");
    try std.testing.expect(page == null);
}

test "Wiki generateFromGraph creates pages for nodes" {
    const allocator = std.testing.allocator;
    var graph = try Graph.init(allocator);
    defer graph.deinit(allocator);
    
    const node = Node{
        .id = "test_node",
        .label = "TestFunction",
        .source_file = "test.zig",
        .source_location = "L1",
        .node_type = "function",
        .degree = 1,
    };
    
    try graph.addNode(allocator, node);
    
    var wiki = wiki_module.Wiki.init(allocator);
    defer wiki.deinit();
    
    try wiki.generateFromGraph(&graph);
    
    try std.testing.expectEqual(@as(usize, 1), wiki.pages.count());
}

test "WikiPage deinit cleanup" {
    const allocator = std.testing.allocator;
    var page = wiki_module.WikiPage.init(allocator, "Test");
    try page.setMetadata("key", "value");
    page.deinit();
    
    try std.testing.expect(true);
}

test "Wiki deinit cleanup" {
    const allocator = std.testing.allocator;
    var wiki = wiki_module.Wiki.init(allocator);
    _ = try wiki.createPage("Test");
    wiki.deinit();
    
    try std.testing.expect(true);
}
