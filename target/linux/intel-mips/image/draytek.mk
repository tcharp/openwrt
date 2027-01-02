# SPDX-License-Identifier: GPL-2.0-only
#
# Image rules for the DrayTek Vigor165 and Vigor166, GRX350 boards that boot
# from a 16 MiB SPI NOR flash.
#
# Its boot loader is a U-Boot derivative, but it does not run bootcmd and it
# does not start a uImage by itself. It wants the vendor's format at 0x100000
# of the flash:
#
#   +0x000  the length of the image, at most 0xf00000
#   +0x004  a header that it does not read for starting
#   +0x100  code: it copies 512 KiB from here to an address of its own and
#           jumps there, 0x80024000 on the Vigor166
#   end     the complement of the sum of all words before
#
# and it reads the whole image to 0x86000000 before it does that. So the
# code at 0x100 is a small loader, and the kernel is a uImage at
# DRAYOS_KERNEL_OFFS behind the start, where the loader unpacks it from
# and where the kernel's partition parser finds its header (openwrt,offset
# in the device tree is the same number). drayos-image.py puts the three
# together.
#
# The boot loader's own way of writing an image takes the same file: with
# the reset key held while the power comes on it waits as a TFTP server at
# 192.168.1.1 for a file whose name starts with "v166" and ends in ".bin",
# checks the length and the sum and writes it to 0x100000. The Vigor165
# takes "v165" instead.

# Where the boot loader puts the code is a matter of the board, so each
# device names it: DRAYOS_LOADER_ADDR in its definition.
DEVICE_VARS += DRAYOS_LOADER_ADDR DRAYOS_MODEL
DRAYOS_IMAGE_BASE := 0x86000000
DRAYOS_KERNEL_OFFS := 0x10000

define Build/drayos-image
	rm -rf $@.src
	$(MAKE) -C lzma-loader \
		PKG_BUILD_DIR="$@.src" \
		TARGET_DIR="$(dir $@)" LOADER_NAME="$(notdir $@).loader" \
		LZMA_TEXT_START=$(DRAYOS_LOADER_ADDR) \
		IMAGE_BASE=$(DRAYOS_IMAGE_BASE) \
		IMAGE_OFFS=$(DRAYOS_KERNEL_OFFS) \
		compile loader.bin
	$(TOPDIR)/target/linux/intel-mips/image/drayos-image.py \
		$@.loader.bin $@ $@.new $(DRAYOS_KERNEL_OFFS) \
		OpenWrt $(DRAYOS_MODEL)
	mv $@.new $@
	rm -rf $@.src $@.loader.bin
endef

# What the Vigor165 and the Vigor166 share, which is all but the DSL chip.
define Device/draytek_vigor16x
  DEVICE_VENDOR := DrayTek
  SOC := xrx500
  # Kept n like the other boards of this target: it is not upstream.
  DEFAULT := n
  DRAYOS_LOADER_ADDR := 0x80024000
  # The loader unpacks either kernel, so the one with the root file system
  # inside is compressed as well. It is the image for the first
  # installation: the boot loader writes it, it runs from RAM, and
  # sysupgrade then writes the real one.
  KERNEL := kernel-bin | append-dtb | lzma | uImage lzma | drayos-image
  KERNEL_INITRAMFS := kernel-bin | append-dtb | lzma | uImage lzma | \
	drayos-image
  # The firmware partition is the 15 MiB behind the boot loader, its
  # environment and the vendor's configuration blocks.
  BLOCKSIZE := 64k
  IMAGE_SIZE := 15360k
  IMAGES := sysupgrade.bin
  IMAGE/sysupgrade.bin := append-kernel | pad-to $$$$(BLOCKSIZE) | \
	append-rootfs | pad-rootfs | check-size | append-metadata
  # The four lamps of the panel hang off GPIOs of the SoC. The temperature
  # sensor of the SoC is enabled in the device tree.
  DEVICE_PACKAGES := kmod-dsa-lantiq-gswip-xrx500 xrx500-phy11g-firmware \
	pciutils kmod-leds-gpio kmod-hwmon-xrx500-temp
endef

define Device/draytek_vigor165
  $(Device/draytek_vigor16x)
  DEVICE_MODEL := Vigor165
  DEVICE_DTS := draytek_vigor165
  DRAYOS_MODEL := v165
  # The DSL chip is a VRX518 on PCIe, the one of the FRITZ!Box 7530: the
  # package pulls in its drivers, its firmware and the daemon.
  DEVICE_PACKAGES += ltq-vdsl-vr11-app
endef
TARGET_DEVICES += draytek_vigor165

define Device/draytek_vigor166
  $(Device/draytek_vigor16x)
  DEVICE_MODEL := Vigor166
  # CONFIG_VIGOR166_RAM_TOP_8M: the same board with a device tree that
  # leaves out less of the memory, see image/Config.in.
  DEVICE_DTS := draytek_vigor166$(if $(CONFIG_VIGOR166_RAM_TOP_8M),-ram-top-8m)
  DRAYOS_MODEL := v166
  # The DSL chip is a VRX618 on PCIe: kernel drivers and the daemon that
  # runs the line.
  DEVICE_PACKAGES += kmod-vrx619-dsl vrx618-dsl-control
endef
TARGET_DEVICES += draytek_vigor166
