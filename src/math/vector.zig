const std = @import("std");
const expect = std.testing.expect;
const testing = std.testing;
const isNum = @import("../typeUtil.zig").isNum;

fn VecOps(comptime Self: type, comptime N: usize, comptime T: type) type {
    return struct {
        pub const len = N;
        pub const Scalar = T;

        /// Creates a vector from mixed sources (scalars, vectors, or combinations).
        ///
        /// Examples:
        ///   Vec3f.compose(1, 2, 3)                    // From scalars
        ///   Vec3f.compose(Vec2f.init(1, 2), 3)       // From vector + scalar
        ///   Vec2f.compose(Vec3f.init(1, 2, 3))       // Truncates larger vector
        ///   Vec4f.compose(1, Vec2f.init(2, 3), 4)    // Mixed sources
        pub fn compose(args: anytype) Self {
            var result: Self = undefined;
            comptime var i: usize = 0;

            inline for (args) |arg| {
                const ArgType = @TypeOf(arg);

                if (@typeInfo(ArgType) == .@"struct" and @hasField(ArgType, "items")) {
                    const items = arg.items;
                    inline for (items) |component| {
                        if (i < len) {
                            result.items[i] = component;
                            i += 1;
                        }
                    }
                } else if (isNum(ArgType)) {
                    if (i < len) {
                        result.items[i] = arg;
                        i += 1;
                    }
                }
            }

            if (i < len) {
                @compileError(std.fmt.comptimePrint("Expected at least {} components, got {}", .{ len, i }));
            }
            return result;
        }

        pub fn splat(value: T) Self {
            return Self{ .items = [_]T{value} ** N };
        }

        pub fn zero() Self {
            return Self.splat(0);
        }

        pub fn dot(self: Self, other: Self) T {
            var sum: T = 0;
            inline for (0..N) |i| {
                sum += self.items[i] * other.items[i];
            }
            return sum;
        }

        pub fn negate(self: Self) Self {
            return self.scale(-1);
        }

        pub fn add(self: Self, other: Self) Self {
            var result: Self = undefined;
            inline for (0..N) |i| {
                result.items[i] = self.items[i] + other.items[i];
            }
            return result;
        }

        pub fn sub(self: Self, other: Self) Self {
            return self.add(other.negate());
        }

        pub fn mul(self: Self, other: Self) Self {
            var result: Self = undefined;
            inline for (0..N) |i| {
                result.items[i] = self.items[i] * other.items[i];
            }
            return result;
        }

        pub fn div(self: Self, other: Self) Self {
            var result: Self = undefined;
            inline for (0..N) |i| {
                result.items[i] = self.items[i] / other.items[i];
            }
            return result;
        }

        pub fn scale(self: Self, scalar: T) Self {
            var result: Self = undefined;
            inline for (0..N) |i| {
                result.items[i] = self.items[i] * scalar;
            }
            return result;
        }

        pub fn divScalar(self: Self, scalar: T) Self {
            var result: Self = undefined;
            inline for (0..N) |i| {
                result.items[i] = self.items[i] / scalar;
            }
            return result;
        }

        pub fn lengthSq(self: Self) T {
            return self.dot(self);
        }

        pub fn length(self: Self) T {
            return std.math.sqrt(self.lengthSq());
        }

        pub fn distSq(self: Self, other: Self) T {
            return other.sub(self).lengthSq();
        }

        pub fn dist(self: Self, other: Self) T {
            return other.sub(self).length();
        }

        pub fn normalize(self: Self) Self {
            const l = self.length();
            if (l == 0) return self;
            return self.divScalar(l);
        }

        pub fn lerp(self: Self, other: Self, t: T) Self {
            return self.add(other.sub(self).scale(t));
        }

        pub fn eql(self: Self, other: Self) bool {
            return inline for (0..N) |i| {
                if (self.items[i] != other.items[i]) break false;
            } else true;
        }

        pub fn approxEql(self: Self, other: Self, epsilon: T) bool {
            return inline for (0..N) |i| {
                if (@abs(self.items[i] - other.items[i]) > epsilon) break false;
            } else true;
        }
    };
}

