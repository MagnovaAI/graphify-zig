const std = @import("std");
const Allocator = std.mem.Allocator;
const Graph = @import("graph.zig").Graph;
const AnalysisResult = @import("analyze.zig").AnalysisResult;

pub fn exportHtml(allocator: Allocator, graph: Graph, analysis: AnalysisResult, out_dir: std.fs.Dir, output_path: []const u8) !void {
    const file = try out_dir.createFile(output_path, .{});
    defer file.close();

    // Build HTML content as a single string
    var html_content = try std.ArrayList(u8).initCapacity(allocator, 4096);
    defer html_content.deinit(allocator);

    try html_content.appendSlice(allocator,
        \\<!DOCTYPE html>
        \\<html>
        \\<head>
        \\    <meta charset="utf-8">
        \\    <title>Graphify - Code Graph Visualization</title>
        \\    <script src="https://unpkg.com/vis-network/standalone/umd/vis-network.min.js"></script>
        \\    <style>
        \\      * { box-sizing: border-box; margin: 0; padding: 0; }
        \\      body { background: #0f0f1a; color: #e0e0e0; font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif; display: flex; height: 100vh; overflow: hidden; }
        \\      #graph { flex: 1; }
        \\      #sidebar { width: 280px; background: #1a1a2e; border-left: 1px solid #2a2a4e; display: flex; flex-direction: column; overflow: hidden; }
        \\      #search-wrap { padding: 12px; border-bottom: 1px solid #2a2a4e; }
        \\      #search { width: 100%; background: #0f0f1a; border: 1px solid #3a3a5e; color: #e0e0e0; padding: 7px 10px; border-radius: 6px; font-size: 13px; outline: none; }
        \\      #search:focus { border-color: #4E79A7; }
        \\      #info-panel { padding: 14px; border-bottom: 1px solid #2a2a4e; min-height: 140px; }
        \\      #info-panel h3 { font-size: 13px; color: #aaa; margin-bottom: 8px; text-transform: uppercase; letter-spacing: 0.05em; }
        \\      #info-content { font-size: 13px; color: #ccc; line-height: 1.6; }
        \\      #info-content .field { margin-bottom: 5px; }
        \\      #info-content .field b { color: #e0e0e0; }
        \\      #stats { padding: 10px 14px; border-top: 1px solid #2a2a4e; font-size: 11px; color: #555; }
        \\    </style>
        \\</head>
        \\<body>
        \\  <div id="graph"></div>
        \\  <div id="sidebar">
        \\    <div id="search-wrap">
        \\      <input type="text" id="search" placeholder="Search nodes...">
        \\    </div>
        \\    <div id="info-panel">
        \\      <h3>Node Details</h3>
        \\      <div id="info-content">
        \\        <div class="empty">Click a node to view details</div>
        \\      </div>
        \\    </div>
        \\    <div id="stats">
        \\      <div>Nodes: 
    );

    try html_content.writer(allocator).print("{d}", .{graph.nodes.count()});

    try html_content.appendSlice(allocator,
        \\</div>
        \\      <div>Edges: 
    );

    try html_content.writer(allocator).print("{d}", .{graph.edges.items.len});

    try html_content.appendSlice(allocator,
        \\</div>
        \\      <div>God Nodes: 
    );

    try html_content.writer(allocator).print("{d}", .{analysis.god_nodes.items.len});

    try html_content.appendSlice(allocator,
        \\</div>
        \\    </div>
        \\  </div>
        \\
        \\  <script>
        \\    const nodes = new vis.DataSet([
    );

    // Write nodes
    var node_iter = graph.nodes.iterator();
    while (node_iter.next()) |entry| {
        const node = entry.value_ptr.*;
        try html_content.appendSlice(allocator,"      {id: '");
        try html_content.appendSlice(allocator,node.id);
        try html_content.appendSlice(allocator,"', label: '");

        // Escape label for JavaScript
        for (node.label) |c| {
            switch (c) {
                '\\' => try html_content.appendSlice(allocator, "\\\\"),
                '\'' => try html_content.appendSlice(allocator, "\\'"),
                '\n' => try html_content.appendSlice(allocator, "\\n"),
                '\r' => try html_content.appendSlice(allocator, "\\r"),
                '\t' => try html_content.appendSlice(allocator, "\\t"),
                else => try html_content.append(allocator, c),
            }
        }

        try html_content.appendSlice(allocator,"', group: '");
        try html_content.appendSlice(allocator,node.node_type);
        try html_content.appendSlice(allocator,"', title: '");
        try html_content.appendSlice(allocator,node.source_file);
        try html_content.appendSlice(allocator," ");
        try html_content.appendSlice(allocator,node.source_location);
        try html_content.appendSlice(allocator,"'},\n");
    }

    try html_content.appendSlice(allocator,
        \\    ]);
        \\    const edges = new vis.DataSet([
    );

    // Write edges
    for (graph.edges.items) |edge| {
        try html_content.appendSlice(allocator,"      {from: '");
        try html_content.appendSlice(allocator,edge.source);
        try html_content.appendSlice(allocator,"', to: '");
        try html_content.appendSlice(allocator,edge.target);
        try html_content.appendSlice(allocator,"', label: '");
        try html_content.appendSlice(allocator,edge.relation);
        try html_content.appendSlice(allocator,"'},\n");
    }

    try html_content.appendSlice(allocator,
        \\    ]);
        \\
        \\    const container = document.getElementById('graph');
        \\    const data = { nodes: nodes, edges: edges };
        \\    const options = {
        \\      nodes: {
        \\        shape: 'dot',
        \\        size: 15,
        \\        font: { size: 12, color: '#e0e0e0' },
        \\        borderWidth: 2,
        \\        shadow: true
        \\      },
        \\      edges: {
        \\        width: 2,
        \\        color: { inherit: 'from' },
        \\        smooth: { type: 'continuous' },
        \\        font: { size: 10, color: '#ccc', strokeWidth: 3, strokeColor: '#0f0f1a' },
        \\        shadow: true
        \\      },
        \\      groups: {
        \\        function: { color: { background: '#4E79A7', border: '#3a5a7f' } },
        \\        struct: { color: { background: '#F28E2B', border: '#cc7722' } },
        \\        module: { color: { background: '#E15759', border: '#c44547' } }
        \\      },
        \\      physics: {
        \\        forceAtlas2Based: {
        \\          gravitationalConstant: -100,
        \\          centralGravity: 0.01,
        \\          springLength: 100,
        \\          springConstant: 0.08
        \\        },
        \\        solver: 'forceAtlas2Based',
        \\        stabilization: { iterations: 150 }
        \\      },
        \\      interaction: {
        \\        hover: true,
        \\        tooltipDelay: 200,
        \\        hideEdgesOnDrag: true
        \\      }
        \\    };
        \\
        \\    const network = new vis.Network(container, data, options);
        \\
        \\    // Node click handler
        \\    network.on('click', function(params) {
        \\      if (params.nodes.length > 0) {
        \\        const nodeId = params.nodes[0];
        \\        const node = nodes.get(nodeId);
        \\        const info = document.getElementById('info-content');
        \\        info.innerHTML = `
        \\          <div class="field"><b>Name:</b> ${node.label}</div>
        \\          <div class="field"><b>Type:</b> ${node.group}</div>
        \\          <div class="field"><b>File:</b> ${node.title}</div>
        \\          <div class="field"><b>ID:</b> ${node.id}</div>
        \\        `;
        \\      }
        \\    });
        \\
        \\    // Search functionality
        \\    document.getElementById('search').addEventListener('input', function(e) {
        \\      const query = e.target.value.toLowerCase();
        \\      if (query.length === 0) {
        \\        nodes.forEach(node => {
        \\          network.selectNodes([node.id], false);
        \\        });
        \\        return;
        \\      }
        \\      const matches = [];
        \\      nodes.forEach(node => {
        \\        if (node.label.toLowerCase().includes(query)) {
        \\          matches.push(node.id);
        \\        }
        \\      });
        \\      network.selectNodes(matches, true);
        \\      network.focus(matches[0] || null, { scale: 1.5 });
        \\    });
        \\  </script>
        \\</body>
        \\</html>
    );

    try file.writeAll(html_content.items);
}
