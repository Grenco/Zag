const Vector = @import("vector.zig").Vector;
const std = @import("std");
const testing = std.testing;

pub fn Matrix(comptime R: usize, comptime C: usize, comptime T: type) type {
    if (R == 0 or C == 0) @compileError("Matrix dimensions must be at least 1");

    const type_info = @typeInfo(T);
    if (type_info != .int and type_info != .float and type_info != .comptime_int and type_info != .comptime_float) {
        @compileError("Matrix requires a numeric type");
    }

    return struct {
        const Self = @This();
        pub const rows = R;
        pub const cols = C;
        pub const Scalar = T;
        const ColVec = @Vector(R, T);

        cols_data: [C]ColVec,

        pub fn zeros() Self {
            return .{ .cols_data = .{@as(ColVec, @splat(0))} ** C };
        }

        pub fn identity() Self {
            if (R != C) @compileError("Identity matrix must be square");
            var m = zeros();
            inline for (0..R) |i| {
                m.cols_data[i][i] = 1;
            }
            return m;
        }

        pub fn fromVecCols(vecs: [C]Vector(R, T)) Self {
            var m: Self = undefined;
            inline for (0..C) |c| {
                m.cols_data[c] = vecs[c].v;
            }
            return m;
        }

        pub fn fromVecRows(vecs: [R]Vector(C, T)) Self {
            var m: Self = undefined;
            inline for (0..C) |c| {
                var col_arr: [R]T = undefined;
                inline for (0..R) |r| {
                    col_arr[r] = vecs[r].v[c];
                }
                m.cols_data[c] = col_arr;
            }
            return m;
        }

        pub fn get(self: Self, r: usize, c: usize) T {
            return self.cols_data[c][r];
        }

        pub fn set(self: *Self, r: usize, c: usize, value: T) void {
            self.cols_data[c][r] = value;
        }

        pub fn col(self: Self, c: usize) Vector(R, T) {
            return .{ .v = self.cols_data[c] };
        }

        pub fn setCol(self: *Self, c: usize, vec: Vector(R, T)) void {
            self.cols_data[c] = vec.v;
        }

        pub fn row(self: Self, r: usize) Vector(C, T) {
            var result: [C]T = undefined;
            inline for (0..C) |c| {
                result[c] = self.cols_data[c][r];
            }
            return .{ .v = result };
        }

        pub fn mul(self: Self, other: anytype) Matrix(R, @TypeOf(other).cols, T) {
            const OtherType = @TypeOf(other);

            comptime {
                if (C != OtherType.rows) @compileError("Cannot multiply: inner dimensions must match");
                if (T != OtherType.Scalar) @compileError("Cannot multiply: scalar types must match");
            }

            const c_new = OtherType.cols;
            var result: Matrix(R, c_new, T) = undefined;

            inline for (0..c_new) |j| {
                var col_result: ColVec = @splat(0);
                inline for (0..C) |k| {
                    const b_kj: ColVec = @splat(other.cols_data[j][k]);
                    col_result += self.cols_data[k] * b_kj;
                }
                result.cols_data[j] = col_result;
            }
            return result;
        }

        pub fn vecMul(self: Self, vec: Vector(C, T)) Vector(R, T) {
            var result: ColVec = @splat(0);
            inline for (0..C) |c| {
                const v_c: ColVec = @splat(vec.v[c]);
                result += self.cols_data[c] * v_c;
            }
            return .{ .v = result };
        }

        pub fn transpose(self: Self) Matrix(C, R, T) {
            var m: Matrix(C, R, T) = undefined;
            inline for (0..R) |r| {
                inline for (0..C) |c| {
                    m.cols_data[r][c] = self.cols_data[c][r];
                }
            }
            return m;
        }

        pub fn scale(self: Self, scalar: T) Self {
            var result: Self = undefined;
            const s: ColVec = @splat(scalar);
            inline for (0..C) |c| {
                result.cols_data[c] = self.cols_data[c] * s;
            }
            return result;
        }

        pub fn add(self: Self, other: Self) Self {
            var result: Self = undefined;
            inline for (0..C) |c| {
                result.cols_data[c] = self.cols_data[c] + other.cols_data[c];
            }
            return result;
        }

        pub fn sub(self: Self, other: Self) Self {
            var result: Self = undefined;
            inline for (0..C) |c| {
                result.cols_data[c] = self.cols_data[c] - other.cols_data[c];
            }
            return result;
        }

        pub fn eql(self: Self, other: Self) bool {
            inline for (0..C) |c| {
                inline for (0..R) |r| {
                    if (self.cols_data[c][r] != other.cols_data[c][r]) return false;
                }
            }
            return true;
        }

        pub fn approxEql(self: Self, other: Self, epsilon: T) bool {
            inline for (0..C) |c| {
                inline for (0..R) |r| {
                    if (@abs(self.cols_data[c][r] - other.cols_data[c][r]) > epsilon) return false;
                }
            }
            return true;
        }
    };
}

