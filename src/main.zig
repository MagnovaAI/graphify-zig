const std = @import("std");

const cli = @import("cli.zig");

pub fn main() !void {
    const allocator = std.heap.page_allocator;

    const args = try std.process.argsAlloc(allocator);
    defer std.process.argsFree(allocator, args);
    
    const cli_args = try cli.parseArgs(allocator, args);
    try cli.runCommand(allocator, cli_args);
}
