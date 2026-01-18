const std = @import("std");
const testing = std.testing;
const Allocator = std.mem.Allocator;
const isNum = @import("../typeUtil.zig").isNum;

pub fn DynVec(comptime T: type) type {
    if (!isNum(T)) @compileError("DynVec requires a numeric type");

    return struct {
        const Self = @This();
        pub const Scalar = T;

        items: []T,
        allocator: Allocator,

        pub fn init(allocator: Allocator, size: usize) !Self {
            const items = try allocator.alloc(T, size);
            @memset(items, 0);
            return .{ .items = items, .allocator = allocator };
        }

        pub fn initFromSlice(allocator: Allocator, data: []const T) !Self {
            const items = try allocator.alloc(T, data.len);
            @memcpy(items, data);
            return .{ .items = items, .allocator = allocator };
        }

        pub fn deinit(self: Self) void {
            self.allocator.free(self.items);
        }

        pub fn clone(self: Self) !Self {
            return initFromSlice(self.allocator, self.items);
        }

        pub fn len(self: Self) usize {
            return self.items.len;
        }

        pub fn get(self: Self, index: usize) T {
            return self.items[index];
        }

        pub fn set(self: *Self, index: usize, value: T) void {
            self.items[index] = value;
        }

        pub fn add(self: Self, other: Self) !Self {
            std.debug.assert(self.len() == other.len());
            var result = try init(self.allocator, self.len());
            for (0..self.len()) |i| {
                result.items[i] = self.items[i] + other.items[i];
            }
            return result;
        }

        pub fn addInPlace(self: *Self, other: Self) void {
            std.debug.assert(self.len() == other.len());
            for (0..self.len()) |i| {
                self.items[i] += other.items[i];
            }
        }

        pub fn sub(self: Self, other: Self) !Self {
            std.debug.assert(self.len() == other.len());
            var result = try init(self.allocator, self.len());
            for (0..self.len()) |i| {
                result.items[i] = self.items[i] - other.items[i];
            }
            return result;
        }

        pub fn subInPlace(self: *Self, other: Self) void {
            std.debug.assert(self.len() == other.len());
            for (0..self.len()) |i| {
                self.items[i] -= other.items[i];
            }
        }

        pub fn mul(self: Self, other: Self) !Self {
            std.debug.assert(self.len() == other.len());
            var result = try init(self.allocator, self.len());
            for (0..self.len()) |i| {
                result.items[i] = self.items[i] * other.items[i];
            }
            return result;
        }

        pub fn mulInPlace(self: *Self, other: Self) void {
            std.debug.assert(self.len() == other.len());
            for (0..self.len()) |i| {
                self.items[i] *= other.items[i];
            }
        }

        pub fn scale(self: Self, scalar: T) !Self {
            var result = try init(self.allocator, self.len());
            for (0..self.len()) |i| {
                result.items[i] = self.items[i] * scalar;
            }
            return result;
        }

        pub fn scaleInPlace(self: *Self, scalar: T) void {
            for (0..self.len()) |i| {
                self.items[i] *= scalar;
            }
        }

        pub fn dot(self: Self, other: Self) T {
            std.debug.assert(self.len() == other.len());
            var sum: T = 0;
            for (0..self.len()) |i| {
                sum += self.items[i] * other.items[i];
            }
            return sum;
        }

        pub fn lengthSq(self: Self) T {
            return self.dot(self);
        }

        pub fn length(self: Self) T {
            return @sqrt(self.lengthSq());
        }

        pub fn normalize(self: Self) !Self {
            const len_val = self.length();
            if (len_val == 0) return self.clone();
            return self.scale(1.0 / len_val);
        }

        pub fn normalizeInPlace(self: *Self) void {
            const len_val = self.length();
            if (len_val == 0) return;
            self.scaleInPlace(1.0 / len_val);
        }

        pub fn eql(self: Self, other: Self) bool {
            if (self.len() != other.len()) return false;
            for (0..self.len()) |i| {
                if (self.items[i] != other.items[i]) return false;
            }
            return true;
        }
    };
}

