#!/usr/bin/env bash

set -euo pipefail

BR_RELEASE="buildroot-2026.02.1"
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
BUILDROOT_DIR="${SCRIPT_DIR}/${BR_RELEASE}"
ARCHIVE="${SCRIPT_DIR}/${BR_RELEASE}.tar.gz"
OUTPUT_DIR="${SCRIPT_DIR}/output_gate"

if [ ! -d "${BUILDROOT_DIR}" ]; then
  if [ ! -f "${ARCHIVE}" ]; then
    if command -v curl >/dev/null 2>&1; then
      curl --fail --location --output "${ARCHIVE}" "https://buildroot.org/downloads/${BR_RELEASE}.tar.gz"
    elif command -v wget >/dev/null 2>&1; then
      wget --output-document="${ARCHIVE}" "https://buildroot.org/downloads/${BR_RELEASE}.tar.gz"
    else
      printf 'Ошибка: для загрузки Buildroot требуется curl или wget.\n' >&2
      exit 1
    fi
  fi

  tar --extract --file="${ARCHIVE}" --directory="${SCRIPT_DIR}"
fi

make -C "${BUILDROOT_DIR}" \
  BR2_EXTERNAL="${SCRIPT_DIR}/br2_external" \
  O="${OUTPUT_DIR}" \
  gate_zero_defconfig
