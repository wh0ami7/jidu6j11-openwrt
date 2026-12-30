#!/usr/bin/env bash
# Release notes for the JIDU6911 RAM-test image.
# Usage: HASH=<build hash> SKUS="6911" scripts/gen-release-notes.sh <out-dir>
set -euo pipefail

OUT="${1:?usage: $0 <out-dir>}"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
: "${HASH:?HASH is not set}"
: "${SKUS:?SKUS is not set}"

# shellcheck disable=SC1091
source "$ROOT/build-info.env"

upstream_date="${UPSTREAM_DATE:-unknown}"
init_f="$(find "$OUT" -maxdepth 1 -name '*jidu6911*initramfs*' | head -n1 || true)"
if [ -n "$init_f" ]; then
  init_cell="\`$(basename "$init_f")\` ($(du -h "$init_f" | cut -f1))"
else
  init_cell="_missing_"
fi

cat <<EOF
## Summary

Unofficial initramfs for the Jio AX6000 JIDU6911 (a JIDU6J11 SKU, IPQ9554). Not affiliated with Jio or the OpenWrt project. This release boots from RAM so the NAND image can be left as it is.

**Base:** openwrt/openwrt \`${UPSTREAM_SHA:-unknown}\` (${upstream_date})

**UART:** 1.8 V, 115200 8N1. A 3.3 V adapter can damage this SKU.

## What this image enables

- PPE Ethernet DMA, via the in-tree \`kmod-qcom-ppe\`. That driver has no flow-offload callback, so hardware NAT is not included. Draft OpenWrt PR 24178 is not applied.
- Cortex-A73 AES and GHASH (\`kmod-crypto-ccm\`, \`kmod-crypto-ctr\`, \`kmod-crypto-ghash\`). The SoC QCE block stays off.
- Both ath11k radios, the upstream JIDU6911 board file, ath11k thermal, and \`wpad-mbedtls\`.
- Cortex-A73 erratum 858921 (open OpenWrt PR 27102).
- EDMA NAPI budget (open PR 25405) and the Tx queue stop/wake race (open PR 27227), taken from this repository's \`tree/\`. They are not merged. A RAM boot is the test of those two patches, not proof they are correct.
- ath11k memory patches 957, 958, and 959 from this repository.

## What this image does not include

- DFS is not disabled, and channels 12 and 13 are not forced. The modded board files in \`bdf/\` are not installed.
- The stock QSDK modules (\`qca-nss-ppe.ko\`, \`ecm.ko\`, \`qca-nss-eip.ko\`) are Linux 5.4 ARMv7 and are not built here.
- No DDR training blob is included.

## RAM boot

| SKU | UART | Initramfs |
|-----|------|-----------|
| 6911 | 1.8 V | ${init_cell} |

Do not \`saveenv\`. Do not \`sysupgrade\`. Do not write NAND. A power cycle returns to the firmware already on the chip. This image has not been booted; the workflow only builds it.

\`\`\`
setenv ipaddr 192.168.1.1
setenv serverip 192.168.1.2
tftpboot 0x44000000 <initramfs filename from this release>
bootm 0x44000000
\`\`\`

The minimal build renames the file with \`-minimal-\`. Use the name attached to this release. Check \`sha256sums\` before copying the file to the TFTP server.

Build-Hash: ${HASH}
EOF
