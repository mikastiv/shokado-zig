const std = @import("std");

const sources = @import("shokado.zon");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});
    const cflags: []const []const u8 = &.{
        "-std=c11",
        "-fvisibility=hidden",
    };

    const shokado = b.dependency("shokado", .{});
    const shokado_dir = shokado.path("src/lib/shokado");
    const bento_dir = shokado.path("src/lib/bento");
    const bin_dir = shokado.path("src/bin");

    const shokado_lib = b.addLibrary(.{
        .name = "shokado",
        .root_module = b.createModule(.{
            .target = target,
            .optimize = optimize,
            .link_libc = true,
        }),
    });
    shokado_lib.root_module.addCSourceFiles(.{ .root = shokado_dir, .files = &sources.shokado, .flags = cflags });
    shokado_lib.installHeadersDirectory(shokado_dir, "", .{});
    addMacros(shokado_lib, optimize);
    b.installArtifact(shokado_lib);

    const bento_lib = b.addLibrary(.{
        .name = "bento",
        .root_module = b.createModule(.{
            .target = target,
            .optimize = optimize,
            .link_libc = true,
        }),
    });
    bento_lib.root_module.addCSourceFiles(.{ .root = bento_dir, .files = &sources.bento, .flags = cflags });
    bento_lib.root_module.addIncludePath(shokado_dir);
    bento_lib.installHeadersDirectory(bento_dir, "", .{});
    addMacros(bento_lib, optimize);
    b.installArtifact(bento_lib);

    const bins: []const []const u8 = &sources.bins;
    for (bins) |file| {
        const stem = std.fs.path.stem(file);
        var buffer: [64]u8 = undefined;
        _ = std.mem.replace(u8, stem, "_", "-", &buffer);
        const name = buffer[0..stem.len];

        const exe = b.addExecutable(.{
            .name = name,
            .root_module = b.createModule(.{
                .target = target,
                .optimize = optimize,
                .link_libc = true,
            }),
        });

        const files: []const []const u8 = if (std.mem.startsWith(u8, file, "skd-"))
            &.{ file, sources.shokado_host }
        else
            &.{ file, sources.shokado_host, sources.bento_host };

        exe.root_module.addCSourceFiles(.{ .root = bin_dir, .files = files, .flags = cflags });
        exe.root_module.addIncludePath(shokado_dir);
        exe.root_module.addIncludePath(bento_dir);
        exe.root_module.linkLibrary(shokado_lib);
        exe.root_module.linkLibrary(bento_lib);
        addMacros(exe, optimize);
        b.installArtifact(exe);

        if (std.mem.eql(u8, name, "bto-c")) {
            const bto_c = b.addRunArtifact(exe);
            bto_c.addFileArg(shokado.path("std/std.bento"));
            bto_c.addArg("-o");
            const std_lib = bto_c.addOutputFileArg("std.sbc");
            b.addNamedLazyPath("bento-std", std_lib.dirname());
            const install_std = b.addInstallHeaderFile(std_lib, "std.sbc");
            b.getInstallStep().dependOn(&install_std.step);
        }
    }
}

fn addMacros(compile: *std.Build.Step.Compile, optimize: std.lang.Optimize) void {
    switch (optimize) {
        .debug => compile.root_module.addCMacro("BENTO_DEBUG", "1"),
        else => {},
    }
}
