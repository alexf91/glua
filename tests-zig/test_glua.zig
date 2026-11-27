// SPDX-License-Identifier: Apache-2.0

const std = @import("std");
const zlua = @import("zlua");
const glua = @import("generated/glua.zig");
const gt = @import("gluatypes.zig");

const Lua = zlua.Lua;
const Error = glua.Error;

/// Test fixture for an allocator and a Lua interpreter.
const TestContext = struct {
    allocator: std.mem.Allocator,
    lua: *Lua,

    fn setup() !TestContext {
        const allocator = std.testing.allocator;
        const lua = try Lua.init(allocator);

        return .{
            .allocator = allocator,
            .lua = lua,
        };
    }

    fn teardown(self: *TestContext) void {
        self.lua.deinit();
    }
};

fn checkStackLevel(L: *Lua, expected: i32) void {
    std.testing.expectEqual(expected, L.getTop()) catch @panic("Lua stack level mismatch");
}

test "init" {
    var ctx = try TestContext.setup();
    defer ctx.teardown();
}

test "read_integer_type_error_string" {
    var ctx = try TestContext.setup();
    defer ctx.teardown();

    _ = ctx.lua.pushString("42");
    defer checkStackLevel(ctx.lua, ctx.lua.getTop());
    const value = glua.Integer.read(ctx.lua, -1);
    try std.testing.expectError(Error.TypeError, value);
}

test "read_integer_type_error_number" {
    var ctx = try TestContext.setup();
    defer ctx.teardown();

    _ = ctx.lua.pushNumber(42.42);
    defer checkStackLevel(ctx.lua, ctx.lua.getTop());
    const value = glua.Integer.read(ctx.lua, -1);
    try std.testing.expectError(Error.TypeError, value);
}

test "read_integer_nil_error" {
    var ctx = try TestContext.setup();
    defer ctx.teardown();

    _ = ctx.lua.pushNil();
    defer checkStackLevel(ctx.lua, ctx.lua.getTop());
    const value = glua.Integer.read(ctx.lua, -1);
    try std.testing.expectError(Error.NilError, value);
}

test "read_integer_stack_error" {
    var ctx = try TestContext.setup();
    defer ctx.teardown();

    const valueZero = glua.Integer.read(ctx.lua, 0);
    try std.testing.expectError(Error.StackError, valueZero);

    const valueTop = glua.Integer.read(ctx.lua, ctx.lua.getTop() + 1);
    try std.testing.expectError(Error.StackError, valueTop);
}

test "read_integer_top" {
    var ctx = try TestContext.setup();
    defer ctx.teardown();

    _ = ctx.lua.pushInteger(42);
    defer checkStackLevel(ctx.lua, ctx.lua.getTop());
    const value = try glua.Integer.read(ctx.lua, -1);
    try std.testing.expectEqual(42, value);
}

test "read_integer_mid" {
    var ctx = try TestContext.setup();
    defer ctx.teardown();

    _ = ctx.lua.pushInteger(41);
    _ = ctx.lua.pushInteger(42);
    defer checkStackLevel(ctx.lua, ctx.lua.getTop());
    const value = try glua.Integer.read(ctx.lua, -2);
    try std.testing.expectEqual(41, value);
}

test "read_number_type_error_string" {
    var ctx = try TestContext.setup();
    defer ctx.teardown();

    _ = ctx.lua.pushString("42");
    defer checkStackLevel(ctx.lua, ctx.lua.getTop());
    const value = glua.Number.read(ctx.lua, -1);
    try std.testing.expectError(Error.TypeError, value);
}

test "read_number_nil_error" {
    var ctx = try TestContext.setup();
    defer ctx.teardown();

    _ = ctx.lua.pushNil();
    defer checkStackLevel(ctx.lua, ctx.lua.getTop());
    const value = glua.Number.read(ctx.lua, -1);
    try std.testing.expectError(Error.NilError, value);
}

test "read_number_stack_error" {
    var ctx = try TestContext.setup();
    defer ctx.teardown();

    const valueZero = glua.Number.read(ctx.lua, 0);
    try std.testing.expectError(Error.StackError, valueZero);

    const valueTop = glua.Number.read(ctx.lua, ctx.lua.getTop() + 1);
    try std.testing.expectError(Error.StackError, valueTop);
}

test "read_number_integer" {
    var ctx = try TestContext.setup();
    defer ctx.teardown();

    _ = ctx.lua.pushInteger(42);
    defer checkStackLevel(ctx.lua, ctx.lua.getTop());
    const value = try glua.Number.read(ctx.lua, -1);
    try std.testing.expectEqual(42.0, value);
}

test "read_number_top" {
    var ctx = try TestContext.setup();
    defer ctx.teardown();

    _ = ctx.lua.pushNumber(42.42);
    defer checkStackLevel(ctx.lua, ctx.lua.getTop());
    const value = try glua.Number.read(ctx.lua, -1);
    try std.testing.expectEqual(42.42, value);
}

test "read_number_mid" {
    var ctx = try TestContext.setup();
    defer ctx.teardown();

    _ = ctx.lua.pushNumber(41.41);
    _ = ctx.lua.pushNumber(42);
    defer checkStackLevel(ctx.lua, ctx.lua.getTop());
    const value = try glua.Number.read(ctx.lua, -2);
    try std.testing.expectEqual(41.41, value);
}

