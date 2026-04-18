const std = @import("std");
const Allocator = std.mem.Allocator;
const net = std.net;

pub const Server = struct {
    address: net.Address,
    allocator: Allocator,
    
    pub fn init(allocator: Allocator, port: u16) Server {
        return Server{
            .address = net.Address.parseIp("127.0.0.1", port) catch unreachable,
            .allocator = allocator,
        };
    }
    
    pub fn start(_: *Server) !void {
    std.debug.print("Error: serve command not yet implemented\n", .{});
    return error.NotImplemented;
}
    
    fn handleConnection(_: *Server, connection: net.Server.Connection) !void {
        var buffer: [1024]u8 = undefined;
        _ = try connection.stream.read(&buffer);

        // Simple HTTP response
        const response = "HTTP/1.1 200 OK\r\nContent-Type: text/html\r\n\r\n<html><body>Graphify Server Running</body></html>";
        try connection.stream.writeAll(response);
    }
};
