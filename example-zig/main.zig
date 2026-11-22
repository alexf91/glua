// SPDX-License-Identifier: Apache-2.0

const std = @import("std");
const zlua = @import("zlua");
const glua = @import("glua");
const gt = @import("gluatypes");

pub fn main() !void {
    const lua = try zlua.Lua.init(std.heap.page_allocator);
    defer lua.deinit();

    // Construct a value.
    const foo: gt.Foo = .{
        .fooInt = 42,
        .fooNumber = 42.42,
        .fooString = "Hello, world!",
    };

    // Push it onto the Lua stack.
    try glua.Foo.push(lua, foo);

    // Read it back from the stack.
    const read = try glua.Foo.read(lua, -1);
    defer glua.Foo.free(lua, read);

    std.debug.print("{d} {d} {s}\n", .{ read.fooInt, read.fooNumber, read.fooString });
}
