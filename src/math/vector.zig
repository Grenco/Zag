const std = @import("std");
const testing = std.testing;
const isNum = @import("../typeUtil.zig").isNum;

pub fn Vector(comptime N: usize, comptime T: type) type {
    if (N == 0) @compileError("Vector size must be at least 1");

    if (!isNum(T)) {
        @compileError("Vector requires a numeric type");
    }

    return struct {
        const Self = @This();
        pub const len = N;
        pub const Scalar = T;

        v: @Vector(N, T),

        pub fn init(values: [N]T) Self {
            return .{ .v = values };
        }

        pub fn splat(value: T) Self {
            return .{ .v = @splat(value) };
        }

        pub fn zero() Self {
            return splat(0);
        }

        pub fn compose(args: anytype) Self {
            var result: [N]T = undefined;
            comptime var i: usize = 0;

            inline for (args) |arg| {
                const ArgType = @TypeOf(arg);

                if (@typeInfo(ArgType) == .@"struct" and @hasField(ArgType, "v")) {
                    const items = arg.v;
                    const arg_len = @typeInfo(@TypeOf(items)).vector.len;
                    inline for (0..arg_len) |j| {
                        if (i < N) {
                            result[i] = items[j];
                            i += 1;
                        }
                    }
                } else if (isNum(ArgType)) {
                    if (i < N) {
                        result[i] = arg;
                        i += 1;
                    }
                }
            }

            if (i < N) {
                @compileError(std.fmt.comptimePrint("Expected at least {} components, got {}", .{ N, i }));
            }
            return .{ .v = result };
        }

        pub fn get(self: Self, index: usize) T {
            return self.v[index];
        }

        pub fn set(self: *Self, index: usize, value: T) void {
            self.v[index] = value;
        }

        pub fn toArray(self: Self) [N]T {
            var arr: [N]T = undefined;
            inline for (0..N) |i| {
                arr[i] = self.v[i];
            }
            return arr;
        }

        pub fn x(self: Self) T {
            return self.v[0];
        }

        pub fn y(self: Self) T {
            if (N < 2) @compileError("y() requires at least 2 dimensions");
            return self.v[1];
        }

        pub fn z(self: Self) T {
            if (N < 3) @compileError("z() requires at least 3 dimensions");
            return self.v[2];
        }

        pub fn w(self: Self) T {
            if (N < 4) @compileError("w() requires at least 4 dimensions");
            return self.v[3];
        }

        pub fn setX(self: *Self, value: T) void {
            self.v[0] = value;
        }

        pub fn setY(self: *Self, value: T) void {
            if (N < 2) @compileError("setY() requires at least 2 dimensions");
            self.v[1] = value;
        }

        pub fn setZ(self: *Self, value: T) void {
            if (N < 3) @compileError("setZ() requires at least 3 dimensions");
            self.v[2] = value;
        }

        pub fn setW(self: *Self, value: T) void {
            if (N < 4) @compileError("setW() requires at least 4 dimensions");
            self.v[3] = value;
        }

        pub fn add(self: Self, other: Self) Self {
            return .{ .v = self.v + other.v };
        }

        pub fn sub(self: Self, other: Self) Self {
            return .{ .v = self.v - other.v };
        }

        pub fn mul(self: Self, other: Self) Self {
            return .{ .v = self.v * other.v };
        }

        pub fn div(self: Self, other: Self) Self {
            return .{ .v = self.v / other.v };
        }

        pub fn scale(self: Self, scalar: T) Self {
            return .{ .v = self.v * @as(@Vector(N, T), @splat(scalar)) };
        }

        pub fn divScalar(self: Self, scalar: T) Self {
            return .{ .v = self.v / @as(@Vector(N, T), @splat(scalar)) };
        }

        pub fn negate(self: Self) Self {
            return self.scale(-1);
        }

        pub fn dot(self: Self, other: Self) T {
            return @reduce(.Add, self.v * other.v);
        }

        pub fn lengthSq(self: Self) T {
            return self.dot(self);
        }

        pub fn length(self: Self) T {
            return @sqrt(self.lengthSq());
        }

        pub fn normalize(self: Self) Self {
            const len_val = self.length();
            if (len_val == 0) return self;
            return self.divScalar(len_val);
        }

        pub fn distSq(self: Self, other: Self) T {
            return other.sub(self).lengthSq();
        }

        pub fn dist(self: Self, other: Self) T {
            return other.sub(self).length();
        }

        pub fn lerp(self: Self, other: Self, t: T) Self {
            const t_vec: @Vector(N, T) = @splat(t);
            const one_minus_t: @Vector(N, T) = @splat(1 - t);
            return .{ .v = self.v * one_minus_t + other.v * t_vec };
        }

        pub fn eql(self: Self, other: Self) bool {
            inline for (0..N) |i| {
                if (self.v[i] != other.v[i]) return false;
            }
            return true;
        }

        pub fn approxEql(self: Self, other: Self, epsilon: T) bool {
            inline for (0..N) |i| {
                if (@abs(self.v[i] - other.v[i]) > epsilon) return false;
            }
            return true;
        }

        pub fn cross(self: Self, other: Self) Self {
            if (N != 3) @compileError("cross() only available for 3D vectors");
            return .{ .v = .{
                self.y() * other.z() - self.z() * other.y(),
                self.z() * other.x() - self.x() * other.z(),
                self.x() * other.y() - self.y() * other.x(),
            } };
        }

        // 2-component swizzles
        pub fn xy(self: Self) Vector(2, T) {
            if (N < 2) @compileError("xy() requires at least 2 dimensions");
            return Vector(2, T).init(.{ self.x(), self.y() });
        }

        pub fn yx(self: Self) Vector(2, T) {
            if (N < 2) @compileError("yx() requires at least 2 dimensions");
            return Vector(2, T).init(.{ self.y(), self.x() });
        }

        pub fn xz(self: Self) Vector(2, T) {
            if (N < 3) @compileError("xz() requires at least 3 dimensions");
            return Vector(2, T).init(.{ self.x(), self.z() });
        }

        pub fn xw(self: Self) Vector(2, T) {
            if (N < 4) @compileError("xw() requires at least 4 dimensions");
            return Vector(2, T).init(.{ self.x(), self.w() });
        }

        pub fn yz(self: Self) Vector(2, T) {
            if (N < 3) @compileError("yz() requires at least 3 dimensions");
            return Vector(2, T).init(.{ self.y(), self.z() });
        }

        pub fn yw(self: Self) Vector(2, T) {
            if (N < 4) @compileError("yw() requires at least 4 dimensions");
            return Vector(2, T).init(.{ self.y(), self.w() });
        }

        pub fn zx(self: Self) Vector(2, T) {
            if (N < 3) @compileError("zx() requires at least 3 dimensions");
            return Vector(2, T).init(.{ self.z(), self.x() });
        }

        pub fn zy(self: Self) Vector(2, T) {
            if (N < 3) @compileError("zy() requires at least 3 dimensions");
            return Vector(2, T).init(.{ self.z(), self.y() });
        }

        pub fn zw(self: Self) Vector(2, T) {
            if (N < 4) @compileError("zw() requires at least 4 dimensions");
            return Vector(2, T).init(.{ self.z(), self.w() });
        }

        pub fn wx(self: Self) Vector(2, T) {
            if (N < 4) @compileError("wx() requires at least 4 dimensions");
            return Vector(2, T).init(.{ self.w(), self.x() });
        }

        pub fn wy(self: Self) Vector(2, T) {
            if (N < 4) @compileError("wy() requires at least 4 dimensions");
            return Vector(2, T).init(.{ self.w(), self.y() });
        }

        pub fn wz(self: Self) Vector(2, T) {
            if (N < 4) @compileError("wz() requires at least 4 dimensions");
            return Vector(2, T).init(.{ self.w(), self.z() });
        }

        // 3-component swizzles
        pub fn xyz(self: Self) Vector(3, T) {
            if (N < 3) @compileError("xyz() requires at least 3 dimensions");
            return Vector(3, T).init(.{ self.x(), self.y(), self.z() });
        }

        pub fn xyw(self: Self) Vector(3, T) {
            if (N < 4) @compileError("xyw() requires at least 4 dimensions");
            return Vector(3, T).init(.{ self.x(), self.y(), self.w() });
        }

        pub fn xzy(self: Self) Vector(3, T) {
            if (N < 3) @compileError("xzy() requires at least 3 dimensions");
            return Vector(3, T).init(.{ self.x(), self.z(), self.y() });
        }

        pub fn xzw(self: Self) Vector(3, T) {
            if (N < 4) @compileError("xzw() requires at least 4 dimensions");
            return Vector(3, T).init(.{ self.x(), self.z(), self.w() });
        }

        pub fn xwy(self: Self) Vector(3, T) {
            if (N < 4) @compileError("xwy() requires at least 4 dimensions");
            return Vector(3, T).init(.{ self.x(), self.w(), self.y() });
        }

        pub fn xwz(self: Self) Vector(3, T) {
            if (N < 4) @compileError("xwz() requires at least 4 dimensions");
            return Vector(3, T).init(.{ self.x(), self.w(), self.z() });
        }

        pub fn yxz(self: Self) Vector(3, T) {
            if (N < 3) @compileError("yxz() requires at least 3 dimensions");
            return Vector(3, T).init(.{ self.y(), self.x(), self.z() });
        }

        pub fn yxw(self: Self) Vector(3, T) {
            if (N < 4) @compileError("yxw() requires at least 4 dimensions");
            return Vector(3, T).init(.{ self.y(), self.x(), self.w() });
        }

        pub fn yzx(self: Self) Vector(3, T) {
            if (N < 3) @compileError("yzx() requires at least 3 dimensions");
            return Vector(3, T).init(.{ self.y(), self.z(), self.x() });
        }

        pub fn yzw(self: Self) Vector(3, T) {
            if (N < 4) @compileError("yzw() requires at least 4 dimensions");
            return Vector(3, T).init(.{ self.y(), self.z(), self.w() });
        }

        pub fn ywx(self: Self) Vector(3, T) {
            if (N < 4) @compileError("ywx() requires at least 4 dimensions");
            return Vector(3, T).init(.{ self.y(), self.w(), self.x() });
        }

        pub fn ywz(self: Self) Vector(3, T) {
            if (N < 4) @compileError("ywz() requires at least 4 dimensions");
            return Vector(3, T).init(.{ self.y(), self.w(), self.z() });
        }

        pub fn zxy(self: Self) Vector(3, T) {
            if (N < 3) @compileError("zxy() requires at least 3 dimensions");
            return Vector(3, T).init(.{ self.z(), self.x(), self.y() });
        }

        pub fn zxw(self: Self) Vector(3, T) {
            if (N < 4) @compileError("zxw() requires at least 4 dimensions");
            return Vector(3, T).init(.{ self.z(), self.x(), self.w() });
        }

        pub fn zyx(self: Self) Vector(3, T) {
            if (N < 3) @compileError("zyx() requires at least 3 dimensions");
            return Vector(3, T).init(.{ self.z(), self.y(), self.x() });
        }

        pub fn zyw(self: Self) Vector(3, T) {
            if (N < 4) @compileError("zyw() requires at least 4 dimensions");
            return Vector(3, T).init(.{ self.z(), self.y(), self.w() });
        }

        pub fn zwx(self: Self) Vector(3, T) {
            if (N < 4) @compileError("zwx() requires at least 4 dimensions");
            return Vector(3, T).init(.{ self.z(), self.w(), self.x() });
        }

        pub fn zwy(self: Self) Vector(3, T) {
            if (N < 4) @compileError("zwy() requires at least 4 dimensions");
            return Vector(3, T).init(.{ self.z(), self.w(), self.y() });
        }

        pub fn wxy(self: Self) Vector(3, T) {
            if (N < 4) @compileError("wxy() requires at least 4 dimensions");
            return Vector(3, T).init(.{ self.w(), self.x(), self.y() });
        }

        pub fn wxz(self: Self) Vector(3, T) {
            if (N < 4) @compileError("wxz() requires at least 4 dimensions");
            return Vector(3, T).init(.{ self.w(), self.x(), self.z() });
        }

        pub fn wyx(self: Self) Vector(3, T) {
            if (N < 4) @compileError("wyx() requires at least 4 dimensions");
            return Vector(3, T).init(.{ self.w(), self.y(), self.x() });
        }

        pub fn wyz(self: Self) Vector(3, T) {
            if (N < 4) @compileError("wyz() requires at least 4 dimensions");
            return Vector(3, T).init(.{ self.w(), self.y(), self.z() });
        }

        pub fn wzx(self: Self) Vector(3, T) {
            if (N < 4) @compileError("wzx() requires at least 4 dimensions");
            return Vector(3, T).init(.{ self.w(), self.z(), self.x() });
        }

        pub fn wzy(self: Self) Vector(3, T) {
            if (N < 4) @compileError("wzy() requires at least 4 dimensions");
            return Vector(3, T).init(.{ self.w(), self.z(), self.y() });
        }

        // 4-component swizzles
        pub fn xyzw(self: Self) Vector(4, T) {
            if (N < 4) @compileError("xyzw() requires at least 4 dimensions");
            return Vector(4, T).init(.{ self.x(), self.y(), self.z(), self.w() });
        }
    };
}