pub fn Vector(comptime N: usize, comptime T: type) type {
    if (!isNum(T)) {
        @compileError("Vector requires a numeric type, found " ++ @typeName(T));
    }

    if (N == 0) {
        @compileError("Vector size must be at least 1");
    }

    return struct {
        const Self = @This();
        items: [N]T,

        pub fn init(items: [N]T) Self {
            return Self{ .items = items };
        }

        const Ops = VecOps(Self, N, T);

        pub const len = Ops.len;
        pub const Scalar = Ops.Scalar;
        pub const compose = Ops.compose;
        pub const splat = Ops.splat;
        pub const zero = Ops.zero;
        pub const dot = Ops.dot;
        pub const negate = Ops.negate;
        pub const add = Ops.add;
        pub const sub = Ops.sub;
        pub const mul = Ops.mul;
        pub const div = Ops.div;
        pub const scale = Ops.scale;
        pub const divScalar = Ops.divScalar;
        pub const lengthSq = Ops.lengthSq;
        pub const length = Ops.length;
        pub const distSq = Ops.distSq;
        pub const dist = Ops.dist;
        pub const normalize = Ops.normalize;
        pub const lerp = Ops.lerp;
        pub const eql = Ops.eql;
        pub const approxEql = Ops.approxEql;

        pub fn set(self: *Self, idx: usize, value: T) void {
            if (idx > self.len) return;
            self.items[idx] = value;
        }
    };
}

pub fn Vec2(comptime T: type) type {
    if (!isNum(T)) {
        @compileError("Vector requires a numeric type, found" ++ @typeName(T));
    }

    return struct {
        const Self = @This();
        items: [2]T,

        const X_AXIS = Self.init(1, 0);
        const Y_AXIS = Self.init(0, 1);

        const Ops = VecOps(Self, 2, T);
        pub const len = Ops.len;
        pub const Scalar = Ops.Scalar;
        pub const compose = Ops.compose;
        pub const splat = Ops.splat;
        pub const zero = Ops.zero;
        pub const dot = Ops.dot;
        pub const negate = Ops.negate;
        pub const add = Ops.add;
        pub const sub = Ops.sub;
        pub const mul = Ops.mul;
        pub const div = Ops.div;
        pub const scale = Ops.scale;
        pub const divScalar = Ops.divScalar;
        pub const lengthSq = Ops.lengthSq;
        pub const length = Ops.length;
        pub const distSq = Ops.distSq;
        pub const dist = Ops.dist;
        pub const normalize = Ops.normalize;
        pub const lerp = Ops.lerp;
        pub const eql = Ops.eql;
        pub const approxEql = Ops.approxEql;

        pub fn init(vx: T, vy: T) Self {
            return Self{ .items = .{ vx, vy } };
        }

        pub fn x(self: Self) T {
            return self.items[0];
        }
        pub fn y(self: Self) T {
            return self.items[1];
        }

        pub fn setX(self: *Self, value: T) void {
            self.items[0] = value;
        }
        pub fn setY(self: *Self, value: T) void {
            self.items[1] = value;
        }
        pub fn set(self: *Self, vx: T, vy: T) void {
            self.setX(vx);
            self.setY(vy);
        }
    };
}

