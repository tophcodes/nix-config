{
  # AMD graphics: OpenCL through Mesa and ROCm, overclocking controls, and the
  # 32-bit driver Steam and Wine need.
  #
  # Needs the `user` aspect for `fleet.user`.
  flake.modules.nixos.amd-gpu = {
    config,
    pkgs,
    ...
  }: {
    hardware = {
      amdgpu = {
        opencl.enable = true;
        overdrive.enable = true;
      };

      graphics = {
        enable = true;
        enable32Bit = true;
        extraPackages = [
          pkgs.mesa.opencl
          pkgs.rocmPackages.clr.icd
        ];
      };
    };

    environment.systemPackages = with pkgs.rocmPackages; [
      rocminfo
      rocm-smi
    ];

    # Many ROCm apps expect the runtime at /opt/rocm
    systemd.tmpfiles.rules = [
      "L+ /opt/rocm/hip - - - - ${pkgs.rocmPackages.clr}"
    ];

    users.users.${config.fleet.user.name}.extraGroups = ["render" "video"];
  };
}
