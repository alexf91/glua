// SPDX-License-Identifier: Apache-2.0

const std = @import("std");

/// Options for `addGlua`.
pub const AddGluaOptions = struct {
    /// YAML schema files describing the interface.
    schemas: []const std.Build.LazyPath,
    /// Modules imported by the generated code. This must include `zlua` and
    /// every module referenced by the schemas' `headers` mapping.
    imports: []const std.Build.Module.Import,
    target: std.Build.ResolvedTarget,
    optimize: std.builtin.Optimize,
};

/// Generate glue code from the given schemas and return a module that can be
/// added to another module with `mod.addImport("glua", glua_module)`.
///
/// `glua_dep` is the result of `b.dependency("glua", .{ ... })`.
pub fn addGlua(
    b: *std.Build,
    glua_dep: *std.Build.Dependency,
    options: AddGluaOptions,
) *std.Build.Module {
    // Generate the glue code from the schemas.
    const generate = b.addSystemCommand(&.{"sh"});
    generate.addFileArg(glua_dep.path("tools/glua-generate"));
    generate.addArgs(&.{ "--language", "zig" });
    for (options.schemas) |schema| generate.addFileArg(schema);

    // Format the generated code.
    const fmt = b.addSystemCommand(&.{ b.graph.zig_exe, "fmt", "--stdin" });
    fmt.setStdIn(.{ .lazy_path = generate.captureStdOut(.{}) });

    // Expose the generated code as a module.
    return b.createModule(.{
        .root_source_file = fmt.captureStdOut(.{ .basename = "glua.zig" }),
        .target = options.target,
        .optimize = options.optimize,
        .imports = options.imports,
    });
}

pub fn build(b: *std.Build) !void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    const zlua_dep = b.dependency("zlua", .{
        .target = target,
        .optimize = optimize,
    });

    // Generate and format gluatypes.zig.
    const generate = b.addSystemCommand(&.{
        "sh",
        "-c",
        "mkdir -p tests-zig/generated && tools/glua-generate --language zig tests-zig/gluatypes.yaml | zig fmt --stdin > tests-zig/generated/glua.zig",
        //"mkdir -p tests-zig/generated && tools/glua-generate --language zig tests-zig/gluatypes.yaml > tests-zig/generated/glua.zig",
    });
    generate.has_side_effects = true;

    const generated_file = generate.addOutputFileArg("tests-zig/generated/glua.zig");

    // Expose the generated file as a module.
    const glua_mod = b.createModule(.{
        .root_source_file = generated_file,
        .target = target,
        .optimize = optimize,
    });

    const test_mod = b.createModule(.{
        .root_source_file = b.path("tests-zig/test_glua.zig"),
        .target = target,
        .optimize = optimize,
        .imports = &.{ .{
            .name = "zlua",
            .module = zlua_dep.module("zlua"),
        }, .{
            .name = "glua",
            .module = glua_mod,
        } },
    });

    // Filter for tests by adding `-Dtest-filter=<testname>` to the build command.
    const test_filter = b.option(
        []const u8,
        "test-filter",
        "Filter tests by substring",
    );
    const filters: []const []const u8 =
        if (test_filter) |filter| &.{filter} else &.{};

    const tests = b.addTest(.{
        .root_module = test_mod,
        .filters = filters,
    });

    const run_tests = b.addRunArtifact(tests);
    run_tests.has_side_effects = true;
    const test_step = b.step("test", "Run tests");
    test_step.dependOn(&run_tests.step);
}