pub const Mat2 = Matrix(2, 2, f32);
pub const Mat3 = Matrix(3, 3, f32);
pub const Mat4 = Matrix(4, 4, f32);

pub const Mat2d = Matrix(2, 2, f64);
pub const Mat3d = Matrix(3, 3, f64);
pub const Mat4d = Matrix(4, 4, f64);

test "zeros" {
    const m = Matrix(2, 3, f32).zeros();
    inline for (0..3) |c| {
        inline for (0..2) |r| {
            try testing.expectEqual(0, m.get(r, c));
        }
    }
}

test "identity" {
    const identity = Mat3.identity();
    try testing.expectEqual(1, identity.get(0, 0));
    try testing.expectEqual(0, identity.get(0, 1));
    try testing.expectEqual(0, identity.get(1, 0));
    try testing.expectEqual(1, identity.get(1, 1));
    try testing.expectEqual(1, identity.get(2, 2));
}

test "identity 2x2" {
    const identity = Matrix(2, 2, i32).identity();
    try testing.expectEqual(1, identity.get(0, 0));
    try testing.expectEqual(0, identity.get(0, 1));
    try testing.expectEqual(0, identity.get(1, 0));
    try testing.expectEqual(1, identity.get(1, 1));
}

test "get and set" {
    var m = Matrix(2, 3, f32).zeros();

    m.set(0, 0, 1.0);
    m.set(0, 1, 2.0);
    m.set(0, 2, 3.0);
    m.set(1, 0, 4.0);
    m.set(1, 1, 5.0);
    m.set(1, 2, 6.0);

    try testing.expectEqual(1.0, m.get(0, 0));
    try testing.expectEqual(2.0, m.get(0, 1));
    try testing.expectEqual(3.0, m.get(0, 2));
    try testing.expectEqual(4.0, m.get(1, 0));
    try testing.expectEqual(5.0, m.get(1, 1));
    try testing.expectEqual(6.0, m.get(1, 2));
}

test "col and setCol" {
    var m = Mat3.identity();
    const c = m.col(0);
    try testing.expectEqual(1, c.x());
    try testing.expectEqual(0, c.y());
    try testing.expectEqual(0, c.z());

    const Vec3 = Vector(3, f32);
    m.setCol(1, Vec3.init(.{ 7, 8, 9 }));
    try testing.expectEqual(7, m.get(0, 1));
    try testing.expectEqual(8, m.get(1, 1));
    try testing.expectEqual(9, m.get(2, 1));
}

test "row" {
    var m = Mat3.zeros();
    m.set(0, 0, 1);
    m.set(0, 1, 2);
    m.set(0, 2, 3);
    const r = m.row(0);
    try testing.expectEqual(1, r.x());
    try testing.expectEqual(2, r.y());
    try testing.expectEqual(3, r.z());
}

test "mul zeros" {
    const m1 = Matrix(2, 3, f32).zeros();
    const m2 = Matrix(3, 2, f32).zeros();
    const result = m1.mul(m2);

    try testing.expectEqual(2, @TypeOf(result).rows);
    try testing.expectEqual(2, @TypeOf(result).cols);
    inline for (0..2) |c| {
        inline for (0..2) |r| {
            try testing.expectEqual(0, result.get(r, c));
        }
    }
}

test "mul with values" {
    // [ 1  2  3 ]     [ 7   8 ]
    // [ 4  5  6 ]  x  [ 9  10 ]
    //                 [ 11 12 ]
    var m1 = Matrix(2, 3, f32).zeros();
    m1.set(0, 0, 1.0);
    m1.set(0, 1, 2.0);
    m1.set(0, 2, 3.0);
    m1.set(1, 0, 4.0);
    m1.set(1, 1, 5.0);
    m1.set(1, 2, 6.0);

    var m2 = Matrix(3, 2, f32).zeros();
    m2.set(0, 0, 7.0);
    m2.set(0, 1, 8.0);
    m2.set(1, 0, 9.0);
    m2.set(1, 1, 10.0);
    m2.set(2, 0, 11.0);
    m2.set(2, 1, 12.0);

    // [ 58   64 ]
    // [ 139  154 ]
    const result = m1.mul(m2);

    try testing.expectEqual(58.0, result.get(0, 0));
    try testing.expectEqual(64.0, result.get(0, 1));
    try testing.expectEqual(139.0, result.get(1, 0));
    try testing.expectEqual(154.0, result.get(1, 1));
}

