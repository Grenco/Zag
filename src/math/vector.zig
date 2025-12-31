const std = @import("std");
const expect = std.testing.expect;
const testing = std.testing;

pub fn Vector3(comptime T: type) type {
    const type_info = @typeInfo(T);
    if (type_info != .int and type_info != .float and type_info != .comptime_int and type_info != .comptime_float) {
        @compileError("Vector3 requires a numeric type, found" ++ @typeName(T));
    }

    return struct {
        const Self = @This();
        x: T,
        y: T,
        z: T,

        const X_AXIS = Self{ .x = 1, .y = 0, .z = 0 };
        const Y_AXIS = Self{ .x = 0, .y = 1, .z = 0 };
        const Z_AXIS = Self{ .x = 0, .y = 0, .z = 1 };

        pub fn init(x: T, y: T, z: T) Self {
            return Self{
                .x = x,
                .y = y,
                .z = z,
            };
        }

        pub fn zero() Self {
            return Self{
                .x = 0,
                .y = 0,
                .z = 0,
            };
        }

        pub fn set(self: *Self, x: T, y: T, z: T) *Self {
            self.x = x;
            self.y = y;
            self.z = z;
            return self;
        }

        pub fn negate(self: *Self) *Self {
            self.x = -self.x;
            self.y = -self.y;
            self.z = -self.z;
            return self;
        }

        pub fn negated(self: Self) Self {
            return Self.init(-self.x, -self.y, -self.z);
        }

        pub fn normalize(self: *Self) *Self {
            const l = self.length();
            self.x /= l;
            self.y /= l;
            self.z /= l;
            return self;
        }

        pub fn normalized(self: Self) Self {
            const l = self.length();
            return Self{
                .x = self.x / l,
                .y = self.y / l,
                .z = self.z / l,
            };
        }

        pub fn add(self: Self, other: Self) Self {
            return Self.init(self.x + other.x, self.y + other.y, self.z + other.z);
        }

        pub fn sub(self: Self, other: Self) Self {
            return Self.init(self.x - other.x, self.y - other.y, self.z - other.z);
        }

        pub fn mul(self: Self, other: Self) Self {
            return Self.init(self.x * other.x, self.y * other.y, self.z * other.z);
        }

        pub fn div(self: Self, other: Self) Self {
            return Self.init(self.x / other.x, self.y / other.y, self.z / other.z);
        }

        pub fn scale(self: Self, v: T) Self {
            return Self.init(self.x * v, self.y * v, self.z * v);
        }

        pub fn divScalar(self: Self, v: T) Self {
            return Self.init(self.x / v, self.y / v, self.z / v);
        }

        pub fn dot(self: Self, other: Self) T {
            return self.x * other.x + self.y * other.y + self.z * other.z;
        }

        pub fn lengthSq(self: Self) T {
            return std.math.pow(T, self.x, 2) + std.math.pow(T, self.y, 2) + std.math.pow(T, self.z, 2);
        }

        pub fn length(self: Self) T {
            return std.math.sqrt(self.lengthSq());
        }

        pub fn distSq(self: Self, other: Self) T {
            return self.sub(other).lengthSq();
        }

        pub fn dist(self: Self, other: Self) T {
            return self.sub(other).length();
        }

        pub fn cross(self: Self, other: Self) Self {
            return Self.init(self.y * other.z - other.y * self.z, self.z * other.x - self.x * other.z, self.x * other.y - self.y * other.x);
        }

        pub fn lerp(self: Self, other: Self, t: f32) Self {
            return self.add(other.sub(self).scale(t));
        }
    };
}

pub const Vector3f = Vector3(f32);
pub const Vector3d = Vector3(f64);
pub const Vector3i = Vector3(i32);

test "Initialises Correctly" {
    {
        const test_vector = Vector3(f32).init(1, 2, 3);
        try testing.expectEqual(1, test_vector.x);
        try testing.expectEqual(2, test_vector.y);
        try testing.expectEqual(3, test_vector.z);
        try testing.expectEqual(f32, @TypeOf(test_vector.x));
    }
    {
        const test_vector = Vector3d.init(1, 2, 3);
        try testing.expectEqual(1, test_vector.x);
        try testing.expectEqual(2, test_vector.y);
        try testing.expectEqual(3, test_vector.z);
        try testing.expectEqual(f64, @TypeOf(test_vector.x));
    }
    {
        const test_vector = Vector3i.init(1, 2, 3);
        try testing.expectEqual(1, test_vector.x);
        try testing.expectEqual(2, test_vector.y);
        try testing.expectEqual(3, test_vector.z);
        try testing.expectEqual(i32, @TypeOf(test_vector.x));
    }
    {
        const test_vector = Vector3(u32).init(1, 2, 3);
        try testing.expectEqual(1, test_vector.x);
        try testing.expectEqual(2, test_vector.y);
        try testing.expectEqual(3, test_vector.z);
        try testing.expectEqual(u32, @TypeOf(test_vector.x));
    }
}

test "set" {
    var test_vector = Vector3f.init(1, 2, 3);
    const changed = test_vector.set(4, 5, 6);

    try expect(changed == &test_vector);
    try testing.expectEqual(4, test_vector.x);
    try testing.expectEqual(5, test_vector.y);
    try testing.expectEqual(6, test_vector.z);
}

test "zero" {
    const v = Vector3f.zero();

    try testing.expectEqual(0, v.x);
    try testing.expectEqual(0, v.y);
    try testing.expectEqual(0, v.z);
}

test "negate" {
    var v = Vector3f.init(1, -2, 3);
    const result = v.negate();

    try expect(result == &v);
    try testing.expectEqual(-1, v.x);
    try testing.expectEqual(2, v.y);
    try testing.expectEqual(-3, v.z);
}

