const isNum = @import("../typeUtil.zig").isNum;
const Vector = @import("vector.zig").Vector;
const std = @import("std");
const testing = std.testing;

pub fn Matrix(comptime R: usize, comptime C: usize, comptime T: type) type {
    if (!isNum(T)) {
        @compileError("Matrix requires a numeric type, found " ++ @typeName(T));
    }

    if (R == 0 or C == 0) {
        @compileError("Matrix size must be at least 1 in each dimension");
    }

    return struct {
        const Self = @This();
        pub const rows = R;
        pub const cols = C;
        pub const Scalar = T;

        items: [R * C]T,

        pub fn zeros() Self {
            return Self{ .items = .{0} ** (R * C) };
        }

        pub fn identity() Self {
            if (R != C) {
                @compileError("Identity matrices must be square");
            }

            var m = zeros();
            for (0..R) |i| {
                m.set(i, i, 1);
            }
            return m;
        }

        pub fn fromVecCols(vecs: [C]Vector(R, T)) Self {
            var m: Self = undefined;
            inline for (vecs, 0..) |v, c| {
                m.items[c * R ..][0..R].* = v.items;
            }
            return m;
        }

        pub fn fromVecRows(vecs: [R]Vector(C, T)) Self {
            var m = Self{ .items = undefined };

            inline for (vecs, 0..) |v, i| {
                inline for (0..C) |j| {
                    m.set(i, j, v.items[j]);
                }
            }
            return m;
        }

        /// Access element at row r, column c (column-major storage)
        pub fn get(self: Self, r: usize, c: usize) T {
            return self.items[c * R + r];
        }

        /// Set element at row r, column c (column-major storage)
        pub fn set(self: *Self, r: usize, c: usize, value: T) void {
            self.items[c * R + r] = value;
        }

        pub fn mul(self: Self, other: anytype) Matrix(R, @TypeOf(other).cols, T) {
            const OtherType = @TypeOf(other);

            comptime {
                if (C != OtherType.rows) @compileError("Cannot multiply: inner dimensions must match.");
                if (T != OtherType.Scalar) @compileError("Cannot multiply: scalar types must match.");
            }

            const c_new = OtherType.cols;
            var result = Matrix(R, c_new, T).zeros();

            inline for (0..c_new) |j| {
                inline for (0..C) |k| {
                    const b_kj = other.get(k, j);
                    inline for (0..R) |i| {
                        const val = result.get(i, j) + self.get(i, k) * b_kj;
                        result.set(i, j, val);
                    }
                }
            }
            return result;
        }

        pub fn transpose(self: Self) Matrix(C, R, T) {
            var m = Matrix(C, R, T){ .items = undefined };
            for (0..R) |r| {
                for (0..C) |c| {
                    m.set(c, r, self.get(r, c));
                }
            }
            return m;
        }

        pub fn vecMul(self: Self, vec: Vector(C, T)) Vector(R, T) {
            var result = Vector(R, T).zero();
            inline for (0..C) |c| {
                const v_c = vec.items[c];
                inline for (0..R) |r| {
                    result.items[r] += self.get(r, c) * v_c;
                }
            }
            return result;
        }
    };
}

pub const Mat2 = Matrix(2, 2, f32);
pub const Mat3 = Matrix(3, 3, f32);
pub const Mat4 = Matrix(4, 4, f32);

test "zeros" {
    const m = Matrix(2, 3, f32).zeros();

    try testing.expectEqualSlices(f32, &[_]f32{ 0, 0, 0, 0, 0, 0 }, &m.items);
}

test "identity" {
    const identity = Matrix(3, 3, f32).identity();

    try testing.expectEqualSlices(f32, &[_]f32{ 1, 0, 0, 0, 1, 0, 0, 0, 1 }, &identity.items);
}

test "identity 2x2" {
    const identity = Matrix(2, 2, i32).identity();

    try testing.expectEqual(1, identity.get(0, 0));
    try testing.expectEqual(0, identity.get(0, 1));
    try testing.expectEqual(0, identity.get(1, 0));
    try testing.expectEqual(1, identity.get(1, 1));
}

test "at and set" {
    var m = Matrix(2, 3, f32).zeros();

    // Set some values
    m.set(0, 0, 1.0);
    m.set(0, 1, 2.0);
    m.set(0, 2, 3.0);
    m.set(1, 0, 4.0);
    m.set(1, 1, 5.0);
    m.set(1, 2, 6.0);

    // Check values
    try testing.expectEqual(1.0, m.get(0, 0));
    try testing.expectEqual(2.0, m.get(0, 1));
    try testing.expectEqual(3.0, m.get(0, 2));
    try testing.expectEqual(4.0, m.get(1, 0));
    try testing.expectEqual(5.0, m.get(1, 1));
    try testing.expectEqual(6.0, m.get(1, 2));
}