test "push_string" {
    var ctx = try TestContext.setup();
    defer ctx.teardown();

    try glua.String.push(ctx.lua, "Hello World!");
    defer checkStackLevel(ctx.lua, ctx.lua.getTop());
    const value = try ctx.lua.toString(-1);
    try std.testing.expectEqualStrings("Hello World!", value);
}

test "read_string" {
    var ctx = try TestContext.setup();
    defer ctx.teardown();

    _ = ctx.lua.pushString("Hello World!");
    defer checkStackLevel(ctx.lua, ctx.lua.getTop());
    const top = ctx.lua.getTop();
    const value = try glua.String.read(ctx.lua, -1);
    defer glua.String.free(ctx.lua, value);
    try std.testing.expectEqual(top, ctx.lua.getTop());
    try std.testing.expectEqualStrings("Hello World!", value);
}

test "read_string_nil_error" {
    var ctx = try TestContext.setup();
    defer ctx.teardown();

    _ = ctx.lua.pushNil();
    defer checkStackLevel(ctx.lua, ctx.lua.getTop());
    const value = glua.String.read(ctx.lua, -1);
    try std.testing.expectError(Error.NilError, value);
}

test "read_string_type_error" {
    var ctx = try TestContext.setup();
    defer ctx.teardown();

    _ = ctx.lua.pushInteger(42);
    defer checkStackLevel(ctx.lua, ctx.lua.getTop());
    const value = glua.String.read(ctx.lua, -1);
    try std.testing.expectError(Error.TypeError, value);
}

test "clone_string" {
    var ctx = try TestContext.setup();
    defer ctx.teardown();

    const value = try glua.String.clone(ctx.lua, "Hello World!");
    defer glua.String.free(ctx.lua, value);
    try std.testing.expectEqualStrings("Hello World!", value);
}

test "read_integer_array" {
    var ctx = try TestContext.setup();
    defer ctx.teardown();

    _ = try ctx.lua.doString("return {0, 1, 2, 3}");
    defer checkStackLevel(ctx.lua, ctx.lua.getTop());
    const values = try glua.Integer.readArray(ctx.lua, -1);
    defer glua.Integer.freeArray(ctx.lua, values);
    try std.testing.expectEqual(4, values.len);
    try std.testing.expectEqualSlices(zlua.Integer, &[_]zlua.Integer{ 0, 1, 2, 3 }, values);
}

test "read_integer_array_type_error" {
    var ctx = try TestContext.setup();
    defer ctx.teardown();

    _ = try ctx.lua.doString("return {0, 1, 2, '3'}");
    defer checkStackLevel(ctx.lua, ctx.lua.getTop());
    const values = glua.Integer.readArray(ctx.lua, -1);
    try std.testing.expectError(Error.TypeError, values);
}

test "push_read_integer_array" {
    var ctx = try TestContext.setup();
    defer ctx.teardown();

    try glua.Integer.pushArray(ctx.lua, &[_]zlua.Integer{ 0, 1, 2, 3 });
    defer checkStackLevel(ctx.lua, ctx.lua.getTop());
    const values = try glua.Integer.readArray(ctx.lua, -1);
    defer glua.Integer.freeArray(ctx.lua, values);
    try std.testing.expectEqualSlices(zlua.Integer, &[_]zlua.Integer{ 0, 1, 2, 3 }, values);
}

test "read_array_len_metamethod" {
    var ctx = try TestContext.setup();
    defer ctx.teardown();

    // `setmetatable` lives in the base library, which `Lua.init` does not open.
    ctx.lua.openBase();

    // A 3-element array whose `__len` metamethod reports 1. Lua 5.3+ uses
    // `lua_len`, which honors `__len`; Luau only exposes `lua_objlen`, the raw
    // length, which ignores it.
    _ = try ctx.lua.doString(
        \\local t = {10, 20, 30}
        \\setmetatable(t, {__len = function() return 1 end})
        \\return t
    );
    defer checkStackLevel(ctx.lua, ctx.lua.getTop());

    const values = try glua.Integer.readArray(ctx.lua, -1);
    defer glua.Integer.freeArray(ctx.lua, values);

    if (comptime zlua.lang == .luau) {
        try std.testing.expectEqual(3, values.len);
        try std.testing.expectEqualSlices(zlua.Integer, &[_]zlua.Integer{ 10, 20, 30 }, values);
    } else {
        try std.testing.expectEqual(1, values.len);
        try std.testing.expectEqualSlices(zlua.Integer, &[_]zlua.Integer{10}, values);
    }
}

test "push_read_number_array" {
    var ctx = try TestContext.setup();
    defer ctx.teardown();

    try glua.Number.pushArray(ctx.lua, &[_]zlua.Number{ 0.1, 1.2, 2.3, 3.4 });
    defer checkStackLevel(ctx.lua, ctx.lua.getTop());
    const values = try glua.Number.readArray(ctx.lua, -1);
    defer glua.Number.freeArray(ctx.lua, values);
    try std.testing.expectEqualSlices(zlua.Number, &[_]zlua.Number{ 0.1, 1.2, 2.3, 3.4 }, values);
}

