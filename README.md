# Glua

Glua is a glue code generator for C and Zig, used to create bindings for Lua.
It is powered by [Mako](https://www.makotemplates.org/).

## Building

The library can be built with CMake:

```bash
mkdir build
cmake -DWITH_TESTS=ON ..
make
```

By default, dependencies already installed on the system are used.
However, since the library is usually imported into another project and statically linked, targets already provided by the parent project are preferred.
The following targets can be provided:

- `lua::lua` for Lua 5.5 (either static or dynamic)
- `stb::stb` for [STB](http://github.com/nothings/stb)

Support for dynamic arrays is enabled by default, but can be deactivated by setting `GLUA_ENABLE_STB=OFF` during configuration.

## Usage

Define an interface in a YAML file.
See `tests/gluatypes.yaml` as an example.

Load the installed package with `find_package(glua)` and generate a target
with `glua_target()`:

```cmake
find_package(glua CONFIG REQUIRED)

# Create the target.
glua_target(
  gluatypes
  "${CMAKE_CURRENT_SOURCE_DIR}/gluatypes.yaml"
  "${CMAKE_CURRENT_BINARY_DIR}/generated/gluatypes.h"
)

# Link the generated header against the library.
target_link_libraries(my_target PRIVATE glua::glua)
```

`find_package(glua)` provides the `glua::glua` library target and the
`glua_target()` function.

## Usage with Zig

Glua can generate glue code for [Zig](https://ziglang.org/) using
[ziglua](https://github.com/natecraddock/ziglua) as the Lua binding.
Zig 0.17 or later is required, and the generator needs Python with Mako and
PyYAML installed. See `example-zig/` for a complete, runnable example.

### Dependencies

Declare `glua` and `zlua` in `build.zig.zon`:

```zig
.dependencies = .{
    .glua = .{
        .path = "path/to/glua",
    },
    .zlua = .{
        .url = "git+https://github.com/natecraddock/ziglua#8b2c14e0f9f89a9407dd7dd91752c7d8fd03cb62",
        .hash = "zlua-0.1.0-hGRpC8yYBQAtI5hy60lb1vK9Tc7s-Ouu0aMFe2Kdc3_s",
    },
},
```

### Schema and internal types

The schema references the internal types through the `headers` mapping, which
names the Zig module containing them (`gt` is the alias used by `iname`):

```yaml
---
name: Foo
iname: gt.Foo
headers:
    gt: gluatypes
fields:
    - name: fooInt
      type: Integer
    - name: fooNumber
      type: Number
    - name: fooString
      type: String
```

```zig
// gluatypes.zig
const zlua = @import("zlua");

pub const Foo = struct {
    fooInt: zlua.Integer,
    fooNumber: zlua.Number,
    fooString: []const u8,
};
```

### Building

In `build.zig`, generate the glue code and expose it as a module with
`glua.addGlua()`:

```zig
const glua = @import("glua");

pub fn build(b: *std.Build) !void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    const zlua_dep = b.dependency("zlua", .{ .target = target, .optimize = optimize });
    const zlua_mod = zlua_dep.module("zlua");

    // The module named by the schema's `headers` mapping.
    const types_mod = b.createModule(.{
        .root_source_file = b.path("gluatypes.zig"),
        .target = target,
        .optimize = optimize,
        .imports = &.{.{ .name = "zlua", .module = zlua_mod }},
    });

    const glua_dep = b.dependency("glua", .{ .target = target, .optimize = optimize });
    const glua_mod = glua.addGlua(b, glua_dep, .{
        .schemas = &.{b.path("gluatypes.yaml")},
        .imports = &.{
            .{ .name = "zlua", .module = zlua_mod },
            .{ .name = "gluatypes", .module = types_mod },
        },
        .target = target,
        .optimize = optimize,
        // Write the generated code to a real file (gitignored) so that the
        // language server can index it for autocomplete.
        .output = "glua.zig",
    });

    // Add `glua_mod` to your own module.
    const exe_mod = b.createModule(.{
        .root_source_file = b.path("main.zig"),
        .target = target,
        .optimize = optimize,
        .imports = &.{.{ .name = "glua", .module = glua_mod }},
    });
    // ...
}
```

The `output` option is optional. When it is omitted, the generated code is
only kept in the build cache, which the language server cannot index — so
`glua.Foo` and friends will not autocomplete. Set `output` to a path (relative
to the build root) and add it to `.gitignore` to get autocomplete.

### Using the generated code

The generated module provides one namespace per type with `read`, `push`,
`free`, and `clone` functions, plus array variants (`readArray`, `pushArray`,
`freeArray`, `cloneArray`, and the corresponding `*ArrayList` functions):

```zig
const glua = @import("glua");
const gt = @import("gluatypes");

const foo: gt.Foo = .{ .fooInt = 42, .fooNumber = 42.42, .fooString = "Hello" };
try glua.Foo.push(lua, foo);

const read = try glua.Foo.read(lua, -1);
defer glua.Foo.free(lua, read);
```

`read` fails with an error from `glua.Error` (for example `TypeError` or
`NilError`) when the value on the stack does not match the expected type.
