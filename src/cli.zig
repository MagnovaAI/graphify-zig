const std = @import("std");
const Allocator = std.mem.Allocator;
const Graph = @import("graph.zig").Graph;
const detect = @import("detect.zig");
const extract = @import("extract.zig");
const build_graph = @import("build.zig").build_graph;
const analyze = @import("analyze.zig").analyze;
const export_json = @import("export.zig").export_json;
const cluster = @import("cluster.zig").clusterByComponents;
const report = @import("report.zig").generateReport;
const wiki = @import("wiki.zig").Wiki;
const serve = @import("serve.zig").Server;
const watch_mod = @import("watch.zig");
const Watcher = watch_mod.Watcher;
const FileEvent = watch_mod.FileEvent;
const ingest_mod = @import("ingest.zig");
const multilang = @import("multilang.zig");

pub const Command = enum {
    analyze,
    @"export",
    serve,
    watch,
    ingest,
    cluster,
    wiki,
    mcp,
    help,
};

pub const CliArgs = struct {
    command: Command,
    path: []const u8,
    output: ?[]const u8,
    port: u16,
    
    pub fn init() CliArgs {
        return CliArgs{
            .command = .help,
            .path = ".",
            .output = null,
            .port = 8080,
        };
    }
};

pub fn parseArgs(_: Allocator, args: []const []const u8) !CliArgs {
    var cli_args = CliArgs.init();

    if (args.len < 2) {
        return cli_args;
    }

    const cmd_str = args[1];
    cli_args.command = if (std.mem.eql(u8, cmd_str, "analyze"))
        .analyze
    else if (std.mem.eql(u8, cmd_str, "export"))
        .@"export"
    else if (std.mem.eql(u8, cmd_str, "serve"))
        .serve
    else if (std.mem.eql(u8, cmd_str, "watch"))
        .watch
    else if (std.mem.eql(u8, cmd_str, "ingest"))
        .ingest
    else if (std.mem.eql(u8, cmd_str, "cluster"))
        .cluster
    else if (std.mem.eql(u8, cmd_str, "mcp"))
        .mcp
    else if (std.mem.eql(u8, cmd_str, "wiki"))
        .wiki
    else if (std.mem.eql(u8, cmd_str, "help") or std.mem.eql(u8, cmd_str, "-h") or std.mem.eql(u8, cmd_str, "--help"))
        .help
    else
        .analyze;
    
    // Parse optional arguments
    var i: usize = 2;
    while (i < args.len) : (i += 1) {
        if (std.mem.eql(u8, args[i], "-o") or std.mem.eql(u8, args[i], "--output")) {
            if (i + 1 < args.len) {
                cli_args.output = args[i + 1];
                i += 1;
            }
        } else if (std.mem.eql(u8, args[i], "-p") or std.mem.eql(u8, args[i], "--port")) {
            if (i + 1 < args.len) {
                cli_args.port = try std.fmt.parseInt(u16, args[i + 1], 10);
                i += 1;
            }
        } else if (!std.mem.startsWith(u8, args[i], "-")) {
            cli_args.path = args[i];
        }
    }
    
    return cli_args;
}

pub fn runCommand(allocator: Allocator, args: CliArgs) !void {
    switch (args.command) {
        .help => printHelp(),
        .analyze => try runAnalyze(allocator, args),
        .@"export" => try runExport(allocator, args),
        .serve => try runServe(allocator, args),
        .watch => try runWatch(allocator, args),
        .ingest => try runIngest(allocator, args),
        .cluster => try runCluster(allocator, args),
        .mcp => try runMcp(allocator, args),
        .wiki => try runWiki(allocator, args),
    }
}

pub fn printHelp() void {
    std.debug.print(
        \\Graphify - Code Graph Visualization Tool
        \\
        \\Usage: graphify <command> [options] [path]
        \\
        \\Commands:
        \\  analyze    Analyze codebase and generate graph (default)
        \\  export     Export graph to JSON/HTML
        \\  serve      Start HTTP server for visualization
        \\  watch      Watch files for changes
        \\  ingest     Ingest files from directory
        \\  cluster    Cluster graph nodes
        \\  wiki       Generate wiki documentation
        \\  help       Show this help message
        \\
        \\Options:
        \\  -o, --output <dir>   Output directory (default: graphify-out)
        \\  -p, --port <port>    Server port (default: 8080)
        \\
        \\Examples:
        \\  graphify analyze src/
        \\  graphify export -o output/ src/
        \\  graphify serve -p 3000
        \\  graphify watch src/
        \\
    , .{});
}

