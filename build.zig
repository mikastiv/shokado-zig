const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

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
    shokado_lib.root_module.addCSourceFiles(.{ .root = shokado_dir, .files = shokado_src, .flags = flags });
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
    bento_lib.root_module.addCSourceFiles(.{ .root = bento_dir, .files = bento_src, .flags = flags });
    bento_lib.root_module.addIncludePath(shokado_dir);
    bento_lib.installHeadersDirectory(bento_dir, "", .{});
    addMacros(bento_lib, optimize);
    b.installArtifact(bento_lib);

    for (bin_src) |file| {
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
            &.{ file, "skd_host.c" }
        else
            &.{ file, "skd_host.c", "bto_host.c" };
        exe.root_module.addCSourceFiles(.{ .root = bin_dir, .files = files, .flags = flags });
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

const flags: []const []const u8 = &.{
    "-std=c11",
    "-fvisibility=hidden",
};

const bin_src: []const []const u8 = &.{
    "bto_c.c",
    "bto_lsp.c",
    "skd_dis.c",
    "skd_link.c",
    "skd_llc.c",
    "skd_opt.c",
    "skd_strip.c",
    "skd_val.c",
};

const shokado_src: []const []const u8 = &.{
    "skd_arena.c",
    "skd_common.c",
    "skd_const.c",
    "skd_context.c",
    "skd_eval.c",
    "skd_except.c",
    "skd_fmt.c",
    "skd_gen.c",
    "skd_gen_air.c",
    "skd_gen_bto.c",
    "skd_gen_dxil.c",
    "skd_gen_glsl.c",
    "skd_gen_llvmbc.c",
    "skd_gen_spirv.c",
    "skd_gen_vm.c",
    "skd_hash.c",
    "skd_ir.c",
    "skd_ir_clone.c",
    "skd_ir_eval.c",
    "skd_ir_image.c",
    "skd_ir_instance.c",
    "skd_ir_pass.c",
    "skd_ir_verify.c",
    "skd_link.c",
    "skd_lower_arith.c",
    "skd_lower_atomic.c",
    "skd_lower_columns.c",
    "skd_lower_cubes.c",
    "skd_lower_demote.c",
    "skd_lower_heaps.c",
    "skd_lower_inputs.c",
    "skd_lower_layers.c",
    "skd_lower_ranges.c",
    "skd_lower_simd.c",
    "skd_lower_spill.c",
    "skd_math.c",
    "skd_opt.c",
    "skd_opt_algebra.c",
    "skd_opt_bits.c",
    "skd_opt_cse.c",
    "skd_opt_dce.c",
    "skd_opt_fold.c",
    "skd_opt_ifconv.c",
    "skd_opt_inline.c",
    "skd_opt_loop.c",
    "skd_opt_mem.c",
    "skd_opt_mem2reg.c",
    "skd_opt_sroa.c",
    "skd_stream.c",
    "skd_system.c",
    "skd_table.c",
    "skd_type.c",
    "skd_vm.c",
    "skd_vm_loader.c",
};

const bento_src: []const []const u8 = &.{
    "bto_affine.c",
    "bto_build.c",
    "bto_compile.c",
    "bto_eval.c",
    "bto_lex.c",
    "bto_parse.c",
    "bto_sema.c",
};