test "push_read_string_array" {
    var ctx = try TestContext.setup();
    defer ctx.teardown();

    try glua.String.pushArray(ctx.lua, &[_][]const u8{ "ABC", "BCD", "CDE" });
    defer checkStackLevel(ctx.lua, ctx.lua.getTop());
    const values = try glua.String.readArray(ctx.lua, -1);
    defer glua.String.freeArray(ctx.lua, values);
    try std.testing.expectEqual(3, values.len);
    try std.testing.expectEqualStrings("ABC", values[0]);
    try std.testing.expectEqualStrings("BCD", values[1]);
    try std.testing.expectEqualStrings("CDE", values[2]);
}

test "read_string_array_type_error" {
    var ctx = try TestContext.setup();
    defer ctx.teardown();

    _ = try ctx.lua.doString("return {'ABC', 'DEF', 42}");
    defer checkStackLevel(ctx.lua, ctx.lua.getTop());

    const values = glua.String.readArray(ctx.lua, -1);
    try std.testing.expectError(Error.TypeError, values);
}

test "read_BaseType" {
    var ctx = try TestContext.setup();
    defer ctx.teardown();

    _ = try ctx.lua.doString(
        \\return {
        \\  valueInteger = 42,
        \\  valueNumber = 42.42,
        \\  valueString = 'ABC'
        \\}
    );
    defer checkStackLevel(ctx.lua, ctx.lua.getTop());
    const value = try glua.BaseType.read(ctx.lua, -1);
    defer glua.BaseType.free(ctx.lua, value);
    try std.testing.expectEqual(42, value.valueInteger);
    try std.testing.expectEqual(42.42, value.valueNumber);
    try std.testing.expectEqualStrings("ABC", value.valueString);
}

test "read_BaseType_type_error" {
    var ctx = try TestContext.setup();
    defer ctx.teardown();

    _ = try ctx.lua.doString(
        \\return {
        \\  valueInteger = 'A',
        \\  valueNumber = 42.42,
        \\  valueString = 'ABC'
        \\}
    );
    defer checkStackLevel(ctx.lua, ctx.lua.getTop());
    const value = glua.BaseType.read(ctx.lua, -1);
    try std.testing.expectError(glua.Error.TypeError, value);
}

test "read_BaseType_nil_error" {
    var ctx = try TestContext.setup();
    defer ctx.teardown();

    _ = try ctx.lua.doString(
        \\return {
        \\  valueNumber = 42.42,
        \\  valueString = 'ABC'
        \\}
    );
    defer checkStackLevel(ctx.lua, ctx.lua.getTop());
    const value = glua.BaseType.read(ctx.lua, -1);
    try std.testing.expectError(glua.Error.NilError, value);
}

test "clone_BaseType" {
    var ctx = try TestContext.setup();
    defer ctx.teardown();

    const value: gt.BaseType = .{
        .valueInteger = 42,
        .valueNumber = 42.42,
        .valueString = "ABC",
    };
    const copy = try glua.BaseType.clone(ctx.lua, value);
    defer glua.BaseType.free(ctx.lua, copy);
    try std.testing.expectEqual(42, copy.valueInteger);
    try std.testing.expectEqual(42.42, copy.valueNumber);
    try std.testing.expectEqualStrings("ABC", copy.valueString);
}

test "clone_BaseType_array" {
    var ctx = try TestContext.setup();
    defer ctx.teardown();

    const values = &[_]gt.BaseType{.{
        .valueInteger = 42,
        .valueNumber = 42.42,
        .valueString = "ABC",
    }};
    const copies = try glua.BaseType.cloneArray(ctx.lua, values);
    defer glua.BaseType.freeArray(ctx.lua, copies);
    try std.testing.expectEqual(42, copies[0].valueInteger);
    try std.testing.expectEqual(42.42, copies[0].valueNumber);
    try std.testing.expectEqualStrings("ABC", copies[0].valueString);
}

test "read_ArrayType" {
    var ctx = try TestContext.setup();
    defer ctx.teardown();

    _ = try ctx.lua.doString(
        \\return {
        \\  valueInteger = {42, 43, 44},
        \\  valueNumber = {42.42, 43.43, 44.44},
        \\  valueString = {'A', 'B', 'C'}
        \\}
    );
    defer checkStackLevel(ctx.lua, ctx.lua.getTop());
    const value = try glua.ArrayType.read(ctx.lua, -1);
    defer glua.ArrayType.free(ctx.lua, value);
    try std.testing.expectEqualSlices(zlua.Integer, &[_]zlua.Integer{ 42, 43, 44 }, value.valueInteger);
    try std.testing.expectEqualSlices(zlua.Number, &[_]zlua.Number{ 42.42, 43.43, 44.44 }, value.valueNumber);
    try std.testing.expectEqualStrings("A", value.valueString[0]);
    try std.testing.expectEqualStrings("B", value.valueString[1]);
    try std.testing.expectEqualStrings("C", value.valueString[2]);
}