test "mul zeros" {
    const m1 = Matrix(2, 3, f32).zeros();
    const m2 = Matrix(3, 2, f32).zeros();

    const result = m1.mul(m2);

    try testing.expectEqual(4, result.items.len);
    try testing.expectEqualSlices(f32, &[_]f32{ 0, 0, 0, 0 }, &result.items);
}

test "mul with values" {
    // Create 2x3 matrix:
    // [ 1  2  3 ]
    // [ 4  5  6 ]
    var m1 = Matrix(2, 3, f32).zeros();
    m1.set(0, 0, 1.0);
    m1.set(0, 1, 2.0);
    m1.set(0, 2, 3.0);
    m1.set(1, 0, 4.0);
    m1.set(1, 1, 5.0);
    m1.set(1, 2, 6.0);

    // Create 3x2 matrix:
    // [ 7   8 ]
    // [ 9  10 ]
    // [ 11 12 ]
    var m2 = Matrix(3, 2, f32).zeros();
    m2.set(0, 0, 7.0);
    m2.set(0, 1, 8.0);
    m2.set(1, 0, 9.0);
    m2.set(1, 1, 10.0);
    m2.set(2, 0, 11.0);
    m2.set(2, 1, 12.0);

    // Result should be 2x2:
    // [ 1*7+2*9+3*11   1*8+2*10+3*12  ]   [ 58   64 ]
    // [ 4*7+5*9+6*11   4*8+5*10+6*12  ] = [ 139  154 ]
    const result = m1.mul(m2);

    try testing.expectEqual(58.0, result.get(0, 0));
    try testing.expectEqual(64.0, result.get(0, 1));
    try testing.expectEqual(139.0, result.get(1, 0));
    try testing.expectEqual(154.0, result.get(1, 1));
}

test "mul identity" {
    var m = Matrix(3, 3, f32).zeros();
    m.set(0, 0, 1.0);
    m.set(0, 1, 2.0);
    m.set(0, 2, 3.0);
    m.set(1, 0, 4.0);
    m.set(1, 1, 5.0);
    m.set(1, 2, 6.0);
    m.set(2, 0, 7.0);
    m.set(2, 1, 8.0);
    m.set(2, 2, 9.0);

    const identity = Matrix(3, 3, f32).identity();
    const result = m.mul(identity);

    // Multiplying by identity should give the same matrix
    try testing.expectEqualSlices(f32, &m.items, &result.items);
}

test "transpose" {
    // Create 2x3 matrix:
    // [ 1  2  3 ]
    // [ 4  5  6 ]
    var m = Matrix(2, 3, f32).zeros();
    m.set(0, 0, 1.0);
    m.set(0, 1, 2.0);
    m.set(0, 2, 3.0);
    m.set(1, 0, 4.0);
    m.set(1, 1, 5.0);
    m.set(1, 2, 6.0);

    const t = m.transpose();

    // Result should be 3x2:
    // [ 1  4 ]
    // [ 2  5 ]
    // [ 3  6 ]
    try testing.expectEqual(1.0, t.get(0, 0));
    try testing.expectEqual(4.0, t.get(0, 1));
    try testing.expectEqual(2.0, t.get(1, 0));
    try testing.expectEqual(5.0, t.get(1, 1));
    try testing.expectEqual(3.0, t.get(2, 0));
    try testing.expectEqual(6.0, t.get(2, 1));
}

test "transpose square" {
    var m = Matrix(3, 3, f32).zeros();
    m.set(0, 0, 1.0);
    m.set(0, 1, 2.0);
    m.set(0, 2, 3.0);
    m.set(1, 0, 4.0);
    m.set(1, 1, 5.0);
    m.set(1, 2, 6.0);
    m.set(2, 0, 7.0);
    m.set(2, 1, 8.0);
    m.set(2, 2, 9.0);

    const t = m.transpose();

    try testing.expectEqual(1.0, t.get(0, 0));
    try testing.expectEqual(4.0, t.get(0, 1));
    try testing.expectEqual(7.0, t.get(0, 2));
    try testing.expectEqual(2.0, t.get(1, 0));
    try testing.expectEqual(5.0, t.get(1, 1));
    try testing.expectEqual(8.0, t.get(1, 2));
    try testing.expectEqual(3.0, t.get(2, 0));
    try testing.expectEqual(6.0, t.get(2, 1));
    try testing.expectEqual(9.0, t.get(2, 2));
}

