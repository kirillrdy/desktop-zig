# desktop-zig

A single-binary Wayland compositor and Linux desktop environment written in Zig.

https://github.com/user-attachments/assets/4f516864-8982-4b8e-a61e-079648051b7d

## Features

- **Compositor**: DRM/KMS + Vulkan renderer, custom Wayland wire/protocol generator, custom D-Bus implementation
- **Shell**: top panel, activities overview & launcher, notifications, OSD, lock screen, screenshots, settings, file manager
- **Session services**: display manager & greeter, XDG desktop portal, Secret Service, power management
- **Built-in helpers**: `wl-copy`, `wl-paste`, `xdg-open`, `desktop-askpass` (dispatched by binary name)

## Build

`zig build` needs only Zig 0.17.1. Protocol files and headers come from `build.zig.zon`, unless `WAYLAND_PROTOCOLS_DIR`, `WLR_PROTOCOLS_DIR`, `WAYLAND_XML`, `XKB_KEYSYMS_HEADER` and `VULKAN_INCLUDE_DIR` name them, as the Nix build does. `zig build test` also needs `xkbcli`.

The compositor loads `libvulkan.so.1` when it starts. `DESKTOP_RUNTIME_VULKAN_LOADER`, set at build time, compiles in another path.

After editing a shader, run `zig build generate` (needs `xkbcli` and `glslangValidator`) and commit the result.

Another Zig package can use this one with `.@"vulkan-loader" = false` and supply the Vulkan functions itself, using the `vulkan` module. Then nothing needs libc or a system library.

```sh
zig build
zig build test
```

## Usage

```sh
desktop-zig compositor <wallpaper>
desktop-zig dm | greeter [fd]
desktop-zig overview | settings [sound|network|power] | ping
desktop-zig files [path]
desktop-zig secrets | secrets-login
desktop-zig power [args...]
```