test "clone_ArrayType" {
    var ctx = try TestContext.setup();
    defer ctx.teardown();

    _ = try ctx.lua.doString(
        \\return {
        \\  valueInteger = {42, 43, 44},
        \\  valueNumber = {42.42, 43.43, 44.44},
        \\  valueString = {'A', 'B', 'C'}
        \\}
    );
    defer checkStackLevel(ctx.lua, ctx.lua.getTop());
    const value = try glua.ArrayType.read(ctx.lua, -1);
    defer glua.ArrayType.free(ctx.lua, value);

    const copy = try glua.ArrayType.clone(ctx.lua, value);
    defer glua.ArrayType.free(ctx.lua, copy);

    try std.testing.expectEqualSlices(zlua.Integer, &[_]zlua.Integer{ 42, 43, 44 }, copy.valueInteger);
    try std.testing.expectEqualSlices(zlua.Number, &[_]zlua.Number{ 42.42, 43.43, 44.44 }, copy.valueNumber);
    try std.testing.expectEqualStrings("A", copy.valueString[0]);
    try std.testing.expectEqualStrings("B", copy.valueString[1]);
    try std.testing.expectEqualStrings("C", copy.valueString[2]);
}

test "read_OptionalDefaultType" {
    var ctx = try TestContext.setup();
    defer ctx.teardown();

    _ = try ctx.lua.doString("return {}");
    defer checkStackLevel(ctx.lua, ctx.lua.getTop());

    const value = try glua.OptionalDefaultType.read(ctx.lua, -1);
    defer glua.OptionalDefaultType.free(ctx.lua, value);
    try std.testing.expectEqual(42, value.valueInteger);
    try std.testing.expectEqual(42.42, value.valueNumber);
    try std.testing.expectEqualStrings("ABC", value.valueString orelse "null");
}

test "read_OptionalType" {
    var ctx = try TestContext.setup();
    defer ctx.teardown();

    _ = try ctx.lua.doString("return {}");
    defer checkStackLevel(ctx.lua, ctx.lua.getTop());

    const value = try glua.OptionalType.read(ctx.lua, -1);
    defer glua.OptionalType.free(ctx.lua, value);
    try std.testing.expectEqual(null, value.valueInteger);
    try std.testing.expectEqual(null, value.valueNumber);
    try std.testing.expectEqual(null, value.valueString);
}

test "read_DefaultType" {
    var ctx = try TestContext.setup();
    defer ctx.teardown();

    _ = try ctx.lua.doString("return {}");
    defer checkStackLevel(ctx.lua, ctx.lua.getTop());

    const value = try glua.DefaultType.read(ctx.lua, -1);
    defer glua.DefaultType.free(ctx.lua, value);
    try std.testing.expectEqual(42, value.valueInteger);
    try std.testing.expectEqual(42.42, value.valueNumber);
    try std.testing.expectEqualStrings("ABC", value.valueString);
}

test "read_ArrayListType" {
    var ctx = try TestContext.setup();
    defer ctx.teardown();

    _ = try ctx.lua.doString(
        \\return {
        \\  valueInteger = {42, 43, 44},
        \\  valueNumber = {42.42, 43.43, 44.44},
        \\  valueString = {'A', 'B', 'C'}
        \\}
    );
    defer checkStackLevel(ctx.lua, ctx.lua.getTop());
    const value = try glua.ArrayListType.read(ctx.lua, -1);
    defer glua.ArrayListType.free(ctx.lua, value);
    try std.testing.expectEqualSlices(zlua.Integer, &[_]zlua.Integer{ 42, 43, 44 }, value.valueInteger.items);
    try std.testing.expectEqualSlices(zlua.Number, &[_]zlua.Number{ 42.42, 43.43, 44.44 }, value.valueNumber.items);
    try std.testing.expectEqual(3, value.valueString.items.len);
    try std.testing.expectEqualStrings("A", value.valueString.items[0]);
    try std.testing.expectEqualStrings("B", value.valueString.items[1]);
    try std.testing.expectEqualStrings("C", value.valueString.items[2]);
}

test "read_ArrayListType_type_error" {
    var ctx = try TestContext.setup();
    defer ctx.teardown();

    _ = ctx.lua.pushInteger(42);
    defer checkStackLevel(ctx.lua, ctx.lua.getTop());
    const value = glua.ArrayListType.read(ctx.lua, -1);
    try std.testing.expectError(Error.TypeError, value);
}

test "read_ArrayListType_nil_error" {
    var ctx = try TestContext.setup();
    defer ctx.teardown();

    _ = try ctx.lua.doString("return {}");
    defer checkStackLevel(ctx.lua, ctx.lua.getTop());
    const value = glua.ArrayListType.read(ctx.lua, -1);
    try std.testing.expectError(Error.NilError, value);
}

test "clone_ArrayListType" {
    var ctx = try TestContext.setup();
    defer ctx.teardown();

    _ = try ctx.lua.doString(
        \\return {
        \\  valueInteger = {42, 43, 44},
        \\  valueNumber = {42.42, 43.43, 44.44},
        \\  valueString = {'A', 'B', 'C'}
        \\}
    );
    defer checkStackLevel(ctx.lua, ctx.lua.getTop());
    const value = try glua.ArrayListType.read(ctx.lua, -1);
    defer glua.ArrayListType.free(ctx.lua, value);

    const copy = try glua.ArrayListType.clone(ctx.lua, value);
    defer glua.ArrayListType.free(ctx.lua, copy);

    try std.testing.expectEqualSlices(zlua.Integer, &[_]zlua.Integer{ 42, 43, 44 }, copy.valueInteger.items);
    try std.testing.expectEqualSlices(zlua.Number, &[_]zlua.Number{ 42.42, 43.43, 44.44 }, copy.valueNumber.items);
    try std.testing.expectEqual(3, copy.valueString.items.len);
    try std.testing.expectEqualStrings("A", copy.valueString.items[0]);
    try std.testing.expectEqualStrings("B", copy.valueString.items[1]);
    try std.testing.expectEqualStrings("C", copy.valueString.items[2]);
}

