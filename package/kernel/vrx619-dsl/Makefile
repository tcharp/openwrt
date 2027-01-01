# SPDX-License-Identifier: GPL-2.0-only
#
# Kernel drivers for the MaxLinear VRX618/VRX619 DSL chips, from AVM's GPL
# release for the FRITZ!Box 7590 AX and ported to current kernels.
#
# The drivers alone do not bring a line up. The chip also needs its firmware,
# which is proprietary and not part of this package, and a control daemon
# (package vrx618-dsl-control).

include $(TOPDIR)/rules.mk
include $(INCLUDE_DIR)/kernel.mk

PKG_NAME:=vrx619-dsl
PKG_RELEASE:=1

PKG_SOURCE_PROTO:=git
PKG_SOURCE_URL:=https://github.com/RolandoMagico/vrx619-dsl.git
PKG_SOURCE_DATE:=2026-12-31
PKG_SOURCE_VERSION:=0d67915c4a757862f21ab0e6ba98d2be960c226f
PKG_MIRROR_HASH:=5bfa2ffdfd9a0d79d935a9064437e8a686fedb4c952b8690c14fe24927ad619d

PKG_LICENSE:=GPL-2.0 BSD-2-Clause
PKG_BUILD_PARALLEL:=1

include $(INCLUDE_DIR)/package.mk

define KernelPackage/vrx619-dsl
  SECTION:=sys
  CATEGORY:=Kernel modules
  SUBMENU:=Network Devices
  TITLE:=VRX618/VRX619 DSL drivers (endpoint, PMI, datapath)
  DEPENDS:=@TARGET_intel_mips +kmod-ltq-ifxos +kmod-atm
  FILES:= \
	$(PKG_BUILD_DIR)/dsl_gfast_drv_vrx618_ep.ko \
	$(PKG_BUILD_DIR)/dsl_gfast_drv_pmi.ko \
	$(PKG_BUILD_DIR)/dsl_gfast_drv_dp.ko
endef

define KernelPackage/vrx619-dsl/description
  PCIe endpoint, PHY management interface and datapath drivers for the
  MaxLinear VRX618/VRX619 (PCI ID 8086:09aa). The modules are not loaded
  automatically: their order matters, and the chip needs its firmware and a
  control daemon before the datapath can start.
endef

define Build/Compile
	+$(KERNEL_MAKE) $(PKG_JOBS) \
		M="$(PKG_BUILD_DIR)" \
		IFXOS_INCLUDE="$(STAGING_DIR)/usr/include/ifxos" \
		KBUILD_EXTRA_SYMBOLS="$$$$(ls $(KERNEL_BUILD_DIR)/ifxos-ugw_*/src/Module.symvers)" \
		modules
endef

# The ioctl interface of the PMI driver, for programs that control the chip.
define Build/InstallDev
	$(INSTALL_DIR) $(1)/usr/include/vrx619-dsl
	$(CP) $(PKG_BUILD_DIR)/dsl_gfast_drv_pmi/src/include/*.h $(1)/usr/include/vrx619-dsl/
endef

$(eval $(call KernelPackage,vrx619-dsl))