fn runAnalyze(allocator: Allocator, args: CliArgs) !void {
    const cwd = std.fs.cwd();
    var root_dir = try cwd.openDir(args.path, .{ .iterate = true });
    defer root_dir.close();
    
    const files = try detect.collectZigFiles(allocator, &root_dir, args.path);
    defer {
        for (files) |f| allocator.free(f);
        allocator.free(files);
    }
    
    std.debug.print("Found {d} files\n", .{files.len});
    
    var extractions = try std.ArrayList(extract.ExtractionResult).initCapacity(allocator, files.len);
    defer extractions.deinit(allocator);

    for (files) |file_path| {
        const result = try extract.extractZigFile(allocator, file_path);
        std.debug.print("Extracted: {s} ({d} nodes)\n", .{ file_path, result.nodes.items.len });
        try extractions.append(allocator, result);
    }
    
    var graph = try build_graph(allocator, extractions.items);
    defer graph.deinit(allocator);
    
    var analysis = try analyze(allocator, &graph);
    defer analysis.deinit(allocator);
    
    std.debug.print("\n=== Analysis ===\n", .{});
    std.debug.print("Total nodes: {d}\n", .{graph.nodes.count()});
    std.debug.print("Total edges: {d}\n", .{graph.edges.items.len});
    std.debug.print("God nodes (top 5):\n", .{});
    
    for (analysis.god_nodes.items, 0..) |node_id, i| {
        if (i >= 5) break;
        const node = graph.nodes.get(node_id) orelse continue;
        std.debug.print("  {d}. {s} (degree: {d})\n", .{ i + 1, node.label, node.degree });
    }
}

fn runExport(allocator: Allocator, args: CliArgs) !void {
    const output_dir = args.output orelse "graphify-out";
    
    const cwd = std.fs.cwd();
    var root_dir = try cwd.openDir(args.path, .{ .iterate = true });
    defer root_dir.close();
    
    const files = try detect.collectZigFiles(allocator, &root_dir, args.path);
    defer {
        for (files) |f| allocator.free(f);
        allocator.free(files);
    }
    
    var extractions = try std.ArrayList(extract.ExtractionResult).initCapacity(allocator, files.len);
    defer extractions.deinit(allocator);

    for (files) |file_path| {
        const result = try extract.extractZigFile(allocator, file_path);
        try extractions.append(allocator, result);
    }

    var graph = try build_graph(allocator, extractions.items);
    defer graph.deinit(allocator);

    var analysis = try analyze(allocator, &graph);
    defer analysis.deinit(allocator);

    var out_dir = try cwd.makeOpenPath(output_dir, .{});
    defer out_dir.close();
    
    try export_json(allocator, &graph, &analysis, out_dir, "graph.json");
    try @import("html_export.zig").exportHtml(allocator, graph, analysis, out_dir, "graph.html");
    
    std.debug.print("Exported to {s}/\n", .{output_dir});
}

fn runServe(allocator: Allocator, args: CliArgs) !void {
    var server = serve.init(allocator, args.port);
    std.debug.print("Starting server on port {d}...\n", .{args.port});
    try server.start();
}

fn runWatch(allocator: Allocator, args: CliArgs) !void {
    var watcher = Watcher.init(allocator);
    defer watcher.deinit();

    try watcher.addWatch(args.path);

    std.debug.print("Watching {s} for changes...\n", .{args.path});

    var events: std.ArrayList(FileEvent) = .empty;
    defer events.deinit(allocator);
    
    while (true) {
        events.clearRetainingCapacity();
        try watcher.checkChanges(&events);
        
        for (events.items) |event| {
            std.debug.print("File {s}: {s}\n", .{ event.path, @tagName(event.event_type) });
        }
        
        std.Thread.sleep(1_000_000_000); // Sleep 1 second
    }
}

fn runIngest(allocator: Allocator, args: CliArgs) !void {
    const options = ingest_mod.IngestOptions{};
    var result = try ingest_mod.ingestDirectory(allocator, args.path, options);
    defer result.deinit();
    
    std.debug.print("Ingestion complete:\n", .{});
    std.debug.print("  Files processed: {d}\n", .{result.files_processed});
    std.debug.print("  Total bytes: {d}\n", .{result.total_bytes});
    
    if (result.errors.items.len > 0) {
        std.debug.print("  Errors: {d}\n", .{result.errors.items.len});
        for (result.errors.items) |err| {
            std.debug.print("    - {s}\n", .{err});
        }
    }
}

