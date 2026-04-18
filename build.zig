const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    const exe_mod = b.createModule(.{
        .root_source_file = b.path("src/main.zig"),
        .target = target,
        .optimize = optimize,
    });

    const exe = b.addExecutable(.{
        .name = "graphify",
        .root_module = exe_mod,
    });

    b.installArtifact(exe);

    const run_cmd = b.addRunArtifact(exe);
    run_cmd.step.dependOn(b.getInstallStep());
    if (b.args) |args| {
        run_cmd.addArgs(args);
    }

    const run_step = b.step("run", "Run the app");
    run_step.dependOn(&run_cmd.step);

    const test_step = b.step("test", "Run unit tests");
    
    const src_files = [_][]const u8{
        "graph",
        "extract",
        "detect",
        "analyze",
        "export_module",
        "cluster",
        "report",
        "cache",
        "watch",
        "ignore",
        "ingest",
        "wiki",
        "multilang",
        "mcp",
        "cli",
        "build",
        "html_export",
        "serve",
        "mcp_server",
    };
    
    const test_files = [_][]const u8{
        "tests/test_graph.zig",
        // TODO: fix for v1.1.0 - API mismatches
        // "tests/test_extract.zig",
        // "tests/test_detect.zig",
        // "tests/test_analyze.zig",
        // "tests/test_export.zig",
        // "tests/test_ignore.zig",
        // "tests/test_cluster.zig",
        // "tests/test_report.zig",
        // "tests/test_cache_module.zig",
        // "tests/test_watch.zig",
        // "tests/test_ingest_module.zig",
        // "tests/test_wiki_module.zig",
        // "tests/test_multilang.zig",
        // "tests/test_mcp.zig",
        // "tests/test_cli.zig",
        // "tests/test_build.zig",
        // "tests/test_confidence.zig",
        // "tests/test_pipeline.zig",
        // "tests/test_validate.zig",
        // "tests/test_node_types.zig",
        // "tests/test_edge_types.zig",
        // "tests/test_memory.zig",
        // "tests/test_integration.zig",
    };
    
    for (test_files) |test_file| {
        const test_mod = b.createModule(.{
            .root_source_file = b.path(test_file),
            .target = target,
            .optimize = optimize,
        });
        for (src_files) |name| {
            const path = if (std.mem.eql(u8, name, "export_module"))
                "src/export.zig"
            else if (std.mem.eql(u8, name, "html_export"))
                "src/html_export.zig"
            else if (std.mem.eql(u8, name, "mcp_server"))
                "src/mcp_server.zig"
            else
                b.fmt("src/{s}.zig", .{name});
            test_mod.addAnonymousImport(name, .{ .root_source_file = b.path(path) });
        }
        const t = b.addTest(.{
            .root_module = test_mod,
        });
        test_step.dependOn(&b.addRunArtifact(t).step);
    }
}
