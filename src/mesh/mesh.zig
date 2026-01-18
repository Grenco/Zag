const Math = @import("../math.zig");
const Vector = Math.Vector.Vector;
const Vec3 = Math.Vector.Vec3;

const std = @import("std");
const testing = std.testing;
const Allocator = std.mem.Allocator;

const MeshInitError = error{
    IncorrectBufferSize,
};
pub const Mesh = struct {
    const Self = @This();
    vertices: []Vec3,
    indices: ?[]Vector(3, usize),

    pub fn init(vertices: []Vec3, indices: ?[]Vector(3, usize)) Self {
        return Self{ .vertices = vertices, .indices = indices };
    }

    pub fn fromVertexBuffer(buffer: []f32) !Self {
        if (buffer.len % 9 != 0) return MeshInitError.IncorrectBufferSize; // Must be xyz * 3 per face

        const vertex_count = buffer.len / 3;
        const vertices = @as([*]Vec3, @ptrCast(@alignCast(buffer.ptr)))[0..vertex_count];

        return Mesh{ .vertices = vertices, .indices = null };
    }

    pub fn fromVertexBufferAlloc(allocator: Allocator, buffer: []f32) !Self {
        if (buffer.len % 9 != 0) return MeshInitError.IncorrectBufferSize; // Must be xyz * 3 per face

        const vertex_count = buffer.len / 3;
        const vertices = try allocator.alloc(Vec3, vertex_count);

        for (0..vertex_count) |i| {
            vertices[i] = Vec3.init(.{ buffer[i * 3], buffer[i * 3 + 1], buffer[i * 3 + 2] });
        }

        return Self{ .vertices = vertices, .indices = null };
    }

    pub fn deinit(self: *Self, allocator: Allocator) void {
        allocator.free(self.vertices);
        if (self.indices) |indices| allocator.free(indices);
    }
};

test "fromVertexBuffer" {
    var buffer = [_]f32{ 1, 2, 3, 4, 5, 6, 7, 8, 9 };
    const mesh = try Mesh.fromVertexBuffer(&buffer);

    try testing.expectEqual(buffer[2], mesh.vertices[0].z());
}