test "fromVecCols" {
    const Vec3f = Vector(3, f32);

    const col0 = Vec3f.init(.{ 1.0, 4.0, 7.0 });
    const col1 = Vec3f.init(.{ 2.0, 5.0, 8.0 });
    const col2 = Vec3f.init(.{ 3.0, 6.0, 9.0 });

    const m = Matrix(3, 3, f32).fromVecCols(.{ col0, col1, col2 });

    // Matrix should be:
    // [ 1  2  3 ]
    // [ 4  5  6 ]
    // [ 7  8  9 ]
    try testing.expectEqual(1.0, m.get(0, 0));
    try testing.expectEqual(2.0, m.get(0, 1));
    try testing.expectEqual(3.0, m.get(0, 2));
    try testing.expectEqual(4.0, m.get(1, 0));
    try testing.expectEqual(5.0, m.get(1, 1));
    try testing.expectEqual(6.0, m.get(1, 2));
    try testing.expectEqual(7.0, m.get(2, 0));
    try testing.expectEqual(8.0, m.get(2, 1));
    try testing.expectEqual(9.0, m.get(2, 2));
}

test "fromVecRows" {
    const Vec3f = Vector(3, f32);

    const row0 = Vec3f.init(.{ 1.0, 2.0, 3.0 });
    const row1 = Vec3f.init(.{ 4.0, 5.0, 6.0 });
    const row2 = Vec3f.init(.{ 7.0, 8.0, 9.0 });

    const m = Matrix(3, 3, f32).fromVecRows(.{ row0, row1, row2 });

    // Matrix should be:
    // [ 1  2  3 ]
    // [ 4  5  6 ]
    // [ 7  8  9 ]
    try testing.expectEqual(1.0, m.get(0, 0));
    try testing.expectEqual(2.0, m.get(0, 1));
    try testing.expectEqual(3.0, m.get(0, 2));
    try testing.expectEqual(4.0, m.get(1, 0));
    try testing.expectEqual(5.0, m.get(1, 1));
    try testing.expectEqual(6.0, m.get(1, 2));
    try testing.expectEqual(7.0, m.get(2, 0));
    try testing.expectEqual(8.0, m.get(2, 1));
    try testing.expectEqual(9.0, m.get(2, 2));
}

test "vecMul" {
    // Create 3x3 matrix:
    // [ 1  2  3 ]
    // [ 4  5  6 ]
    // [ 7  8  9 ]
    var m = Matrix(3, 3, f32).zeros();
    m.set(0, 0, 1.0);
    m.set(0, 1, 2.0);
    m.set(0, 2, 3.0);
    m.set(1, 0, 4.0);
    m.set(1, 1, 5.0);
    m.set(1, 2, 6.0);
    m.set(2, 0, 7.0);
    m.set(2, 1, 8.0);
    m.set(2, 2, 9.0);

    // Multiply by vector [1, 2, 3]
    const Vec3f = Vector(3, f32);
    const vec = Vec3f.init(.{ 1.0, 2.0, 3.0 });

    const result = m.vecMul(vec);

    // Result should be:
    // [ 1*1 + 2*2 + 3*3 ]   [ 14 ]
    // [ 4*1 + 5*2 + 6*3 ] = [ 32 ]
    // [ 7*1 + 8*2 + 9*3 ]   [ 50 ]
    try testing.expectEqual(14.0, result.items[0]);
    try testing.expectEqual(32.0, result.items[1]);
    try testing.expectEqual(50.0, result.items[2]);
}

test "vecMul non-square" {
    // Create 2x3 matrix:
    // [ 1  2  3 ]
    // [ 4  5  6 ]
    var m = Matrix(2, 3, f32).zeros();
    m.set(0, 0, 1.0);
    m.set(0, 1, 2.0);
    m.set(0, 2, 3.0);
    m.set(1, 0, 4.0);
    m.set(1, 1, 5.0);
    m.set(1, 2, 6.0);

    // Multiply by 3D vector [1, 2, 3]
    const Vec3f = Vector(3, f32);
    const vec = Vec3f.init(.{ 1.0, 2.0, 3.0 });

    const result = m.vecMul(vec);

    // Result should be 2D vector:
    // [ 1*1 + 2*2 + 3*3 ]   [ 14 ]
    // [ 4*1 + 5*2 + 6*3 ] = [ 32 ]
    try testing.expectEqual(14.0, result.items[0]);
    try testing.expectEqual(32.0, result.items[1]);
}

test "vecMul identity" {
    const identity = Matrix(3, 3, f32).identity();
    const Vec3f = Vector(3, f32);
    const vec = Vec3f.init(.{ 5.0, 7.0, 9.0 });

    const result = identity.vecMul(vec);

    // Identity matrix times vector should give the same vector
    try testing.expectEqual(5.0, result.items[0]);
    try testing.expectEqual(7.0, result.items[1]);
    try testing.expectEqual(9.0, result.items[2]);
}