test "negated" {
    const v = Vector3f.init(1, -2, 3);
    const result = v.negated();

    try testing.expectEqual(-1, result.x);
    try testing.expectEqual(2, result.y);
    try testing.expectEqual(-3, result.z);
    // Original unchanged
    try testing.expectEqual(1, v.x);
    try testing.expectEqual(-2, v.y);
    try testing.expectEqual(3, v.z);
}

test "normalize" {
    var v = Vector3f.init(1, 1, 1);
    const result = v.normalize();

    try expect(result == &v);
    try testing.expectApproxEqAbs(0.577, v.x, 0.001);
    try testing.expectApproxEqAbs(0.577, v.y, 0.001);
    try testing.expectApproxEqAbs(0.577, v.z, 0.001);
}

test "normalized" {
    var v = Vector3f.init(1, 1, 1);
    const result = v.normalized();

    try testing.expectApproxEqAbs(0.577, result.x, 0.001);
    try testing.expectApproxEqAbs(0.577, result.y, 0.001);
    try testing.expectApproxEqAbs(0.577, result.z, 0.001);
    // Original unchanged
    try testing.expectEqual(1, v.x);
    try testing.expectEqual(1, v.y);
    try testing.expectEqual(1, v.z);
}

test "add" {
    const v1 = Vector3f.init(1, 2, 3);
    const v2 = Vector3f.init(4, 5, 6);
    const result = v1.add(v2);

    try testing.expectEqual(5, result.x);
    try testing.expectEqual(7, result.y);
    try testing.expectEqual(9, result.z);
}

test "sub" {
    const v1 = Vector3f.init(10, 8, 6);
    const v2 = Vector3f.init(4, 3, 2);
    const result = v1.sub(v2);

    try testing.expectEqual(6, result.x);
    try testing.expectEqual(5, result.y);
    try testing.expectEqual(4, result.z);
}

test "mul" {
    const v1 = Vector3f.init(2, 3, 4);
    const v2 = Vector3f.init(5, 6, 7);
    const result = v1.mul(v2);

    try testing.expectEqual(10, result.x);
    try testing.expectEqual(18, result.y);
    try testing.expectEqual(28, result.z);
}

test "div" {
    const v1 = Vector3f.init(20, 15, 12);
    const v2 = Vector3f.init(4, 3, 2);
    const result = v1.div(v2);

    try testing.expectEqual(5, result.x);
    try testing.expectEqual(5, result.y);
    try testing.expectEqual(6, result.z);
}

test "scale" {
    const v = Vector3f.init(2, 3, 4);
    const result = v.scale(3);

    try testing.expectEqual(6, result.x);
    try testing.expectEqual(9, result.y);
    try testing.expectEqual(12, result.z);
}

test "divScalar" {
    const v = Vector3f.init(12, 18, 24);
    const result = v.divScalar(3);

    try testing.expectEqual(4, result.x);
    try testing.expectEqual(6, result.y);
    try testing.expectEqual(8, result.z);
}

test "dot" {
    const v1 = Vector3f.init(1, 2, 3);
    const v2 = Vector3f.init(4, 5, 6);
    const result = v1.dot(v2);

    try testing.expectEqual(32, result); // 1*4 + 2*5 + 3*6 = 4 + 10 + 18 = 32
}

test "lengthSq" {
    const v = Vector3f.init(3, 4, 0);
    const result = v.lengthSq();

    try testing.expectEqual(25, result); // 3^2 + 4^2 + 0^2 = 9 + 16 = 25
}

test "length" {
    const v = Vector3f.init(3, 4, 0);
    const result = v.length();

    try testing.expectEqual(5, result); // sqrt(25) = 5
}

test "distSq" {
    const v1 = Vector3f.init(1, 2, 3);
    const v2 = Vector3f.init(4, 6, 3);
    const result = v1.distSq(v2);

    try testing.expectEqual(25, result); // (4-1)^2 + (6-2)^2 + (3-3)^2 = 9 + 16 + 0 = 25
}

test "dist" {
    const v1 = Vector3f.init(1, 2, 3);
    const v2 = Vector3f.init(4, 6, 3);
    const result = v1.dist(v2);

    try testing.expectEqual(5, result); // sqrt(25) = 5
}

test "cross" {
    const v1 = Vector3f.init(1, 0, 0);
    const v2 = Vector3f.init(0, 1, 0);
    const result = v1.cross(v2);

    try testing.expectEqual(0, result.x);
    try testing.expectEqual(0, result.y);
    try testing.expectEqual(1, result.z);

    // Test with non-unit vectors
    const v3 = Vector3f.init(3, -3, 1);
    const v4 = Vector3f.init(4, 9, 2);
    const result2 = v3.cross(v4);

    try testing.expectEqual(-15, result2.x);
    try testing.expectEqual(-2, result2.y);
    try testing.expectEqual(39, result2.z);
}

test "lerp" {
    const v1 = Vector3f.init(0, 0, 0);
    const v2 = Vector3f.init(10, 20, 30);

    const result_0 = v1.lerp(v2, 0);
    try testing.expectEqual(0, result_0.x);
    try testing.expectEqual(0, result_0.y);
    try testing.expectEqual(0, result_0.z);

    const result_half = v1.lerp(v2, 0.5);
    try testing.expectEqual(5, result_half.x);
    try testing.expectEqual(10, result_half.y);
    try testing.expectEqual(15, result_half.z);

    const result_1 = v1.lerp(v2, 1);
    try testing.expectEqual(10, result_1.x);
    try testing.expectEqual(20, result_1.y);
    try testing.expectEqual(30, result_1.z);
}