test "read_integer_arraylist" {
    var ctx = try TestContext.setup();
    defer ctx.teardown();

    _ = try ctx.lua.doString("return {0, 1, 2, 3}");
    defer checkStackLevel(ctx.lua, ctx.lua.getTop());
    const values = try glua.Integer.readArrayList(ctx.lua, -1);
    defer glua.Integer.freeArrayList(ctx.lua, values);
    try std.testing.expectEqualSlices(zlua.Integer, &[_]zlua.Integer{ 0, 1, 2, 3 }, values.items);
}

test "read_integer_arraylist_type_error" {
    var ctx = try TestContext.setup();
    defer ctx.teardown();

    _ = try ctx.lua.doString("return {0, 1, 2, '3'}");
    defer checkStackLevel(ctx.lua, ctx.lua.getTop());
    const values = glua.Integer.readArrayList(ctx.lua, -1);
    try std.testing.expectError(Error.TypeError, values);
}

test "push_read_integer_arraylist" {
    var ctx = try TestContext.setup();
    defer ctx.teardown();

    var list = std.ArrayList(zlua.Integer).empty;
    defer list.deinit(ctx.allocator);
    try list.appendSlice(ctx.allocator, &[_]zlua.Integer{ 0, 1, 2, 3 });

    try glua.Integer.pushArrayList(ctx.lua, list);
    defer checkStackLevel(ctx.lua, ctx.lua.getTop());
    const values = try glua.Integer.readArrayList(ctx.lua, -1);
    defer glua.Integer.freeArrayList(ctx.lua, values);
    try std.testing.expectEqualSlices(zlua.Integer, &[_]zlua.Integer{ 0, 1, 2, 3 }, values.items);
}

test "push_read_string_arraylist" {
    var ctx = try TestContext.setup();
    defer ctx.teardown();

    var list = std.ArrayList([]const u8).empty;
    defer list.deinit(ctx.allocator);
    try list.appendSlice(ctx.allocator, &[_][]const u8{ "ABC", "BCD", "CDE" });

    try glua.String.pushArrayList(ctx.lua, list);
    defer checkStackLevel(ctx.lua, ctx.lua.getTop());
    const values = try glua.String.readArrayList(ctx.lua, -1);
    defer glua.String.freeArrayList(ctx.lua, values);
    try std.testing.expectEqual(3, values.items.len);
    try std.testing.expectEqualStrings("ABC", values.items[0]);
    try std.testing.expectEqualStrings("BCD", values.items[1]);
    try std.testing.expectEqualStrings("CDE", values.items[2]);
}

test "push_read_BaseType" {
    var ctx = try TestContext.setup();
    defer ctx.teardown();

    const value: gt.BaseType = .{
        .valueInteger = 42,
        .valueNumber = 42.42,
        .valueString = "ABC",
    };
    try glua.BaseType.push(ctx.lua, value);
    defer checkStackLevel(ctx.lua, ctx.lua.getTop());
    const read = try glua.BaseType.read(ctx.lua, -1);
    defer glua.BaseType.free(ctx.lua, read);
    try std.testing.expectEqual(42, read.valueInteger);
    try std.testing.expectEqual(42.42, read.valueNumber);
    try std.testing.expectEqualStrings("ABC", read.valueString);
}

test "push_read_OptionalType" {
    var ctx = try TestContext.setup();
    defer ctx.teardown();

    const value: gt.OptionalType = .{
        .valueInteger = 42,
        .valueNumber = null,
        .valueString = "ABC",
    };
    try glua.OptionalType.push(ctx.lua, value);
    defer checkStackLevel(ctx.lua, ctx.lua.getTop());
    const read = try glua.OptionalType.read(ctx.lua, -1);
    defer glua.OptionalType.free(ctx.lua, read);
    try std.testing.expectEqual(42, read.valueInteger.?);
    try std.testing.expectEqual(null, read.valueNumber);
    try std.testing.expectEqualStrings("ABC", read.valueString.?);
}

test "push_read_OptionalDefaultType" {
    var ctx = try TestContext.setup();
    defer ctx.teardown();

    const value: gt.OptionalDefaultType = .{
        .valueInteger = 42,
        .valueNumber = 42.42,
        .valueString = "ABC",
    };
    try glua.OptionalDefaultType.push(ctx.lua, value);
    defer checkStackLevel(ctx.lua, ctx.lua.getTop());
    const read = try glua.OptionalDefaultType.read(ctx.lua, -1);
    defer glua.OptionalDefaultType.free(ctx.lua, read);
    try std.testing.expectEqual(42, read.valueInteger.?);
    try std.testing.expectEqual(42.42, read.valueNumber.?);
    try std.testing.expectEqualStrings("ABC", read.valueString.?);
}