pub const Vec2 = Vector(2, f32);
pub const Vec3 = Vector(3, f32);
pub const Vec4 = Vector(4, f32);

pub const Vec2d = Vector(2, f64);
pub const Vec3d = Vector(3, f64);
pub const Vec4d = Vector(4, f64);

pub const Vec2i = Vector(2, i32);
pub const Vec3i = Vector(3, i32);
pub const Vec4i = Vector(4, i32);

test "init and accessors" {
    const v = Vec3.init(.{ 1, 2, 3 });
    try testing.expectEqual(1, v.x());
    try testing.expectEqual(2, v.y());
    try testing.expectEqual(3, v.z());
}

test "get and set" {
    var v = Vec3.init(.{ 1, 2, 3 });
    try testing.expectEqual(2, v.get(1));
    v.set(1, 10);
    try testing.expectEqual(10, v.get(1));
}

test "splat and zero" {
    const s = Vec3.splat(5);
    try testing.expectEqual(5, s.x());
    try testing.expectEqual(5, s.y());
    try testing.expectEqual(5, s.z());

    const z = Vec3.zero();
    try testing.expectEqual(0, z.x());
}

test "add" {
    const v1 = Vec3.init(.{ 1, 2, 3 });
    const v2 = Vec3.init(.{ 4, 5, 6 });
    const result = v1.add(v2);
    try testing.expectEqual(5, result.x());
    try testing.expectEqual(7, result.y());
    try testing.expectEqual(9, result.z());
}

