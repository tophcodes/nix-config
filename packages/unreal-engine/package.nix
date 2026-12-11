{pkgs, ...}:
# Unreal Engine ships prebuilt Linux binaries that expect an FHS layout, so they
# cannot be patchelf'd into shape the usual way: Epic's own toolchain, UBT and
# the bundled .NET all resolve interpreters and libraries by absolute path. The
# engine tree therefore stays outside the store and this wrapper supplies the
# filesystem it wants.
#
# Epic gates the download behind an account, so the tree is user-supplied:
# point UE_ROOT at it, or unpack to the default path below.
#
# clang 18 is not a free choice: UE 5.6 pins that major version for compiling
# project C++, and a newer clang fails UnrealBuildTool's version check.
let
  ueRootDefault = "$HOME/.unreal-engine/ue5.6";

  launcher = pkgs.writeShellApplication {
    name = "unreal-engine-launch";
    text = ''
      # Exported: the shell mode below is where UnrealBuildTool
      # is driven from, and it resolves the engine through this variable.
      export UE_ROOT="''${UE_ROOT:-${ueRootDefault}}"
      editor="$UE_ROOT/Engine/Binaries/Linux/UnrealEditor"

      if [ "''${1:-}" = "--shell" ]; then
        shift
        # UnrealBuildTool, Setup.sh and project builds are driven from here.
        cd "$UE_ROOT" 2>/dev/null || cd "$HOME"
        exec bash "$@"
      fi

      # UnrealBuildTool writes compile_commands.json naming the compiler as
      # /usr/bin/clang++, which only exists inside this environment. An editor
      # spawning clangd from the outside therefore resolves no builtin headers,
      # so the language server has to be entered through here as well.
      if [ "''${1:-}" = "--clangd" ]; then
        shift
        exec clangd "$@"
      fi

      if [ ! -x "$editor" ]; then
        {
          echo "No Unreal Editor at $editor"
          echo
          echo 'Download "Linux Unreal Engine 5.6.1" from https://www.unrealengine.com/linux'
          echo "(Epic account required) and unpack it so that path exists, or set"
          echo "UE_ROOT to an existing engine tree."
        } >&2
        exit 1
      fi

      exec "$editor" "$@"
    '';
  };
in
  pkgs.buildFHSEnv {
    name = "unreal-engine";

    targetPkgs = p:
      (with p; [
        # Compiling project C++ through UnrealBuildTool.
        clang_18
        lld_18
        llvmPackages_18.libcxx
        llvmPackages_18.clang-tools # clangd, matching the compiler UBT records
        glibc.dev
        linuxHeaders
        stdenv.cc.cc
        cmake
        gnumake
        pkg-config
        python3
        perl
        git

        # Rendering. UE5 is Vulkan-only on desktop Linux; the actual driver
        # comes from /run/opengl-driver, these are the loader and its headers.
        vulkan-loader
        vulkan-tools
        vulkan-validation-layers
        mesa
        libgbm
        libglvnd
        libGL
        libGLU
        libdrm
        libva

        # UE 5.6 links SDL2 for windowing and input.
        SDL2
        SDL2_image
        SDL2_ttf
        xwayland

        # Audio mixer backends.
        libpulseaudio
        alsa-lib
        libogg
        libvorbis

        # Slate/editor chrome and the bundled .NET runtime.
        fontconfig
        freetype
        harfbuzz
        icu
        openssl
        zlib
        xz
        expat
        glib
        gtk3
        atk
        pango
        cairo
        gdk-pixbuf
        nspr
        nss
        dbus
        # SDL enumerates input devices through libudev; without it SDL_Init
        # fails as a whole, since the editor asks for every subsystem at once.
        udev
        libuuid
        libxcrypt-legacy
        libxkbcommon
        xkeyboard_config

        # Crash reporter and symbol tooling.
        elfutils
        lsof
        pciutils
      ])
      ++ (with p.xorg; [
        libX11
        libXcursor
        libXext
        libXfixes
        libXi
        libXrandr
        libXrender
        libXScrnSaver
        libXcomposite
        libXdamage
        libXtst
        libxcb
        libICE
        libSM
        # SDL is linked into the editor statically and dlopens its X11 backend
        # at runtime, so these never show up in ldd. If they are absent, SDL
        # initialisation fails and the editor exits before opening a window.
        libXinerama
        libXxf86vm
        libXmu
        libXt
        libXpresent
      ]);

    profile = ''
      # The GPU driver lives outside the FHS tree on NixOS; the Vulkan loader
      # only finds RADV if both the libraries and the ICD manifest are named.
      driver=$(readlink -f /run/opengl-driver 2>/dev/null || true)
      if [ -n "$driver" ]; then
        export LD_LIBRARY_PATH="$driver/lib''${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
        icds=$(find "$driver/share/vulkan/icd.d" -name '*.json' 2>/dev/null | tr '\n' ':' | sed 's/:$//')
        [ -n "$icds" ] && export VK_ICD_FILENAMES="$icds"
      fi
      export __GLX_VENDOR_LIBRARY_NAME=mesa

      # SDL2 has no usable Wayland path in UE 5.6, so it runs through XWayland.
      export SDL_VIDEODRIVER=x11
      export GDK_BACKEND=x11
      export QT_QPA_PLATFORM=xcb

      # Slate implements no IME; leaving one attached swallows keystrokes.
      export GTK_IM_MODULE=""
      export QT_IM_MODULE=""
      export XMODIFIERS=""
      export UE_DISABLE_SLATE_TEXTBOX_IME=1

      # The crash dialog cannot render without a full desktop portal stack and
      # takes the log with it when it fails.
      export UE_DISABLE_LINUX_CRASHREPORT_DIALOG=1

      export FONTCONFIG_FILE=${pkgs.fontconfig.out}/etc/fonts/fonts.conf
      export __GL_SHADER_DISK_CACHE=1
      export __GL_SHADER_DISK_CACHE_PATH="$HOME/.cache/unreal-shaders"
      mkdir -p "$HOME/.cache/unreal-shaders"

      # A content-heavy project opens far more files than the 1024 soft default.
      ulimit -n "$(ulimit -Hn)" 2>/dev/null || true
    '';

    # Direct render node access, which the default minimal /dev does not carry.
    extraBwrapArgs = [
      "--dev-bind"
      "/dev"
      "/dev"
      "--bind"
      "/tmp"
      "/tmp"
    ];

    runScript = "${launcher}/bin/unreal-engine-launch";

    meta = {
      # No license field: this derivation is the environment only. Epic's EULA
      # governs the engine tree, which the user supplies outside the store.
      description = "FHS environment running Epic's prebuilt Unreal Engine 5.6 for Linux";
      homepage = "https://www.unrealengine.com/linux";
      platforms = ["x86_64-linux"];
      mainProgram = "unreal-engine";
    };
  }
