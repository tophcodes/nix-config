# list recipes
default:
    @just --list

# re-evaluate the examples on every change
dev:
    watchexec -e nix -- just test

# evaluate the example configurations
test:
    nix build .#checks.x86_64-linux.examples --no-link

# format all files
fmt:
    nix fmt

# build herdr-app from source on an Intel Mac and install it there
herdr-app-macos host="vasa":
    scripts/herdr-app-macos {{ host }}

# everything CI checks
check:
    nix flake check