pub fn Vec3(comptime T: type) type {
    if (!isNum(T)) {
        @compileError("Vector requires a numeric type, found" ++ @typeName(T));
    }

    return struct {
        const Self = @This();
        items: [3]T,

        const X_AXIS = Self.init(1, 0, 0);
        const Y_AXIS = Self.init(0, 1, 0);
        const Z_AXIS = Self.init(0, 0, 1);

        const Ops = VecOps(Self, 3, T);

        pub const len = Ops.len;
        pub const Scalar = Ops.Scalar;
        pub const compose = Ops.compose;
        pub const splat = Ops.splat;
        pub const zero = Ops.zero;
        pub const dot = Ops.dot;
        pub const negate = Ops.negate;
        pub const add = Ops.add;
        pub const sub = Ops.sub;
        pub const mul = Ops.mul;
        pub const div = Ops.div;
        pub const scale = Ops.scale;
        pub const divScalar = Ops.divScalar;
        pub const lengthSq = Ops.lengthSq;
        pub const length = Ops.length;
        pub const distSq = Ops.distSq;
        pub const dist = Ops.dist;
        pub const normalize = Ops.normalize;
        pub const lerp = Ops.lerp;
        pub const eql = Ops.eql;
        pub const approxEql = Ops.approxEql;

        pub fn init(vx: T, vy: T, vz: T) Self {
            return Self{ .items = .{ vx, vy, vz } };
        }

        pub fn x(self: Self) T {
            return self.items[0];
        }
        pub fn y(self: Self) T {
            return self.items[1];
        }
        pub fn z(self: Self) T {
            return self.items[2];
        }

        pub fn setX(self: *Self, value: T) void {
            self.items[0] = value;
        }
        pub fn setY(self: *Self, value: T) void {
            self.items[1] = value;
        }
        pub fn setZ(self: *Self, value: T) void {
            self.items[2] = value;
        }
        pub fn set(self: *Self, vx: T, vy: T, vz: T) void {
            self.setX(vx);
            self.setY(vy);
            self.setZ(vz);
        }

        pub fn xy(self: Self) Vec2(T) {
            return Vec2(T).init(self.x(), self.y());
        }
        pub fn xz(self: Self) Vec2(T) {
            return Vec2(T).init(self.x(), self.z());
        }
        pub fn yx(self: Self) Vec2(T) {
            return Vec2(T).init(self.y(), self.x());
        }
        pub fn yz(self: Self) Vec2(T) {
            return Vec2(T).init(self.y(), self.z());
        }
        pub fn zx(self: Self) Vec2(T) {
            return Vec2(T).init(self.z(), self.x());
        }
        pub fn zy(self: Self) Vec2(T) {
            return Vec2(T).init(self.z(), self.y());
        }

        pub fn cross(self: Self, other: Self) Self {
            return Self.init(self.y() * other.z() - other.y() * self.z(), self.z() * other.x() - self.x() * other.z(), self.x() * other.y() - self.y() * other.x());
        }
    };
}

