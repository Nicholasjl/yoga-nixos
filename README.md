# NixOS for Lenovo Yoga

An x86-64 NixOS example for a Lenovo Yoga convertible with Niri, Noctalia,
tablet rotation, a touch keyboard, and Fcitx5/Rime. Ghostty launches Fish,
and Home Manager configures tmux and gives Xiaohe double pinyin first place in
the Rime scheme list. The tablet switch name, internal display name, and
scaling reflect the target hardware and may need adjustment on other models.

## Try the configuration

Use an existing NixOS installation with UEFI and a working console login.
Copy the hardware configuration generated for **your** machine into the
checkout and create a local module.

```sh
cp /etc/nixos/hardware-configuration.nix ./hardware-configuration.nix
cp local.example.nix local.nix
```

Set the desktop username and UID in `local.nix`. On an existing installation,
set both state versions to match that installation and back up any existing
Ghostty, tmux, Fcitx5, and Niri files before letting Home Manager manage them.
Noctalia seeds its settings on first run and keeps existing user settings.

```sh
nixos-rebuild build --flake "path:$PWD#yoga"
sudo nixos-rebuild test --flake "path:$PWD#yoga"
```

The explicit `path:` input includes the two Git-ignored local modules. Keep
secrets outside the checkout and the Nix store. The GitHub source contains no
machine-specific hardware configuration, account credentials, or login state.

## Optional integrations

- Enable the lid guard on a Yoga with a tablet-mode switch to suspend after the lid
  stays closed for one second in laptop mode. Docked and tablet modes skip suspend.

- Enable fingerprint support for a Synaptics Tudor `06cb:00be` reader and enroll
  using `fprintd-enroll`. Unlocking after waking from sleep and waking the system
  by touching the reader are separate behaviors.
- Enable startup lock to start the graphical session into the Noctalia lock
  screen. The default is the interactive greeter.
- Enable HAPI to install the runner and refresh its Codex model catalog hourly.
  Sign in to Codex and register the runner with your own HAPI hub.
- Configure hibernation locally using the swap device or file for your machine.
  A swapfile's resume offset must match its physical placement.
- The desktop module requests Lenovo's conservation mode when the platform
  attribute is available. Adapt that udev rule for other hardware.
