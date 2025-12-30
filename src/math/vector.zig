const std = @import("std");
const expect = std.testing.expect;

pub fn Vector3(T: type) type {
    return struct {
        const Self = @This();
        x: T,
        y: T,
        z: T,

        pub fn init(x: T, y: T, z: T) Self {
            return Self{
                .x = x,
                .y = y,
                .z = z,
            };
        }

        pub fn set(self: *Self, x: T, y: T, z: T) *Self {
            self.x = x;
            self.y = y;
            self.z = z;
            return self;
        }
    };
}

pub const Vector3f = Vector3(f32);
pub const Vector3d = Vector3(f64);
pub const Vector3i = Vector3(i32);

test "Initialises Correctly" {
    {
        const test_vector = Vector3(f32).init(1, 2, 3);
        try expect(test_vector.x == 1);
        try expect(test_vector.y == 2);
        try expect(test_vector.z == 3);
        try expect(@TypeOf(test_vector.x) == f32);
    }
    {
        const test_vector = Vector3d.init(1, 2, 3);
        try expect(test_vector.x == 1);
        try expect(test_vector.y == 2);
        try expect(test_vector.z == 3);
        try expect(@TypeOf(test_vector.x) == f64);
    }
    {
        const test_vector = Vector3i.init(1, 2, 3);
        try expect(test_vector.x == 1);
        try expect(test_vector.y == 2);
        try expect(test_vector.z == 3);
        try expect(@TypeOf(test_vector.x) == i32);
    }
}

test "set" {
    {
        var test_vector = Vector3f.init(1, 2, 3);
        const changed = test_vector.set(4, 5, 6);

        try expect(changed == &test_vector);
        try expect(test_vector.x == 4);
        try expect(test_vector.y == 5);
        try expect(test_vector.z == 6);
    }
}
