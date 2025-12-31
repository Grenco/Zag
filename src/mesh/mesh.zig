const Math = @import("../math.zig");
const Vector3 = Math.Vector.Vector3;
const Vector3f = Math.Vector.Vector3f;
const std = @import("std");
const testing = std.testing;

const MeshInitError = error{
    IncorrectBufferSize,
};
pub const Mesh = struct {
    const Self = @This();
    vertices: []Vector3f,
    indices: ?[]Vector3(usize),

    pub fn init(vertices: []Vector3f, indices: ?[]Vector3(usize)) Self {
        return Self{ .vertices = vertices, .indices = indices };
    }

    pub fn fromVertexBuffer(buffer: []f32) !Self {
        if (buffer.len % 9 != 0) return MeshInitError.IncorrectBufferSize; // Must be xyz * 3 per face

        const vertex_count = buffer.len / 3;
        const vertices = @as([*]Vector3f, @ptrCast(@alignCast(buffer.ptr)))[0..vertex_count];

        return Mesh{ .vertices = vertices, .indices = null };
    }
};

test "fromVertexBuffer" {
    var buffer = [_]f32{ 1, 2, 3, 4, 5, 6, 7, 8, 9 };
    const mesh = try Mesh.fromVertexBuffer(&buffer);

    try testing.expectEqual(buffer[2], mesh.vertices[0].z);
}
