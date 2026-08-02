#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd -- "${SCRIPT_DIR}/../.." && pwd)"
BR_RELEASE="buildroot-2026.02.1"
BUILDROOT_DIR="${SCRIPT_DIR}/${BR_RELEASE}"
OUTPUT_DIR="${SCRIPT_DIR}/output_gate"
IMAGE_SOURCE="${OUTPUT_DIR}/images/sdcard.img"
IMAGE_DESTINATION="${PROJECT_DIR}/outsideBuild/sdcard.img"
JOBS="${JOBS:-$(getconf _NPROCESSORS_ONLN 2>/dev/null || printf '1')}"

if [ ! -f "${OUTPUT_DIR}/.config" ]; then
  "${SCRIPT_DIR}/config.sh"
fi

make -C "${BUILDROOT_DIR}" \
  BR2_EXTERNAL="${SCRIPT_DIR}/br2_external" \
  O="${OUTPUT_DIR}" \
  -j"${JOBS}"

if [ ! -f "${IMAGE_SOURCE}" ]; then
  printf 'Ошибка: Buildroot завершился без %s.\n' "${IMAGE_SOURCE}" >&2
  exit 1
fi

install -D -m 0644 "${IMAGE_SOURCE}" "${IMAGE_DESTINATION}"
(
  cd "${PROJECT_DIR}"
  sha256sum outsideBuild/sdcard.img > outsideBuild/sdcard.img.sha256
)

printf 'Готовый образ: %s\n' "${IMAGE_DESTINATION}"
printf 'Контрольная сумма: %s.sha256\n' "${IMAGE_DESTINATION}"