pub fn DynMat(comptime T: type) type {
    if (!isNum(T)) @compileError("DynMat requires a numeric type");

    return struct {
        const Self = @This();
        pub const Scalar = T;
        const Vec = DynVec(T);

        items: []T,
        rows_count: usize,
        cols_count: usize,
        allocator: Allocator,

        pub fn init(allocator: Allocator, rows_count: usize, cols_count: usize) !Self {
            const items = try allocator.alloc(T, rows_count * cols_count);
            @memset(items, 0);
            return .{
                .items = items,
                .rows_count = rows_count,
                .cols_count = cols_count,
                .allocator = allocator,
            };
        }

        pub fn deinit(self: Self) void {
            self.allocator.free(self.items);
        }

        pub fn clone(self: Self) !Self {
            const m = try init(self.allocator, self.rows_count, self.cols_count);
            @memcpy(m.items, self.items);
            return m;
        }

        pub fn identity(allocator: Allocator, size: usize) !Self {
            var m = try init(allocator, size, size);
            for (0..size) |i| {
                m.set(i, i, 1);
            }
            return m;
        }

        pub fn get(self: Self, r: usize, c: usize) T {
            return self.items[c * self.rows_count + r];
        }

        pub fn set(self: *Self, r: usize, c: usize, value: T) void {
            self.items[c * self.rows_count + r] = value;
        }

        pub fn mul(self: Self, other: Self) !Self {
            std.debug.assert(self.cols_count == other.rows_count);

            var result = try init(self.allocator, self.rows_count, other.cols_count);

            for (0..other.cols_count) |j| {
                for (0..self.cols_count) |k| {
                    const b_kj = other.get(k, j);
                    for (0..self.rows_count) |i| {
                        const val = result.get(i, j) + self.get(i, k) * b_kj;
                        result.set(i, j, val);
                    }
                }
            }
            return result;
        }

        pub fn vecMul(self: Self, vec: Vec) !Vec {
            std.debug.assert(self.cols_count == vec.len());

            var result = try Vec.init(self.allocator, self.rows_count);

            for (0..self.cols_count) |c| {
                const v_c = vec.get(c);
                for (0..self.rows_count) |r| {
                    result.items[r] += self.get(r, c) * v_c;
                }
            }
            return result;
        }

        pub fn transpose(self: Self) !Self {
            var m = try init(self.allocator, self.cols_count, self.rows_count);
            for (0..self.rows_count) |r| {
                for (0..self.cols_count) |c| {
                    m.set(c, r, self.get(r, c));
                }
            }
            return m;
        }

        pub fn scale(self: Self, scalar: T) !Self {
            var result = try self.clone();
            for (0..result.items.len) |i| {
                result.items[i] *= scalar;
            }
            return result;
        }

        pub fn scaleInPlace(self: *Self, scalar: T) void {
            for (0..self.items.len) |i| {
                self.items[i] *= scalar;
            }
        }

        pub fn add(self: Self, other: Self) !Self {
            std.debug.assert(self.rows_count == other.rows_count and self.cols_count == other.cols_count);
            var result = try self.clone();
            for (0..result.items.len) |i| {
                result.items[i] += other.items[i];
            }
            return result;
        }

        pub fn addInPlace(self: *Self, other: Self) void {
            std.debug.assert(self.rows_count == other.rows_count and self.cols_count == other.cols_count);
            for (0..self.items.len) |i| {
                self.items[i] += other.items[i];
            }
        }

        pub fn sub(self: Self, other: Self) !Self {
            std.debug.assert(self.rows_count == other.rows_count and self.cols_count == other.cols_count);
            var result = try self.clone();
            for (0..result.items.len) |i| {
                result.items[i] -= other.items[i];
            }
            return result;
        }

        pub fn subInPlace(self: *Self, other: Self) void {
            std.debug.assert(self.rows_count == other.rows_count and self.cols_count == other.cols_count);
            for (0..self.items.len) |i| {
                self.items[i] -= other.items[i];
            }
        }

        pub fn eql(self: Self, other: Self) bool {
            if (self.rows_count != other.rows_count or self.cols_count != other.cols_count) return false;
            for (0..self.items.len) |i| {
                if (self.items[i] != other.items[i]) return false;
            }
            return true;
        }
    };
}

pub const DynVecf = DynVec(f32);
pub const DynVecd = DynVec(f64);
pub const DynMatf = DynMat(f32);
pub const DynMatd = DynMat(f64);

test "DynVec init and basic ops" {
    const allocator = testing.allocator;

    var v1 = try DynVecf.init(allocator, 3);
    defer v1.deinit();

    v1.set(0, 1);
    v1.set(1, 2);
    v1.set(2, 3);

    try testing.expectEqual(1, v1.get(0));
    try testing.expectEqual(2, v1.get(1));
    try testing.expectEqual(3, v1.get(2));
}

test "DynVec initFromSlice" {
    const allocator = testing.allocator;

    const data = [_]f32{ 1, 2, 3, 4, 5 };
    const v = try DynVecf.initFromSlice(allocator, &data);
    defer v.deinit();

    try testing.expectEqual(5, v.len());
    try testing.expectEqual(3, v.get(2));
}

test "DynVec arithmetic" {
    const allocator = testing.allocator;

    const d1 = [_]f32{ 1, 2, 3 };
    const d2 = [_]f32{ 4, 5, 6 };

    const v1 = try DynVecf.initFromSlice(allocator, &d1);
    defer v1.deinit();
    const v2 = try DynVecf.initFromSlice(allocator, &d2);
    defer v2.deinit();

    const sum = try v1.add(v2);
    defer sum.deinit();

    try testing.expectEqual(5, sum.get(0));
    try testing.expectEqual(7, sum.get(1));
    try testing.expectEqual(9, sum.get(2));

    try testing.expectEqual(32, v1.dot(v2));
}