test "push_read_DefaultType" {
    var ctx = try TestContext.setup();
    defer ctx.teardown();

    const value: gt.DefaultType = .{
        .valueInteger = 42,
        .valueNumber = 42.42,
        .valueString = "ABC",
    };
    try glua.DefaultType.push(ctx.lua, value);
    defer checkStackLevel(ctx.lua, ctx.lua.getTop());
    const read = try glua.DefaultType.read(ctx.lua, -1);
    defer glua.DefaultType.free(ctx.lua, read);
    try std.testing.expectEqual(42, read.valueInteger);
    try std.testing.expectEqual(42.42, read.valueNumber);
    try std.testing.expectEqualStrings("ABC", read.valueString);
}

test "push_read_ArrayType" {
    var ctx = try TestContext.setup();
    defer ctx.teardown();

    var ints = [_]zlua.Integer{ 42, 43, 44 };
    var nums = [_]zlua.Number{ 42.42, 43.43, 44.44 };
    var strs = [_][]const u8{ "A", "B", "C" };
    const value: gt.ArrayType = .{
        .valueInteger = &ints,
        .valueNumber = &nums,
        .valueString = &strs,
    };
    try glua.ArrayType.push(ctx.lua, value);
    defer checkStackLevel(ctx.lua, ctx.lua.getTop());
    const read = try glua.ArrayType.read(ctx.lua, -1);
    defer glua.ArrayType.free(ctx.lua, read);
    try std.testing.expectEqualSlices(zlua.Integer, &[_]zlua.Integer{ 42, 43, 44 }, read.valueInteger);
    try std.testing.expectEqualSlices(zlua.Number, &[_]zlua.Number{ 42.42, 43.43, 44.44 }, read.valueNumber);
    try std.testing.expectEqualStrings("A", read.valueString[0]);
    try std.testing.expectEqualStrings("B", read.valueString[1]);
    try std.testing.expectEqualStrings("C", read.valueString[2]);
}

test "push_read_ArrayListType" {
    var ctx = try TestContext.setup();
    defer ctx.teardown();

    var ints = std.ArrayList(zlua.Integer).empty;
    defer ints.deinit(ctx.allocator);
    try ints.appendSlice(ctx.allocator, &[_]zlua.Integer{ 42, 43, 44 });

    var nums = std.ArrayList(zlua.Number).empty;
    defer nums.deinit(ctx.allocator);
    try nums.appendSlice(ctx.allocator, &[_]zlua.Number{ 42.42, 43.43, 44.44 });

    var strs = std.ArrayList([]const u8).empty;
    defer strs.deinit(ctx.allocator);
    try strs.appendSlice(ctx.allocator, &[_][]const u8{ "A", "B", "C" });

    const value: gt.ArrayListType = .{
        .valueInteger = ints,
        .valueNumber = nums,
        .valueString = strs,
    };
    try glua.ArrayListType.push(ctx.lua, value);
    defer checkStackLevel(ctx.lua, ctx.lua.getTop());
    const read = try glua.ArrayListType.read(ctx.lua, -1);
    defer glua.ArrayListType.free(ctx.lua, read);
    try std.testing.expectEqualSlices(zlua.Integer, &[_]zlua.Integer{ 42, 43, 44 }, read.valueInteger.items);
    try std.testing.expectEqualSlices(zlua.Number, &[_]zlua.Number{ 42.42, 43.43, 44.44 }, read.valueNumber.items);
    try std.testing.expectEqualStrings("A", read.valueString.items[0]);
    try std.testing.expectEqualStrings("B", read.valueString.items[1]);
    try std.testing.expectEqualStrings("C", read.valueString.items[2]);
}

test "read_ComplexType" {
    var ctx = try TestContext.setup();
    defer ctx.teardown();

    _ = try ctx.lua.doString(
        \\return {
        \\  baseA = { valueInteger = 42, valueNumber = 42.42, valueString = 'A' },
        \\  baseB = { valueInteger = 43, valueNumber = 43.43, valueString = 'B' }
        \\}
    );
    defer checkStackLevel(ctx.lua, ctx.lua.getTop());
    const value = try glua.ComplexType.read(ctx.lua, -1);
    defer glua.ComplexType.free(ctx.lua, value);
    try std.testing.expectEqual(42, value.baseA.valueInteger);
    try std.testing.expectEqual(42.42, value.baseA.valueNumber);
    try std.testing.expectEqualStrings("A", value.baseA.valueString);
    try std.testing.expectEqual(43, value.baseB.valueInteger);
    try std.testing.expectEqual(43.43, value.baseB.valueNumber);
    try std.testing.expectEqualStrings("B", value.baseB.valueString);
}

test "clone_ComplexType" {
    var ctx = try TestContext.setup();
    defer ctx.teardown();

    _ = try ctx.lua.doString(
        \\return {
        \\  baseA = { valueInteger = 42, valueNumber = 42.42, valueString = 'A' },
        \\  baseB = { valueInteger = 43, valueNumber = 43.43, valueString = 'B' }
        \\}
    );
    defer checkStackLevel(ctx.lua, ctx.lua.getTop());
    const value = try glua.ComplexType.read(ctx.lua, -1);
    defer glua.ComplexType.free(ctx.lua, value);

    const copy = try glua.ComplexType.clone(ctx.lua, value);
    defer glua.ComplexType.free(ctx.lua, copy);
    try std.testing.expectEqual(42, copy.baseA.valueInteger);
    try std.testing.expectEqual(42.42, copy.baseA.valueNumber);
    try std.testing.expectEqualStrings("A", copy.baseA.valueString);
    try std.testing.expectEqual(43, copy.baseB.valueInteger);
    try std.testing.expectEqual(43.43, copy.baseB.valueNumber);
    try std.testing.expectEqualStrings("B", copy.baseB.valueString);
}

