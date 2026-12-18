# SPDX-License-Identifier: Apache-2.0
# SPDX-FileCopyrightText: 2026 RVLab Contributors
{
  description = "RISC-V Lab (rvlab) development environment";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-26.11";
    # Do not let vivado-slim follow our nixpkgs: it pins its own nixpkgs so
    # that a nixpkgs update does not trigger a rebuild of the Vivado install.
    vivado-slim.url = "github:tub-msc/vivado-slim-nix";
  };

  outputs =
    {
      self,
      nixpkgs,
      vivado-slim,
    }:
    let
      system = "x86_64-linux";
      pkgs = import nixpkgs {
        inherit system;
        overlays = [ vivado-slim.overlays.default ];
      };
      inherit (pkgs) lib;

      python = pkgs.python3.override {
        self = python;
        packageOverrides = pyself: pysuper: {
          notcl = pyself.buildPythonPackage rec {
            pname = "notcl";
            version = "0.5.1";
            pyproject = true;
            src = pyself.fetchPypi {
              inherit pname version;
              hash = "sha256-7ubd9KLzUCqdqzAmEWfEKytKsmbK35FytYuZrRAmN40=";
            };
            build-system = with pyself; [
              setuptools
              setuptools-scm
            ];
            pythonImportsCheck = [ "notcl" ];
            meta = {
              description = "Replace Tcl scripting with Python";
              homepage = "https://github.com/TobiasKaiser/notcl";
              license = lib.licenses.asl20;
            };
          };

          pydesignflow = pyself.buildPythonPackage rec {
            pname = "pydesignflow";
            version = "0.6.0";
            pyproject = true;
            src = pyself.fetchPypi {
              inherit pname version;
              hash = "sha256-k8scEY2bmh5VqyBxf8OmRV+PUeQuuNKdpLcLhstpeZc=";
            };
            build-system = with pyself; [
              setuptools
              setuptools-scm
            ];
            dependencies = with pyself; [
              tabulate
              argcomplete
            ];
            pythonImportsCheck = [ "pydesignflow" ];
            meta = {
              description = "Micro-Framework for FPGA / VLSI Design Flow in Python";
              homepage = "https://github.com/TobiasKaiser/pydesignflow";
              license = lib.licenses.asl20;
              mainProgram = "flow";
            };
          };
        };
      };

      # Python with everything from requirements.txt (flow + docs).
      pythonEnv = python.withPackages (
        ps: with ps; [
          pydesignflow
          notcl
          hjson
          pyelftools
          mistletoe
          mako
          lxml
          sphinx
          sphinx-rtd-theme
        ]
      );

      # Prebuilt multilib RISC-V toolchain (riscv-none-elf-gcc, -gdb, ...), as
      # recommended in docs/tutorials/setup.rst. nixpkgs' pkgsCross toolchain is
      # not used: it lacks multilib (its libgcc does not link with -mabi=ilp32)
      # and its cc-wrapper adds hardening flags unsuitable for bare-metal code.
      riscv-gcc = pkgs.stdenv.mkDerivation rec {
        pname = "xpack-riscv-none-elf-gcc";
        version = "15.2.0-1";
        src = pkgs.fetchurl {
          url = "https://github.com/xpack-dev-tools/riscv-none-elf-gcc-xpack/releases/download/v${version}/xpack-riscv-none-elf-gcc-${version}-linux-x64.tar.gz";
          hash = "sha256-qqqAYMkUhRo+XuG6gsw9b4CXL5BjigXG6COjdVejN1g=";
        };
        nativeBuildInputs = [ pkgs.autoPatchelfHook ];
        buildInputs = [ pkgs.stdenv.cc.cc.lib ];
        dontConfigure = true;
        dontBuild = true;
        dontStrip = true;
        installPhase = ''
          runHook preInstall
          mkdir -p $out
          cp -a . $out/
          runHook postInstall
        '';
        meta = {
          description = "xPack GNU RISC-V Embedded GCC";
          homepage = "https://xpack-dev-tools.github.io/riscv-none-elf-gcc-xpack/";
          license = with lib.licenses; [
            gpl3Plus
            lgpl3Plus
          ];
          sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
          platforms = [ "x86_64-linux" ];
        };
      };

      # Open-source tools: everything except Vivado (and Questa, which is not
      # packaged).
      ossPackages = [
        pythonEnv
        riscv-gcc
        pkgs.openocd
        pkgs.xterm # flow runs openocd in an xterm
        pkgs.verible
        pkgs.gnumake # docs
      ];

      mkRvlabShell =
        extraPackages:
        pkgs.mkShellNoCC {
          packages = ossPackages ++ extraPackages;
          # Lets Nix-built programs (e.g. Sphinx) use the host's locale on
          # non-NixOS systems.
          LOCALE_ARCHIVE = "${pkgs.glibcLocales}/lib/locale/locale-archive";
        };
    in
    {
      packages.${system} = {
        inherit pythonEnv riscv-gcc;
        inherit (python.pkgs) pydesignflow notcl;
      };

      devShells.${system} = {
        # Full environment: open-source tools + Vivado.
        default = mkRvlabShell [ pkgs.vivado-slim ];
        # Without Vivado, e.g. for software, linting and docs, or when the
        # Vivado installer archive is not in the Nix store.
        oss = mkRvlabShell [ ];
      };

      formatter.${system} = pkgs.nixfmt-tree;
    };
}
