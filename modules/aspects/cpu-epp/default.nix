# How eagerly an amd-pstate-epp CPU reaches for boost, which is what the radiator fans
# ultimately respond to.
#
# musnix sets the governor to `performance` for realtime audio. Under
# amd-pstate-epp that governor also pins the energy-performance preference to
# `performance`, and the driver offers `balance_performance` only while the
# governor is `powersave`. Reaching the preference therefore costs an override
# of musnix, which is the reason for the mkForce.
#
# The audio graph keeps its headroom: amd-pstate-epp switches P-states in
# hardware on a microsecond scale, so the boost ramp still lands well inside a
# low-latency quantum. The xrun hazard that motivates musnix belongs to the
# `ondemand` governor and its millisecond sampling window.
#
# Meant for a host that also imports the `audio` aspect, whose musnix this
# overrides.
{
  flake.modules.nixos.cpu-epp = {lib, ...}: {
    powerManagement.cpuFreqGovernor = lib.mkForce "powersave";

    # The preference is exposed once per cpufreq policy, so every core is written.
    systemd.services.cpu-epp = {
      description = "CPU energy-performance preference";
      after = ["cpufreq.service"];
      wantedBy = ["multi-user.target"];

      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
      };

      script = ''
        for policy in /sys/devices/system/cpu/cpufreq/policy*/energy_performance_preference; do
          echo balance_performance > "$policy"
        done
      '';
    };
  };
}
