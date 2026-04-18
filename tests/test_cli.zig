const std = @import("std");
const cli = @import("cli.zig");
const Allocator = std.mem.Allocator;

test "CliArgs initialization" {
    const args = cli.CliArgs.init();
    try std.testing.expectEqual(cli.Command.help, args.command);
    try std.testing.expectEqual(@as(u16, 8080), args.port);
}

test "parseArgs with help command" {
    const allocator = std.testing.allocator;
    const arg_strings = [_][]const u8{ "graphify", "help" };
    var arg_list: [2][]u8 = undefined;
    
    for (arg_strings, 0..) |arg, i| {
        arg_list[i] = try allocator.dupe(u8, arg);
    }
    
    const args = try cli.parseArgs(allocator, &arg_list);
    
    try std.testing.expectEqual(cli.Command.help, args.command);
    
    for (arg_list) |arg| {
        allocator.free(arg);
    }
}

test "parseArgs with analyze command" {
    const allocator = std.testing.allocator;
    const arg_strings = [_][]const u8{ "graphify", "analyze", "src/" };
    var arg_list: [3][]u8 = undefined;
    
    for (arg_strings, 0..) |arg, i| {
        arg_list[i] = try allocator.dupe(u8, arg);
    }
    
    const args = try cli.parseArgs(allocator, &arg_list);
    
    try std.testing.expectEqual(cli.Command.analyze, args.command);
    try std.testing.expectEqualStrings("src/", args.path);
    
    for (arg_list) |arg| {
        allocator.free(arg);
    }
}

test "parseArgs with export command and output option" {
    const allocator = std.testing.allocator;
    const arg_strings = [_][]const u8{ "graphify", "export", "-o", "output/", "src/" };
    var arg_list: [5][]u8 = undefined;
    
    for (arg_strings, 0..) |arg, i| {
        arg_list[i] = try allocator.dupe(u8, arg);
    }
    
    const args = try cli.parseArgs(allocator, &arg_list);
    
    try std.testing.expectEqual(cli.Command.export, args.command);
    try std.testing.expect(args.output != null);
    try std.testing.expectEqualStrings("output/", args.output.?);
    
    for (arg_list) |arg| {
        allocator.free(arg);
    }
}

test "parseArgs with serve command and port option" {
    const allocator = std.testing.allocator;
    const arg_strings = [_][]const u8{ "graphify", "serve", "-p", "3000" };
    var arg_list: [4][]u8 = undefined;
    
    for (arg_strings, 0..) |arg, i| {
        arg_list[i] = try allocator.dupe(u8, arg);
    }
    
    const args = try cli.parseArgs(allocator, &arg_list);
    
    try std.testing.expectEqual(cli.Command.serve, args.command);
    try std.testing.expectEqual(@as(u16, 3000), args.port);
    
    for (arg_list) |arg| {
        allocator.free(arg);
    }
}

test "parseArgs defaults to analyze for unknown command" {
    const allocator = std.testing.allocator;
    const arg_strings = [_][]const u8{ "graphify", "unknown", "src/" };
    var arg_list: [3][]u8 = undefined;
    
    for (arg_strings, 0..) |arg, i| {
        arg_list[i] = try allocator.dupe(u8, arg);
    }
    
    const args = try cli.parseArgs(allocator, &arg_list);
    
    try std.testing.expectEqual(cli.Command.analyze, args.command);
    
    for (arg_list) |arg| {
        allocator.free(arg);
    }
}
