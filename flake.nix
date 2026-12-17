{
  description = "zig flake";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-parts.url = "github:hercules-ci/flake-parts";
    zig-flake.url = "github:mikastiv/zig-flake";
    zig-flake.inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs =
    inputs@{
      self,
      flake-parts,
      ...
    }:
    flake-parts.lib.mkFlake { inherit inputs; } {
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];

      perSystem =
        {
          pkgs,
          system,
          inputs',
          ...
        }:

        let
          zig = inputs'.zig-flake.packages.zig_0_17_1;
          runtimeLibs = [ ];
        in
        {
          devShells.default = pkgs.mkShell {
            buildInputs = runtimeLibs;
            nativeBuildInputs = [
              zig
              pkgs.pkg-config
            ]
            ++ pkgs.lib.optional (zig ? zls) zig.zls;

            LD_LIBRARY_PATH = pkgs.lib.makeLibraryPath (runtimeLibs);
          };

          packages.default = zig.makePackage {
            pname = "shokado";
            version = "0.1.1-alpha";
            src = pkgs.lib.fileset.toSource {
              root = ./.;
              fileset = pkgs.lib.fileset.unions [
                ./build.zig
                ./build.zig.zon
                ./shokado.zon
              ];
            };

            zigReleaseMode = "safe";

            depsHash = "sha256-PrKOL+jHciUU/PqKYRmqxSJEKRcVjeNd/SGKhB/ofRQ=";
            strictDeps = true;

            buildInputs = runtimeLibs;
            nativeBuildInputs = [
              pkgs.pkg-config
              pkgs.autoPatchelfHook
              pkgs.makeWrapper
            ];

            postInstall = ''
              wrapProgram "$out/bin/bto-c" --add-flags "-i $out/include"
              wrapProgram "$out/bin/bto-lsp" --add-flags "-i $out/include"
            '';
          };
        };
    };
}
