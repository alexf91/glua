// SPDX-License-Identifier: Apache-2.0

const std = @import("std");
const glua = @import("glua");

pub fn build(b: *std.Build) !void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    // The zlua module used by both the internal types and the generated code.
    const zlua_dep = b.dependency("zlua", .{
        .target = target,
        .optimize = optimize,
    });
    const zlua_mod = zlua_dep.module("zlua");

    // The internal types referenced by the schema's `headers` mapping.
    const types_mod = b.createModule(.{
        .root_source_file = b.path("gluatypes.zig"),
        .target = target,
        .optimize = optimize,
        .imports = &.{.{ .name = "zlua", .module = zlua_mod }},
    });

    // Generate the glue code and expose it as a module.
    const glua_dep = b.dependency("glua", .{
        .target = target,
        .optimize = optimize,
    });
    const glua_mod = glua.addGlua(b, glua_dep, .{
        .schemas = &.{b.path("gluatypes.yaml")},
        .imports = &.{
            .{ .name = "zlua", .module = zlua_mod },
            .{ .name = "gluatypes", .module = types_mod },
        },
        .target = target,
        .optimize = optimize,
        .output = "glua.zig",
    });

    const exe_mod = b.createModule(.{
        .root_source_file = b.path("main.zig"),
        .target = target,
        .optimize = optimize,
        .imports = &.{
            .{ .name = "zlua", .module = zlua_mod },
            .{ .name = "glua", .module = glua_mod },
            .{ .name = "gluatypes", .module = types_mod },
        },
    });

    const exe = b.addExecutable(.{
        .name = "glua-example",
        .root_module = exe_mod,
    });
    b.installArtifact(exe);

    const run_cmd = b.addRunArtifact(exe);
    run_cmd.step.dependOn(b.getInstallStep());
    const run_step = b.step("run", "Run the example");
    run_step.dependOn(&run_cmd.step);
}
