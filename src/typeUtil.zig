pub inline fn isNum(comptime T: type) bool {
    const type_info = @typeInfo(T);
    return (type_info == .int or type_info == .float or type_info == .comptime_int or type_info == .comptime_float);
}
