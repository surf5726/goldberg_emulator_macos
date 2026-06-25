#!/usr/bin/env bash
set -euo pipefail

root_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
build_dir="${GOLDBERG_BUILD_DIR:-${root_dir}/build/macos-arm64}"
output_dir="${GOLDBERG_OUTPUT_DIR:-${root_dir}/macos/arm64}"
deployment_target="${MACOSX_DEPLOYMENT_TARGET:-11.0}"

if [[ "$(uname -s)" != "Darwin" ]]; then
    echo "This script must run on macOS with Xcode Command Line Tools installed." >&2
    exit 1
fi

for command_name in cmake protoc clang++ lipo otool codesign; do
    if ! command -v "${command_name}" >/dev/null 2>&1; then
        echo "Missing required command: ${command_name}" >&2
        exit 1
    fi
done

cmake_args=(
    -S "${root_dir}"
    -B "${build_dir}"
    -DCMAKE_BUILD_TYPE=Release
    -DCMAKE_OSX_ARCHITECTURES=arm64
    -DCMAKE_OSX_DEPLOYMENT_TARGET="${deployment_target}"
    -DEMU_EXPERIMENTAL_BUILD=OFF
)

if command -v brew >/dev/null 2>&1; then
    protobuf_prefix="$(brew --prefix protobuf 2>/dev/null || true)"
    if [[ -n "${protobuf_prefix}" ]]; then
        cmake_args+=("-DCMAKE_PREFIX_PATH=${protobuf_prefix}")
    fi
fi

cmake "${cmake_args[@]}"
cmake --build "${build_dir}" --config Release --target steam_api --parallel

product="${build_dir}/libsteam_api.dylib"
if [[ ! -f "${product}" ]]; then
    product="$(find "${build_dir}" -type f -name libsteam_api.dylib -print -quit)"
fi

if [[ -z "${product}" || ! -f "${product}" ]]; then
    echo "Build completed but libsteam_api.dylib was not found." >&2
    exit 1
fi

if ! lipo -info "${product}" | grep -q "arm64"; then
    echo "The generated library does not contain an arm64 slice." >&2
    lipo -info "${product}" >&2
    exit 1
fi

mkdir -p "${output_dir}"
cp "${product}" "${output_dir}/libsteam_api.dylib"
codesign --force --sign - --timestamp=none "${output_dir}/libsteam_api.dylib"
codesign --verify --verbose=2 "${output_dir}/libsteam_api.dylib"

echo "Built ${output_dir}/libsteam_api.dylib"
lipo -info "${output_dir}/libsteam_api.dylib"
otool -L "${output_dir}/libsteam_api.dylib"