pub fn Vec4(comptime T: type) type {
    if (!isNum(T)) {
        @compileError("Vector requires a numeric type, found" ++ @typeName(T));
    }
    return struct {
        const Self = @This();
        items: [4]T,

        const X_AXIS = Self.init(1, 0, 0, 0);
        const Y_AXIS = Self.init(0, 1, 0, 0);
        const Z_AXIS = Self.init(0, 0, 1, 0);
        const W_AXIS = Self.init(0, 0, 0, 1);

        const Ops = VecOps(Self, 4, T);
        pub const len = Ops.len;
        pub const Scalar = Ops.Scalar;
        pub const compose = Ops.compose;
        pub const splat = Ops.splat;
        pub const zero = Ops.zero;
        pub const dot = Ops.dot;
        pub const negate = Ops.negate;
        pub const add = Ops.add;
        pub const sub = Ops.sub;
        pub const mul = Ops.mul;
        pub const div = Ops.div;
        pub const scale = Ops.scale;
        pub const divScalar = Ops.divScalar;
        pub const lengthSq = Ops.lengthSq;
        pub const length = Ops.length;
        pub const distSq = Ops.distSq;
        pub const dist = Ops.dist;
        pub const normalize = Ops.normalize;
        pub const lerp = Ops.lerp;
        pub const eql = Ops.eql;
        pub const approxEql = Ops.approxEql;

        pub fn init(vx: T, vy: T, vz: T, vw: T) Self {
            return Self{ .items = .{ vx, vy, vz, vw } };
        }

        // Component accessors
        pub fn x(self: Self) T {
            return self.items[0];
        }
        pub fn y(self: Self) T {
            return self.items[1];
        }
        pub fn z(self: Self) T {
            return self.items[2];
        }
        pub fn w(self: Self) T {
            return self.items[3];
        }

        pub fn setX(self: *Self, value: T) void {
            self.items[0] = value;
        }
        pub fn setY(self: *Self, value: T) void {
            self.items[1] = value;
        }
        pub fn setZ(self: *Self, value: T) void {
            self.items[2] = value;
        }
        pub fn setW(self: *Self, value: T) void {
            self.items[3] = value;
        }
        pub fn set(self: *Self, vx: T, vy: T, vz: T, vw: T) void {
            self.setX(vx);
            self.setY(vy);
            self.setZ(vz);
            self.setW(vw);
        }

        // 2-component swizzles
        pub fn xy(self: Self) Vec2(T) {
            return Vec2(T).init(self.x(), self.y());
        }
        pub fn xz(self: Self) Vec2(T) {
            return Vec2(T).init(self.x(), self.z());
        }
        pub fn xw(self: Self) Vec2(T) {
            return Vec2(T).init(self.x(), self.w());
        }
        pub fn yx(self: Self) Vec2(T) {
            return Vec2(T).init(self.y(), self.x());
        }
        pub fn yz(self: Self) Vec2(T) {
            return Vec2(T).init(self.y(), self.z());
        }
        pub fn yw(self: Self) Vec2(T) {
            return Vec2(T).init(self.y(), self.w());
        }
        pub fn zx(self: Self) Vec2(T) {
            return Vec2(T).init(self.z(), self.x());
        }
        pub fn zy(self: Self) Vec2(T) {
            return Vec2(T).init(self.z(), self.y());
        }
        pub fn zw(self: Self) Vec2(T) {
            return Vec2(T).init(self.z(), self.w());
        }
        pub fn wx(self: Self) Vec2(T) {
            return Vec2(T).init(self.w(), self.x());
        }
        pub fn wy(self: Self) Vec2(T) {
            return Vec2(T).init(self.w(), self.y());
        }
        pub fn wz(self: Self) Vec2(T) {
            return Vec2(T).init(self.w(), self.z());
        }

        // 3-component swizzles
        pub fn xyz(self: Self) Vec3(T) {
            return Vec3(T).init(self.x(), self.y(), self.z());
        }
        pub fn xyw(self: Self) Vec3(T) {
            return Vec3(T).init(self.x(), self.y(), self.w());
        }
        pub fn xzy(self: Self) Vec3(T) {
            return Vec3(T).init(self.x(), self.z(), self.y());
        }
        pub fn xzw(self: Self) Vec3(T) {
            return Vec3(T).init(self.x(), self.z(), self.w());
        }
        pub fn xwy(self: Self) Vec3(T) {
            return Vec3(T).init(self.x(), self.w(), self.y());
        }
        pub fn xwz(self: Self) Vec3(T) {
            return Vec3(T).init(self.x(), self.w(), self.z());
        }
        pub fn yxz(self: Self) Vec3(T) {
            return Vec3(T).init(self.y(), self.x(), self.z());
        }
        pub fn yxw(self: Self) Vec3(T) {
            return Vec3(T).init(self.y(), self.x(), self.w());
        }
        pub fn yzx(self: Self) Vec3(T) {
            return Vec3(T).init(self.y(), self.z(), self.x());
        }
        pub fn yzw(self: Self) Vec3(T) {
            return Vec3(T).init(self.y(), self.z(), self.w());
        }
        pub fn ywx(self: Self) Vec3(T) {
            return Vec3(T).init(self.y(), self.w(), self.x());
        }
        pub fn ywz(self: Self) Vec3(T) {
            return Vec3(T).init(self.y(), self.w(), self.z());
        }
        pub fn zxy(self: Self) Vec3(T) {
            return Vec3(T).init(self.z(), self.x(), self.y());
        }
        pub fn zxw(self: Self) Vec3(T) {
            return Vec3(T).init(self.z(), self.x(), self.w());
        }
        pub fn zyx(self: Self) Vec3(T) {
            return Vec3(T).init(self.z(), self.y(), self.x());
        }
        pub fn zyw(self: Self) Vec3(T) {
            return Vec3(T).init(self.z(), self.y(), self.w());
        }
        pub fn zwx(self: Self) Vec3(T) {
            return Vec3(T).init(self.z(), self.w(), self.x());
        }
        pub fn zwy(self: Self) Vec3(T) {
            return Vec3(T).init(self.z(), self.w(), self.y());
        }
        pub fn wxy(self: Self) Vec3(T) {
            return Vec3(T).init(self.w(), self.x(), self.y());
        }
        pub fn wxz(self: Self) Vec3(T) {
            return Vec3(T).init(self.w(), self.x(), self.z());
        }
        pub fn wyx(self: Self) Vec3(T) {
            return Vec3(T).init(self.w(), self.y(), self.x());
        }
        pub fn wyz(self: Self) Vec3(T) {
            return Vec3(T).init(self.w(), self.y(), self.z());
        }
        pub fn wzx(self: Self) Vec3(T) {
            return Vec3(T).init(self.w(), self.z(), self.x());
        }
        pub fn wzy(self: Self) Vec3(T) {
            return Vec3(T).init(self.w(), self.z(), self.y());
        }
    };
}