test "sub" {
    const v1 = Vec3.init(.{ 10, 8, 6 });
    const v2 = Vec3.init(.{ 4, 3, 2 });
    const result = v1.sub(v2);
    try testing.expectEqual(6, result.x());
    try testing.expectEqual(5, result.y());
    try testing.expectEqual(4, result.z());
}

test "mul" {
    const v1 = Vec3.init(.{ 2, 3, 4 });
    const v2 = Vec3.init(.{ 5, 6, 7 });
    const result = v1.mul(v2);
    try testing.expectEqual(10, result.x());
    try testing.expectEqual(18, result.y());
    try testing.expectEqual(28, result.z());
}

test "div" {
    const v1 = Vec3.init(.{ 20, 15, 12 });
    const v2 = Vec3.init(.{ 4, 3, 2 });
    const result = v1.div(v2);
    try testing.expectEqual(5, result.x());
    try testing.expectEqual(5, result.y());
    try testing.expectEqual(6, result.z());
}

test "scale" {
    const v = Vec3.init(.{ 2, 3, 4 });
    const result = v.scale(3);
    try testing.expectEqual(6, result.x());
    try testing.expectEqual(9, result.y());
    try testing.expectEqual(12, result.z());
}

test "dot" {
    const v1 = Vec3.init(.{ 1, 2, 3 });
    const v2 = Vec3.init(.{ 4, 5, 6 });
    try testing.expectEqual(32, v1.dot(v2));
}