test "push_read_ComplexType" {
    var ctx = try TestContext.setup();
    defer ctx.teardown();

    const value: gt.ComplexType = .{
        .baseA = .{ .valueInteger = 42, .valueNumber = 42.42, .valueString = "A" },
        .baseB = .{ .valueInteger = 43, .valueNumber = 43.43, .valueString = "B" },
    };
    try glua.ComplexType.push(ctx.lua, value);
    defer checkStackLevel(ctx.lua, ctx.lua.getTop());
    const read = try glua.ComplexType.read(ctx.lua, -1);
    defer glua.ComplexType.free(ctx.lua, read);
    try std.testing.expectEqual(42, read.baseA.valueInteger);
    try std.testing.expectEqual(42.42, read.baseA.valueNumber);
    try std.testing.expectEqualStrings("A", read.baseA.valueString);
    try std.testing.expectEqual(43, read.baseB.valueInteger);
    try std.testing.expectEqual(43.43, read.baseB.valueNumber);
    try std.testing.expectEqualStrings("B", read.baseB.valueString);
}

test "read_ComplexTypeOpt" {
    var ctx = try TestContext.setup();
    defer ctx.teardown();

    _ = try ctx.lua.doString(
        \\return {
        \\  baseA = { valueInteger = 42, valueNumber = 42.42, valueString = 'A' }
        \\}
    );
    defer checkStackLevel(ctx.lua, ctx.lua.getTop());
    const value = try glua.ComplexTypeOpt.read(ctx.lua, -1);
    defer glua.ComplexTypeOpt.free(ctx.lua, value);
    try std.testing.expectEqual(42, value.baseA.?.valueInteger);
    try std.testing.expectEqual(null, value.baseB);
}

test "clone_ComplexTypeOpt" {
    var ctx = try TestContext.setup();
    defer ctx.teardown();

    const value: gt.ComplexTypeOpt = .{
        .baseA = .{ .valueInteger = 42, .valueNumber = 42.42, .valueString = "A" },
        .baseB = null,
    };
    const copy = try glua.ComplexTypeOpt.clone(ctx.lua, value);
    defer glua.ComplexTypeOpt.free(ctx.lua, copy);
    try std.testing.expectEqual(42, copy.baseA.?.valueInteger);
    try std.testing.expectEqual(null, copy.baseB);
}

test "push_read_ComplexTypeOpt" {
    var ctx = try TestContext.setup();
    defer ctx.teardown();

    const value: gt.ComplexTypeOpt = .{
        .baseA = .{ .valueInteger = 42, .valueNumber = 42.42, .valueString = "A" },
        .baseB = null,
    };
    try glua.ComplexTypeOpt.push(ctx.lua, value);
    defer checkStackLevel(ctx.lua, ctx.lua.getTop());
    const read = try glua.ComplexTypeOpt.read(ctx.lua, -1);
    defer glua.ComplexTypeOpt.free(ctx.lua, read);
    try std.testing.expectEqual(42, read.baseA.?.valueInteger);
    try std.testing.expectEqual(null, read.baseB);
}

test "read_ArrayTypeOpt" {
    var ctx = try TestContext.setup();
    defer ctx.teardown();

    _ = try ctx.lua.doString("return { valueInteger = {42, 43, 44} }");
    defer checkStackLevel(ctx.lua, ctx.lua.getTop());
    const value = try glua.ArrayTypeOpt.read(ctx.lua, -1);
    defer glua.ArrayTypeOpt.free(ctx.lua, value);
    try std.testing.expectEqualSlices(zlua.Integer, &[_]zlua.Integer{ 42, 43, 44 }, value.valueInteger.?);
    try std.testing.expectEqual(null, value.valueNumber);
    try std.testing.expectEqual(null, value.valueString);
}

test "clone_ArrayTypeOpt" {
    var ctx = try TestContext.setup();
    defer ctx.teardown();

    var ints = [_]zlua.Integer{ 42, 43, 44 };
    const value: gt.ArrayTypeOpt = .{
        .valueInteger = &ints,
        .valueNumber = null,
        .valueString = null,
    };
    const copy = try glua.ArrayTypeOpt.clone(ctx.lua, value);
    defer glua.ArrayTypeOpt.free(ctx.lua, copy);
    try std.testing.expectEqualSlices(zlua.Integer, &[_]zlua.Integer{ 42, 43, 44 }, copy.valueInteger.?);
    try std.testing.expectEqual(null, copy.valueNumber);
    try std.testing.expectEqual(null, copy.valueString);
}

test "push_read_ArrayTypeOpt" {
    var ctx = try TestContext.setup();
    defer ctx.teardown();

    var ints = [_]zlua.Integer{ 42, 43, 44 };
    const value: gt.ArrayTypeOpt = .{
        .valueInteger = &ints,
        .valueNumber = null,
        .valueString = null,
    };
    try glua.ArrayTypeOpt.push(ctx.lua, value);
    defer checkStackLevel(ctx.lua, ctx.lua.getTop());
    const read = try glua.ArrayTypeOpt.read(ctx.lua, -1);
    defer glua.ArrayTypeOpt.free(ctx.lua, read);
    try std.testing.expectEqualSlices(zlua.Integer, &[_]zlua.Integer{ 42, 43, 44 }, read.valueInteger.?);
    try std.testing.expectEqual(null, read.valueNumber);
    try std.testing.expectEqual(null, read.valueString);
}