pub const Vec2f = Vec2(f32);
pub const Vec2d = Vec2(f64);
pub const Vec2i = Vec2(i32);

pub const Vec3f = Vec3(f32);
pub const Vec3d = Vec3(f64);
pub const Vec3i = Vec3(i32);

pub const Vec4f = Vec4(f32);
pub const Vec4d = Vec4(f64);
pub const Vec4i = Vec4(i32);

test "Initialises Correctly" {
    {
        const test_vector = Vec3(f32).init(1, 2, 3);
        try testing.expectEqual(1, test_vector.x());
        try testing.expectEqual(2, test_vector.y());
        try testing.expectEqual(3, test_vector.z());
        try testing.expectEqual(f32, @TypeOf(test_vector.x()));
    }
    {
        const test_vector = Vec3d.init(1, 2, 3);
        try testing.expectEqual(1, test_vector.x());
        try testing.expectEqual(2, test_vector.y());
        try testing.expectEqual(3, test_vector.z());
        try testing.expectEqual(f64, @TypeOf(test_vector.x()));
    }
    {
        const test_vector = Vec3i.init(1, 2, 3);
        try testing.expectEqual(1, test_vector.x());
        try testing.expectEqual(2, test_vector.y());
        try testing.expectEqual(3, test_vector.z());
        try testing.expectEqual(i32, @TypeOf(test_vector.x()));
    }
    {
        const test_vector = Vec3(u32).init(1, 2, 3);
        try testing.expectEqual(1, test_vector.x());
        try testing.expectEqual(2, test_vector.y());
        try testing.expectEqual(3, test_vector.z());
        try testing.expectEqual(u32, @TypeOf(test_vector.x()));
    }
}

test "set" {
    var test_vector = Vec3f.init(1, 2, 3);
    test_vector.set(4, 5, 6);

    try testing.expectEqual(4, test_vector.x());
    try testing.expectEqual(5, test_vector.y());
    try testing.expectEqual(6, test_vector.z());
}

test "zero" {
    const v = Vec3f.zero();

    try testing.expectEqual(0, v.x());
    try testing.expectEqual(0, v.y());
    try testing.expectEqual(0, v.z());
}

test "negate" {
    const v = Vec3f.init(1, -2, 3);
    const result = v.negate();

    try testing.expectEqual(-1, result.x());
    try testing.expectEqual(2, result.y());
    try testing.expectEqual(-3, result.z());
    // Original unchanged
    try testing.expectEqual(1, v.x());
    try testing.expectEqual(-2, v.y());
    try testing.expectEqual(3, v.z());
}

test "normalize" {
    const v = Vec3f.init(1, 1, 1);
    const result = v.normalize();

    try testing.expectApproxEqAbs(0.577, result.x(), 0.001);
    try testing.expectApproxEqAbs(0.577, result.y(), 0.001);
    try testing.expectApproxEqAbs(0.577, result.z(), 0.001);
    // Original unchanged
    try testing.expectEqual(1, v.x());
    try testing.expectEqual(1, v.y());
    try testing.expectEqual(1, v.z());
}

test "add" {
    const v1 = Vec3f.init(1, 2, 3);
    const v2 = Vec3f.init(4, 5, 6);
    const result = v1.add(v2);

    try testing.expectEqual(5, result.x());
    try testing.expectEqual(7, result.y());
    try testing.expectEqual(9, result.z());
}

test "sub" {
    const v1 = Vec3f.init(10, 8, 6);
    const v2 = Vec3f.init(4, 3, 2);
    const result = v1.sub(v2);

    try testing.expectEqual(6, result.x());
    try testing.expectEqual(5, result.y());
    try testing.expectEqual(4, result.z());
}