test "length" {
    const v = Vec3.init(.{ 3, 4, 0 });
    try testing.expectEqual(25, v.lengthSq());
    try testing.expectEqual(5, v.length());
}

test "normalize" {
    const v = Vec3.init(.{ 3, 4, 0 });
    const n = v.normalize();
    try testing.expectApproxEqAbs(0.6, n.x(), 0.001);
    try testing.expectApproxEqAbs(0.8, n.y(), 0.001);
    try testing.expectApproxEqAbs(0.0, n.z(), 0.001);
}

test "cross" {
    const v1 = Vec3.init(.{ 1, 0, 0 });
    const v2 = Vec3.init(.{ 0, 1, 0 });
    const result = v1.cross(v2);
    try testing.expectEqual(0, result.x());
    try testing.expectEqual(0, result.y());
    try testing.expectEqual(1, result.z());
}

test "lerp" {
    const v1 = Vec3.init(.{ 0, 0, 0 });
    const v2 = Vec3.init(.{ 10, 20, 30 });
    const result = v1.lerp(v2, 0.5);
    try testing.expectEqual(5, result.x());
    try testing.expectEqual(10, result.y());
    try testing.expectEqual(15, result.z());
}

test "eql and approxEql" {
    const v1 = Vec3.init(.{ 1, 2, 3 });
    const v2 = Vec3.init(.{ 1, 2, 3 });
    const v3 = Vec3.init(.{ 1.0001, 2.0001, 3.0001 });

    try testing.expect(v1.eql(v2));
    try testing.expect(!v1.eql(v3));
    try testing.expect(v1.approxEql(v3, 0.001));
}