test "mul identity" {
    var m = Mat3.zeros();
    m.set(0, 0, 1.0);
    m.set(0, 1, 2.0);
    m.set(0, 2, 3.0);
    m.set(1, 0, 4.0);
    m.set(1, 1, 5.0);
    m.set(1, 2, 6.0);
    m.set(2, 0, 7.0);
    m.set(2, 1, 8.0);
    m.set(2, 2, 9.0);

    const identity = Mat3.identity();
    const result = m.mul(identity);

    try testing.expect(m.eql(result));
}

test "transpose" {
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
    var m = Mat3.zeros();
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

    const m = Mat3.fromVecCols(.{ col0, col1, col2 });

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

    const m = Mat3.fromVecRows(.{ row0, row1, row2 });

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
    // [ 1  2  3 ]   [ 1 ]   [ 14 ]
    // [ 4  5  6 ] x [ 2 ] = [ 32 ]
    // [ 7  8  9 ]   [ 3 ]   [ 50 ]
    var m = Mat3.zeros();
    m.set(0, 0, 1.0);
    m.set(0, 1, 2.0);
    m.set(0, 2, 3.0);
    m.set(1, 0, 4.0);
    m.set(1, 1, 5.0);
    m.set(1, 2, 6.0);
    m.set(2, 0, 7.0);
    m.set(2, 1, 8.0);
    m.set(2, 2, 9.0);

    const Vec3f = Vector(3, f32);
    const vec = Vec3f.init(.{ 1.0, 2.0, 3.0 });

    const result = m.vecMul(vec);

    try testing.expectEqual(14.0, result.x());
    try testing.expectEqual(32.0, result.y());
    try testing.expectEqual(50.0, result.z());
}

test "vecMul non-square" {
    // [ 1  2  3 ]   [ 1 ]   [ 14 ]
    // [ 4  5  6 ] x [ 2 ] = [ 32 ]
    //               [ 3 ]
    var m = Matrix(2, 3, f32).zeros();
    m.set(0, 0, 1.0);
    m.set(0, 1, 2.0);
    m.set(0, 2, 3.0);
    m.set(1, 0, 4.0);
    m.set(1, 1, 5.0);
    m.set(1, 2, 6.0);

    const Vec3f = Vector(3, f32);
    const vec = Vec3f.init(.{ 1.0, 2.0, 3.0 });

    const result = m.vecMul(vec);

    try testing.expectEqual(14.0, result.x());
    try testing.expectEqual(32.0, result.y());
}

test "vecMul identity" {
    const identity = Mat3.identity();
    const Vec3f = Vector(3, f32);
    const vec = Vec3f.init(.{ 5.0, 7.0, 9.0 });

    const result = identity.vecMul(vec);

    try testing.expectEqual(5.0, result.x());
    try testing.expectEqual(7.0, result.y());
    try testing.expectEqual(9.0, result.z());
}

test "scale" {
    var m = Mat2.identity();
    m.set(0, 1, 2);
    const scaled = m.scale(3);
    try testing.expectEqual(3, scaled.get(0, 0));
    try testing.expectEqual(6, scaled.get(0, 1));
    try testing.expectEqual(0, scaled.get(1, 0));
    try testing.expectEqual(3, scaled.get(1, 1));
}

test "add and sub" {
    var m1 = Mat2.identity();
    var m2 = Mat2.identity();
    m2.set(0, 1, 1);

    const sum = m1.add(m2);
    try testing.expectEqual(2, sum.get(0, 0));
    try testing.expectEqual(1, sum.get(0, 1));

    const diff = m1.sub(m2);
    try testing.expectEqual(0, diff.get(0, 0));
    try testing.expectEqual(-1, diff.get(0, 1));
}

test "Mat4 mul" {
    var m1 = Mat4.zeros();
    var m2 = Mat4.zeros();

    inline for (0..4) |i| {
        inline for (0..4) |j| {
            m1.set(i, j, @as(f32, @floatFromInt(i * 4 + j + 1)));
            m2.set(i, j, @as(f32, @floatFromInt((i * 4 + j + 1) * 2)));
        }
    }

    const result = m1.mul(m2);
    _ = result;
}

test "Mat4 vecMul identity" {
    const identity = Mat4.identity();
    const Vec4 = Vector(4, f32);
    const vec = Vec4.init(.{ 5, 7, 9, 11 });
    const result = identity.vecMul(vec);

    try testing.expectEqual(5, result.x());
    try testing.expectEqual(7, result.y());
    try testing.expectEqual(9, result.z());
    try testing.expectEqual(11, result.w());
}

test "large matrix" {
    const Mat8 = Matrix(8, 8, f32);
    const m = Mat8.identity();
    try testing.expectEqual(1, m.get(0, 0));
    try testing.expectEqual(1, m.get(7, 7));
    try testing.expectEqual(0, m.get(0, 7));
}