fn runCluster(allocator: Allocator, args: CliArgs) !void {
    const cwd = std.fs.cwd();
    var root_dir = try cwd.openDir(args.path, .{ .iterate = true });
    defer root_dir.close();
    
    const files = try detect.collectZigFiles(allocator, &root_dir, args.path);
    defer {
        for (files) |f| allocator.free(f);
        allocator.free(files);
    }
    
    var extractions = try std.ArrayList(extract.ExtractionResult).initCapacity(allocator, files.len);
    defer extractions.deinit(allocator);

    for (files) |file_path| {
        const result = try extract.extractZigFile(allocator, file_path);
        try extractions.append(allocator, result);
    }

    var graph = try build_graph(allocator, extractions.items);
    defer graph.deinit(allocator);

    var clustering = try cluster(allocator, &graph);
    defer clustering.deinit();
    
    std.debug.print("Found {d} clusters:\n", .{clustering.clusters.items.len});
    for (clustering.clusters.items, 0..) |cluster_obj, i| {
        std.debug.print("  Cluster {d}: {d} nodes\n", .{ i, cluster_obj.nodes.items.len });
    }
}

fn runWiki(allocator: Allocator, args: CliArgs) !void {
    const output_dir = args.output orelse "graphify-out";
    
    const cwd = std.fs.cwd();
    var root_dir = try cwd.openDir(args.path, .{ .iterate = true });
    defer root_dir.close();
    
    const files = try detect.collectZigFiles(allocator, &root_dir, args.path);
    defer {
        for (files) |f| allocator.free(f);
        allocator.free(files);
    }
    
    var extractions = try std.ArrayList(extract.ExtractionResult).initCapacity(allocator, files.len);
    defer extractions.deinit(allocator);

    for (files) |file_path| {
        const result = try extract.extractZigFile(allocator, file_path);
        try extractions.append(allocator, result);
    }

    var graph = try build_graph(allocator, extractions.items);
    defer graph.deinit(allocator);

    var wiki_pages = wiki.init(allocator);
    defer wiki_pages.deinit();
    
    try wiki_pages.generateFromGraph(&graph);
    
    var out_dir = try cwd.makeOpenPath(output_dir, .{});
    defer out_dir.close();
    
    var wiki_dir = try out_dir.makeOpenPath("wiki", .{});
    defer wiki_dir.close();
    
    var wiki_iter = wiki_pages.pages.iterator();
    while (wiki_iter.next()) |entry| {
        const title = entry.key_ptr.*;
        const page = entry.value_ptr.*;
        
        const safe_title = try sanitizeFilename(allocator, title);
        defer allocator.free(safe_title);
        const wiki_file = try wiki_dir.createFile(safe_title, .{});
        defer wiki_file.close();
        try wiki_file.writeAll(page.content.items);
    }
}

fn runMcp(allocator: Allocator, args: CliArgs) !void {
    const mcp_server = @import("mcp_server.zig").McpServerRunner;
    
    var server = mcp_server.init(allocator);
    defer server.deinit();
    
    std.debug.print("Starting MCP server on stdio...\n", .{});
    std.debug.print("Use this configuration:\n", .{});
    std.debug.print("{{\n", .{});
    std.debug.print("  \"mcpServers\": {{\n", .{});
    std.debug.print("    \"graphify\": {{\n", .{});
    std.debug.print("      \"command\": \"graphify\",\n", .{});
    std.debug.print("      \"args\": [\"mcp\", \"{s}\"]\n", .{args.path});
    std.debug.print("    }}\n", .{});
    std.debug.print("  }}\n", .{});
    std.debug.print("}}\n", .{});
    
    try server.run();
}


fn sanitizeFilename(allocator: Allocator, name: []const u8) ![]const u8 {
    var result = std.ArrayList(u8).empty;
    defer result.deinit(allocator);
    
    for (name) |c| {
        switch (c) {
            '/', '\\', ':', '*', '?', '"', '<', '>', '|' => try result.append(allocator, '_'),
            else => try result.append(allocator, c),
        }
    }
    
    if (result.items.len == 0) return allocator.dupe(u8, "unnamed");
    
    return result.toOwnedSlice(allocator);
}