test "read_EmptyType" {
    var ctx = try TestContext.setup();
    defer ctx.teardown();

    _ = try ctx.lua.doString("return {}");
    defer checkStackLevel(ctx.lua, ctx.lua.getTop());
    const value = try glua.EmptyType.read(ctx.lua, -1);
    defer glua.EmptyType.free(ctx.lua, value);
}

test "read_EmptyType_type_error" {
    var ctx = try TestContext.setup();
    defer ctx.teardown();

    _ = ctx.lua.pushInteger(42);
    defer checkStackLevel(ctx.lua, ctx.lua.getTop());
    const value = glua.EmptyType.read(ctx.lua, -1);
    try std.testing.expectError(Error.TypeError, value);
}

test "push_read_EmptyType" {
    var ctx = try TestContext.setup();
    defer ctx.teardown();

    const value: gt.EmptyType = .{};
    try glua.EmptyType.push(ctx.lua, value);
    defer checkStackLevel(ctx.lua, ctx.lua.getTop());
    const read = try glua.EmptyType.read(ctx.lua, -1);
    defer glua.EmptyType.free(ctx.lua, read);
}

test "clone_EmptyType" {
    var ctx = try TestContext.setup();
    defer ctx.teardown();

    const value: gt.EmptyType = .{};
    const copy = try glua.EmptyType.clone(ctx.lua, value);
    defer glua.EmptyType.free(ctx.lua, copy);
}

test "push_luaref_nil" {
    var ctx = try TestContext.setup();
    defer ctx.teardown();

    try glua.LuaRef.push(ctx.lua, zlua.ref_nil);
    defer checkStackLevel(ctx.lua, ctx.lua.getTop());
    try std.testing.expect(ctx.lua.isNil(-1));
}

test "push_luaref_noref" {
    var ctx = try TestContext.setup();
    defer ctx.teardown();

    try std.testing.expectError(Error.RefError, glua.LuaRef.push(ctx.lua, zlua.no_ref));
}

test "push_luaref_invalid" {
    var ctx = try TestContext.setup();
    defer ctx.teardown();

    try std.testing.expectError(Error.RefError, glua.LuaRef.push(ctx.lua, 424242));
}

test "read_push_luaref" {
    var ctx = try TestContext.setup();
    defer ctx.teardown();

    _ = ctx.lua.pushInteger(42);
    const ref = try glua.LuaRef.read(ctx.lua, -1);
    defer glua.LuaRef.free(ctx.lua, ref);

    try glua.LuaRef.push(ctx.lua, ref);
    try std.testing.expectEqual(42, try ctx.lua.toInteger(-1));
}

test "clone_luaref" {
    var ctx = try TestContext.setup();
    defer ctx.teardown();

    _ = ctx.lua.pushInteger(42);
    const ref = try glua.LuaRef.read(ctx.lua, -1);
    defer glua.LuaRef.free(ctx.lua, ref);

    const copy = try glua.LuaRef.clone(ctx.lua, ref);
    defer glua.LuaRef.free(ctx.lua, copy);

    try glua.LuaRef.push(ctx.lua, copy);
    try std.testing.expectEqual(42, try ctx.lua.toInteger(-1));
}

test "read_LuaRefType" {
    var ctx = try TestContext.setup();
    defer ctx.teardown();

    _ = try ctx.lua.doString("return { value = 42 }");
    const value = try glua.LuaRefType.read(ctx.lua, -1);
    defer glua.LuaRefType.free(ctx.lua, value);

    try glua.LuaRef.push(ctx.lua, value.value);
    try std.testing.expectEqual(42, try ctx.lua.toInteger(-1));
}

test "clone_LuaRefType" {
    var ctx = try TestContext.setup();
    defer ctx.teardown();

    _ = try ctx.lua.doString("return { value = 42 }");
    const value = try glua.LuaRefType.read(ctx.lua, -1);
    defer glua.LuaRefType.free(ctx.lua, value);

    const copy = try glua.LuaRefType.clone(ctx.lua, value);
    defer glua.LuaRefType.free(ctx.lua, copy);

    try glua.LuaRef.push(ctx.lua, copy.value);
    try std.testing.expectEqual(42, try ctx.lua.toInteger(-1));
}

test "push_read_LuaRefType" {
    var ctx = try TestContext.setup();
    defer ctx.teardown();

    _ = ctx.lua.pushInteger(42);
    const ref = try glua.LuaRef.read(ctx.lua, -1);
    defer glua.LuaRef.free(ctx.lua, ref);

    const value: gt.LuaRefType = .{ .value = ref };
    try glua.LuaRefType.push(ctx.lua, value);

    const read = try glua.LuaRefType.read(ctx.lua, -1);
    defer glua.LuaRefType.free(ctx.lua, read);

    try glua.LuaRef.push(ctx.lua, read.value);
    try std.testing.expectEqual(42, try ctx.lua.toInteger(-1));
}