test "DynVec length and normalize" {
    const allocator = testing.allocator;

    const data = [_]f32{ 3, 4, 0 };
    const v = try DynVecf.initFromSlice(allocator, &data);
    defer v.deinit();

    try testing.expectEqual(25, v.lengthSq());
    try testing.expectEqual(5, v.length());

    const n = try v.normalize();
    defer n.deinit();

    try testing.expectApproxEqAbs(0.6, n.get(0), 0.001);
    try testing.expectApproxEqAbs(0.8, n.get(1), 0.001);
}

test "DynMat init and basic ops" {
    const allocator = testing.allocator;

    var m = try DynMatf.init(allocator, 2, 3);
    defer m.deinit();

    m.set(0, 0, 1);
    m.set(0, 1, 2);
    m.set(0, 2, 3);
    m.set(1, 0, 4);
    m.set(1, 1, 5);
    m.set(1, 2, 6);

    try testing.expectEqual(1, m.get(0, 0));
    try testing.expectEqual(2, m.get(0, 1));
    try testing.expectEqual(6, m.get(1, 2));
}

test "DynMat identity" {
    const allocator = testing.allocator;

    const m = try DynMatf.identity(allocator, 3);
    defer m.deinit();

    try testing.expectEqual(1, m.get(0, 0));
    try testing.expectEqual(0, m.get(0, 1));
    try testing.expectEqual(1, m.get(1, 1));
    try testing.expectEqual(1, m.get(2, 2));
}

test "DynMat mul" {
    const allocator = testing.allocator;

    // [ 1  2  3 ]     [ 7   8 ]
    // [ 4  5  6 ]  x  [ 9  10 ]
    //                 [ 11 12 ]
    var m1 = try DynMatf.init(allocator, 2, 3);
    defer m1.deinit();
    m1.set(0, 0, 1);
    m1.set(0, 1, 2);
    m1.set(0, 2, 3);
    m1.set(1, 0, 4);
    m1.set(1, 1, 5);
    m1.set(1, 2, 6);

    var m2 = try DynMatf.init(allocator, 3, 2);
    defer m2.deinit();
    m2.set(0, 0, 7);
    m2.set(0, 1, 8);
    m2.set(1, 0, 9);
    m2.set(1, 1, 10);
    m2.set(2, 0, 11);
    m2.set(2, 1, 12);

    const result = try m1.mul(m2);
    defer result.deinit();

    try testing.expectEqual(58, result.get(0, 0));
    try testing.expectEqual(64, result.get(0, 1));
    try testing.expectEqual(139, result.get(1, 0));
    try testing.expectEqual(154, result.get(1, 1));
}

test "DynMat vecMul" {
    const allocator = testing.allocator;

    // [ 1  2  3 ]   [ 1 ]   [ 14 ]
    // [ 4  5  6 ] x [ 2 ] = [ 32 ]
    // [ 7  8  9 ]   [ 3 ]   [ 50 ]
    var m = try DynMatf.init(allocator, 3, 3);
    defer m.deinit();
    m.set(0, 0, 1);
    m.set(0, 1, 2);
    m.set(0, 2, 3);
    m.set(1, 0, 4);
    m.set(1, 1, 5);
    m.set(1, 2, 6);
    m.set(2, 0, 7);
    m.set(2, 1, 8);
    m.set(2, 2, 9);

    const data = [_]f32{ 1, 2, 3 };
    const vec = try DynVecf.initFromSlice(allocator, &data);
    defer vec.deinit();

    const result = try m.vecMul(vec);
    defer result.deinit();

    try testing.expectEqual(14, result.get(0));
    try testing.expectEqual(32, result.get(1));
    try testing.expectEqual(50, result.get(2));
}

test "DynMat transpose" {
    const allocator = testing.allocator;

    var m = try DynMatf.init(allocator, 2, 3);
    defer m.deinit();
    m.set(0, 0, 1);
    m.set(0, 1, 2);
    m.set(0, 2, 3);
    m.set(1, 0, 4);
    m.set(1, 1, 5);
    m.set(1, 2, 6);

    const t = try m.transpose();
    defer t.deinit();

    try testing.expectEqual(3, t.rows_count);
    try testing.expectEqual(2, t.cols_count);
    try testing.expectEqual(1, t.get(0, 0));
    try testing.expectEqual(4, t.get(0, 1));
    try testing.expectEqual(2, t.get(1, 0));
    try testing.expectEqual(5, t.get(1, 1));
}
