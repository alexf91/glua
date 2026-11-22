// SPDX-License-Identifier: Apache-2.0

const zlua = @import("zlua");

pub const Foo = struct {
    fooInt: zlua.Integer,
    fooNumber: zlua.Number,
    fooString: []const u8,
};
