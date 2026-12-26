# desktop-zig

A single-binary Wayland compositor and Linux desktop environment written in Zig.

https://github.com/user-attachments/assets/4f516864-8982-4b8e-a61e-079648051b7d

## Features

- **Compositor**: DRM/KMS + Vulkan renderer, custom Wayland wire/protocol generator, custom D-Bus implementation
- **Shell**: top panel, activities overview & launcher, notifications, OSD, lock screen, screenshots, settings
- **Session services**: display manager & greeter, XDG desktop portal, Secret Service, power management
- **Built-in helpers**: `wl-copy`, `wl-paste`, `xdg-open`, `desktop-askpass` (dispatched by binary name)

## Build

Requires `WAYLAND_PROTOCOLS_DIR`, `WLR_PROTOCOLS_DIR`, `WAYLAND_XML`, `XKB_KEYSYMS_HEADER`, `VULKAN_INCLUDE_DIR`, `xkbcli`, and `glslangValidator` (e.g. inside `nix develop`).

```sh
zig build
zig build test
```

## Usage

```sh
desktop-zig compositor <wallpaper>
desktop-zig dm | greeter [fd]
desktop-zig overview | settings [sound|network|power] | ping
desktop-zig secrets | secrets-login
desktop-zig power [args...]
```
