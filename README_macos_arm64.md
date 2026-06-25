# macOS arm64 build

The macOS target builds the core Steam API emulator as:

`macos/arm64/libsteam_api.dylib`

Requirements:

- Apple Silicon Mac, or a macOS host with an arm64-capable Xcode SDK
- Xcode Command Line Tools
- CMake
- Protobuf and `protoc` (Homebrew: `brew install cmake protobuf`)

Build:

```sh
chmod +x build_macos_arm64.sh
./build_macos_arm64.sh
```

The deployment target defaults to macOS 11.0. Override it when needed:

```sh
MACOSX_DEPLOYMENT_TARGET=12.0 ./build_macos_arm64.sh
```

The build script applies an ad-hoc signature to the dylib. Games using hardened
runtime library validation may also require their main app bundle to be
re-signed with library validation disabled.

The experimental overlay and native controller backend are disabled. The
existing overlay is Windows/Linux-specific, and the bundled controller source
does not implement Apple's GameController framework.
