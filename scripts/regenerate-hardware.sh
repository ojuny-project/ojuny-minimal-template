#!/usr/bin/env bash
set -euo pipefail

root="${OJUNY_ROOT:-$PWD}"
firmware=""
boot_device=""

while [ "$#" -gt 0 ]; do
  case "$1" in
  --root)
    root="${2:?--root needs a value}"
    shift 2
    ;;
  --target-root | --extra-boot-config)
    shift 2
    ;;
  --firmware)
    firmware="${2:?--firmware needs a value}"
    shift 2
    ;;
  --boot-device)
    boot_device="${2:?--boot-device needs a value}"
    shift 2
    ;;
  *)
    echo "regenerate-hardware: unknown argument: $1" >&2
    exit 2
    ;;
  esac
done

export OJUNY_ROOT="$root"
if [ -n "$firmware" ]; then
  export OJUNY_BOOTLOADER="$firmware"
fi
if [ -n "$boot_device" ]; then
  export OJUNY_BOOT_DEVICE="$boot_device"
fi
exec "${OJUNY_GENERATE_HW:-$(dirname "$0")/generate-hw.sh}" --force