test "mul" {
    const v1 = Vec3f.init(2, 3, 4);
    const v2 = Vec3f.init(5, 6, 7);
    const result = v1.mul(v2);

    try testing.expectEqual(10, result.x());
    try testing.expectEqual(18, result.y());
    try testing.expectEqual(28, result.z());
}

test "div" {
    const v1 = Vec3f.init(20, 15, 12);
    const v2 = Vec3f.init(4, 3, 2);
    const result = v1.div(v2);

    try testing.expectEqual(5, result.x());
    try testing.expectEqual(5, result.y());
    try testing.expectEqual(6, result.z());
}

test "scale" {
    const v = Vec3f.init(2, 3, 4);
    const result = v.scale(3);

    try testing.expectEqual(6, result.x());
    try testing.expectEqual(9, result.y());
    try testing.expectEqual(12, result.z());
}

test "divScalar" {
    const v = Vec3f.init(12, 18, 24);
    const result = v.divScalar(3);

    try testing.expectEqual(4, result.x());
    try testing.expectEqual(6, result.y());
    try testing.expectEqual(8, result.z());
}

test "dot" {
    const v1 = Vec3f.init(1, 2, 3);
    const v2 = Vec3f.init(4, 5, 6);
    const result = v1.dot(v2);

    try testing.expectEqual(32, result); // 1*4 + 2*5 + 3*6 = 4 + 10 + 18 = 32
}

test "lengthSq" {
    const v = Vec3f.init(3, 4, 0);
    const result = v.lengthSq();

    try testing.expectEqual(25, result); // 3^2 + 4^2 + 0^2 = 9 + 16 = 25
}

test "length" {
    const v = Vec3f.init(3, 4, 0);
    const result = v.length();

    try testing.expectEqual(5, result); // sqrt(25) = 5
}

test "distSq" {
    const v1 = Vec3f.init(1, 2, 3);
    const v2 = Vec3f.init(4, 6, 3);
    const result = v1.distSq(v2);

    try testing.expectEqual(25, result); // (4-1)^2 + (6-2)^2 + (3-3)^2 = 9 + 16 + 0 = 25
}

test "dist" {
    const v1 = Vec3f.init(1, 2, 3);
    const v2 = Vec3f.init(4, 6, 3);
    const result = v1.dist(v2);

    try testing.expectEqual(5, result); // sqrt(25) = 5
}

test "cross" {
    const v1 = Vec3f.init(1, 0, 0);
    const v2 = Vec3f.init(0, 1, 0);
    const result = v1.cross(v2);

    try testing.expectEqual(0, result.x());
    try testing.expectEqual(0, result.y());
    try testing.expectEqual(1, result.z());

    // Test with non-unit vectors
    const v3 = Vec3f.init(3, -3, 1);
    const v4 = Vec3f.init(4, 9, 2);
    const result2 = v3.cross(v4);

    try testing.expectEqual(-15, result2.x());
    try testing.expectEqual(-2, result2.y());
    try testing.expectEqual(39, result2.z());
}

test "lerp" {
    const v1 = Vec3f.init(0, 0, 0);
    const v2 = Vec3f.init(10, 20, 30);

    const result_0 = v1.lerp(v2, 0);
    try testing.expectEqual(0, result_0.x());
    try testing.expectEqual(0, result_0.y());
    try testing.expectEqual(0, result_0.z());

    const result_half = v1.lerp(v2, 0.5);
    try testing.expectEqual(5, result_half.x());
    try testing.expectEqual(10, result_half.y());
    try testing.expectEqual(15, result_half.z());

    const result_1 = v1.lerp(v2, 1);
    try testing.expectEqual(10, result_1.x());
    try testing.expectEqual(20, result_1.y());
    try testing.expectEqual(30, result_1.z());
}

test "eql" {
    const v1 = Vec3f.init(1, 2, 3);
    const v2 = Vec3f.init(1, 2, 3);
    const v3 = Vec3f.init(1, 2, 3.0001);

    try testing.expect(v1.eql(v2));
    try testing.expect(!v1.eql(v3));
}

test "approxEql" {
    const v1 = Vec3f.init(1, 2, 3);
    const v2 = Vec3f.init(1.0001, 2.0001, 3.0001);
    const v3 = Vec3f.init(1.1, 2.1, 3.1);

    try testing.expect(v1.approxEql(v2, 0.001));
    try testing.expect(!v1.approxEql(v3, 0.01));
    try testing.expect(v1.approxEql(v3, 0.2));
}