test "Vec4 operations" {
    const v1 = Vec4.init(.{ 1, 2, 3, 4 });
    const v2 = Vec4.init(.{ 5, 6, 7, 8 });
    const result = v1.add(v2);
    try testing.expectEqual(6, result.x());
    try testing.expectEqual(8, result.y());
    try testing.expectEqual(10, result.z());
    try testing.expectEqual(12, result.w());
}

test "Vec2 operations" {
    const v = Vec2.init(.{ 3, 4 });
    try testing.expectEqual(5, v.length());
    try testing.expectEqual(25, v.lengthSq());
}

test "large vector" {
    const Vec8 = Vector(8, f32);
    const v1 = Vec8.init(.{ 1, 2, 3, 4, 5, 6, 7, 8 });
    const v2 = Vec8.splat(2);
    const result = v1.mul(v2);
    try testing.expectEqual(2, result.get(0));
    try testing.expectEqual(16, result.get(7));
    try testing.expectEqual(72, v1.dot(v2));
}

test "swizzles" {
    const v4 = Vec4.init(.{ 1, 2, 3, 4 });
    const v2 = v4.xy();
    const v3 = v4.xyz();

    try testing.expectEqual(1, v2.x());
    try testing.expectEqual(2, v2.y());
    try testing.expectEqual(1, v3.x());
    try testing.expectEqual(2, v3.y());
    try testing.expectEqual(3, v3.z());
}

test "distance" {
    const v1 = Vec3.init(.{ 0, 0, 0 });
    const v2 = Vec3.init(.{ 3, 4, 0 });
    try testing.expectEqual(25, v1.distSq(v2));
    try testing.expectEqual(5, v1.dist(v2));
}

test "compose from scalars" {
    const v = Vec3.compose(.{ 1, 2, 3 });
    try testing.expectEqual(1, v.x());
    try testing.expectEqual(2, v.y());
    try testing.expectEqual(3, v.z());
}

test "compose from vector and scalar" {
    const v2 = Vec2.init(.{ 1, 2 });
    const v3 = Vec3.compose(.{ v2, 3 });
    try testing.expectEqual(1, v3.x());
    try testing.expectEqual(2, v3.y());
    try testing.expectEqual(3, v3.z());
}

test "compose truncates larger vector" {
    const v3 = Vec3.init(.{ 1, 2, 3 });
    const v2 = Vec2.compose(.{v3});
    try testing.expectEqual(1, v2.x());
    try testing.expectEqual(2, v2.y());
}

test "compose mixed sources" {
    const v2 = Vec2.init(.{ 2, 3 });
    const v4 = Vec4.compose(.{ 1, v2, 4 });
    try testing.expectEqual(1, v4.x());
    try testing.expectEqual(2, v4.y());
    try testing.expectEqual(3, v4.z());
    try testing.expectEqual(4, v4.w());
}
