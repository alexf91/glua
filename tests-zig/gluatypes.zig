// SPDX-License-Identifier: Apache-2.0

const std = @import("std");
const zlua = @import("zlua");

pub const BaseType = struct {
    valueInteger: zlua.Integer,
    valueNumber: zlua.Number,
    valueString: []const u8,
};

pub const ComplexType = struct {
    baseA: BaseType,
    baseB: BaseType,
};

pub const ComplexTypeOpt = struct {
    baseA: ?BaseType,
    baseB: ?BaseType,
};

pub const OptionalDefaultType = struct {
    valueInteger: ?zlua.Integer = 42,
    valueNumber: ?zlua.Number = 42.42,
    valueString: ?[]const u8 = "ABC",
};

pub const OptionalType = struct {
    valueInteger: ?zlua.Integer,
    valueNumber: ?zlua.Number,
    valueString: ?[]const u8,
};

pub const DefaultType = struct {
    valueInteger: zlua.Integer = 42,
    valueNumber: zlua.Number = 42.42,
    valueString: []const u8 = "ABC",
};

pub const ArrayType = struct {
    valueInteger: []zlua.Integer,
    valueNumber: []zlua.Number,
    valueString: [][]const u8,
};

pub const ArrayTypeOpt = struct {
    valueInteger: ?[]zlua.Integer,
    valueNumber: ?[]zlua.Number,
    valueString: ?[][]const u8,
};

pub const ArrayListType = struct {
    valueInteger: std.ArrayList(zlua.Integer),
    valueNumber: std.ArrayList(zlua.Number),
    valueString: std.ArrayList([]const u8),
};

pub const EmptyType = struct {};

pub const LuaRefType = struct {
    value: i32,
};