test "splat" {
    const v = Vec3f.splat(5);

    try testing.expectEqual(5, v.x());
    try testing.expectEqual(5, v.y());
    try testing.expectEqual(5, v.z());
}

// Vec2 tests
test "Vec2 init and accessors" {
    const v = Vec2f.init(3, 4);

    try testing.expectEqual(3, v.x());
    try testing.expectEqual(4, v.y());
}

test "Vec2 operations" {
    const v1 = Vec2f.init(1, 2);
    const v2 = Vec2f.init(3, 4);

    const add_result = v1.add(v2);
    try testing.expectEqual(4, add_result.x());
    try testing.expectEqual(6, add_result.y());

    const sub_result = v1.sub(v2);
    try testing.expectEqual(-2, sub_result.x());
    try testing.expectEqual(-2, sub_result.y());

    const dot_result = v1.dot(v2);
    try testing.expectEqual(11, dot_result); // 1*3 + 2*4 = 11
}

test "Vec2 length" {
    const v = Vec2f.init(3, 4);

    try testing.expectEqual(25, v.lengthSq());
    try testing.expectEqual(5, v.length());
}

test "Vec2 normalize" {
    const v = Vec2f.init(3, 4);
    const normalized = v.normalize();

    try testing.expectApproxEqAbs(0.6, normalized.x(), 0.001);
    try testing.expectApproxEqAbs(0.8, normalized.y(), 0.001);
}

test "Vec2 set" {
    var v = Vec2f.init(1, 2);
    _ = v.set(5, 6);

    try testing.expectEqual(5, v.x());
    try testing.expectEqual(6, v.y());
}

// Vec4 tests
test "Vec4 init and accessors" {
    const v = Vec4f.init(1, 2, 3, 4);

    try testing.expectEqual(1, v.x());
    try testing.expectEqual(2, v.y());
    try testing.expectEqual(3, v.z());
    try testing.expectEqual(4, v.w());
}

test "Vec4 operations" {
    const v1 = Vec4f.init(1, 2, 3, 4);
    const v2 = Vec4f.init(5, 6, 7, 8);

    const add_result = v1.add(v2);
    try testing.expectEqual(6, add_result.x());
    try testing.expectEqual(8, add_result.y());
    try testing.expectEqual(10, add_result.z());
    try testing.expectEqual(12, add_result.w());

    const dot_result = v1.dot(v2);
    try testing.expectEqual(70, dot_result); // 1*5 + 2*6 + 3*7 + 4*8 = 70
}

test "Vec4 swizzles" {
    const v = Vec4f.init(1, 2, 3, 4);

    const xy = v.xy();
    try testing.expectEqual(1, xy.x());
    try testing.expectEqual(2, xy.y());

    const zw = v.zw();
    try testing.expectEqual(3, zw.x());
    try testing.expectEqual(4, zw.y());

    const xyz = v.xyz();
    try testing.expectEqual(1, xyz.x());
    try testing.expectEqual(2, xyz.y());
    try testing.expectEqual(3, xyz.z());

    const wzy = v.wzy();
    try testing.expectEqual(4, wzy.x());
    try testing.expectEqual(3, wzy.y());
    try testing.expectEqual(2, wzy.z());
}

test "Vec3 swizzles" {
    const v = Vec3f.init(1, 2, 3);

    const xy = v.xy();
    try testing.expectEqual(1, xy.x());
    try testing.expectEqual(2, xy.y());

    const yz = v.yz();
    try testing.expectEqual(2, yz.x());
    try testing.expectEqual(3, yz.y());

    const zx = v.zx();
    try testing.expectEqual(3, zx.x());
    try testing.expectEqual(1, zx.y());
}

// Generic Vec(N, T) tests
test "Vec generic N-dimensional" {
    const Vec5f = Vector(5, f32);
    const v1 = Vec5f.init(.{ 1, 2, 3, 4, 5 });
    const v2 = Vec5f.init(.{ 5, 4, 3, 2, 1 });

    try testing.expectEqual(5, Vec5f.len);
    try testing.expectEqual(f32, Vec5f.Scalar);

    const add_result = v1.add(v2);
    try testing.expectEqual(6, add_result.items[0]);
    try testing.expectEqual(6, add_result.items[1]);
    try testing.expectEqual(6, add_result.items[2]);

    const dot_result = v1.dot(v2);
    try testing.expectEqual(35, dot_result); // 1*5 + 2*4 + 3*3 + 4*2 + 5*1 = 35
}

test "Vec zero and splat" {
    const Vec5f = Vector(5, f32);

    const zero = Vec5f.zero();
    for (zero.items) |item| {
        try testing.expectEqual(0, item);
    }

    const splat = Vec5f.splat(7);
    for (splat.items) |item| {
        try testing.expectEqual(7, item);
    }
}

test "Vec distance functions" {
    const v1 = Vec3f.init(0, 0, 0);
    const v2 = Vec3f.init(3, 4, 0);

    try testing.expectEqual(25, v1.distSq(v2));
    try testing.expectEqual(5, v1.dist(v2));
}

test "Vec normalize handles zero vector" {
    const v = Vec3f.zero();
    const normalized = v.normalize();

    try testing.expectEqual(0, normalized.x());
    try testing.expectEqual(0, normalized.y());
    try testing.expectEqual(0, normalized.z());
}

test "Vec setX setY setZ" {
    var v = Vec3f.init(1, 2, 3);

    v.setX(10);
    try testing.expectEqual(10, v.x());
    try testing.expectEqual(2, v.y());
    try testing.expectEqual(3, v.z());

    v.setY(20);
    try testing.expectEqual(10, v.x());
    try testing.expectEqual(20, v.y());
    try testing.expectEqual(3, v.z());

    v.setZ(30);
    try testing.expectEqual(10, v.x());
    try testing.expectEqual(20, v.y());
    try testing.expectEqual(30, v.z());
}

test "compose from scalars" {
    const v = Vec3f.compose(.{ 1, 2, 3 });

    try testing.expectEqual(1, v.x());
    try testing.expectEqual(2, v.y());
    try testing.expectEqual(3, v.z());
}

test "compose from smaller vectors" {
    const v2 = Vec2f.init(1, 2);
    const v3 = Vec3f.compose(.{ v2, 3 });

    try testing.expectEqual(1, v3.x());
    try testing.expectEqual(2, v3.y());
    try testing.expectEqual(3, v3.z());
}

test "compose truncates larger vectors" {
    const v3 = Vec3f.init(1, 2, 3);
    const v2 = Vec2f.compose(.{v3});

    try testing.expectEqual(1, v2.x());
    try testing.expectEqual(2, v2.y());
}

test "compose from mixed sources" {
    const v2 = Vec2f.init(2, 3);
    const v4 = Vec4f.compose(.{ 1, v2, 4 });

    try testing.expectEqual(1, v4.x());
    try testing.expectEqual(2, v4.y());
    try testing.expectEqual(3, v4.z());
    try testing.expectEqual(4, v4.w());
}

test "compose from multiple vectors" {
    const v2a = Vec2f.init(1, 2);
    const v2b = Vec2f.init(3, 4);
    const v4 = Vec4f.compose(.{ v2a, v2b });

    try testing.expectEqual(1, v4.x());
    try testing.expectEqual(2, v4.y());
    try testing.expectEqual(3, v4.z());
    try testing.expectEqual(4, v4.w());
}

test "compose equivalent to init" {
    const v_init = Vec3f.init(1, 2, 3);
    const v_compose = Vec3f.compose(.{ 1, 2, 3 });

    try testing.expect(v_init.eql(v_compose));
}

test "compose with generic vectors" {
    const Vec5f = Vector(5, f32);
    const v2 = Vec2f.init(1, 2);
    const v3 = Vec3f.init(3, 4, 5);
    const v5 = Vec5f.compose(.{ v2, v3 });

    try testing.expectEqual(1, v5.items[0]);
    try testing.expectEqual(2, v5.items[1]);
    try testing.expectEqual(3, v5.items[2]);
    try testing.expectEqual(4, v5.items[3]);
    try testing.expectEqual(5, v5.items[4]);
}
