.DEFAULT_GOAL := all
.DELETE_ON_ERROR:

# Config
VITIS_NET_P4_IP_NAME = vitis_net_p4_0
P4_FILE = pipeline.p4

ifneq ($(XILINX_VIVADO),)
VIVADO_RELEASE := $(shell "$(XILINX_VIVADO)/bin/vivado" -version | sed -nE '1s/^Vivado v([0-9]{4}\.[0-9]+([._][[:alnum:]_]+)?).*/\1/ip')
VIVADO_MAJOR_VERSION := $(shell printf '%s\n' "$(VIVADO_RELEASE)" | sed -nE 's/^([0-9]{4}\.[0-9]+).*/\1/p')
else ifneq ($(MAKECMDGOALS),clean)
$(error Vivado not configured)
endif

ifneq ($(filter 2026.1 2026.2,$(VIVADO_MAJOR_VERSION)),)
PART ?= xcu55c-fsvh2892-2L-e
else
PART ?= xcu280-fsvh2892-2L-e
endif
BUILD_DIR := .out/$(VIVADO_RELEASE)/$(PART)
IP_XCI := $(BUILD_DIR)/$(VITIS_NET_P4_IP_NAME)/$(VITIS_NET_P4_IP_NAME).xci

# Generated VitisNetP4 simulation sources
VITIS_NET_P4_FILES = \
    $(VITIS_NET_P4_IP_NAME)/src/hw/simulation/vitis_net_p4_dpi_pkg.sv \
    $(VITIS_NET_P4_IP_NAME)/src/verilog/$(VITIS_NET_P4_IP_NAME)_top_pkg.sv \
    $(VITIS_NET_P4_IP_NAME)/src/verilog/$(VITIS_NET_P4_IP_NAME)_pkg.sv \
    $(VITIS_NET_P4_IP_NAME)/src/verilog/$(VITIS_NET_P4_IP_NAME)_sync_fifos.sv \
    $(VITIS_NET_P4_IP_NAME)/src/verilog/$(VITIS_NET_P4_IP_NAME)_counter_extern.sv \
    $(VITIS_NET_P4_IP_NAME)/src/verilog/$(VITIS_NET_P4_IP_NAME)_counter_top.sv \
    $(VITIS_NET_P4_IP_NAME)/src/verilog/$(VITIS_NET_P4_IP_NAME)_header_sequence_identifier.sv \
    $(VITIS_NET_P4_IP_NAME)/src/verilog/$(VITIS_NET_P4_IP_NAME)_header_field_extractor.sv \
    $(VITIS_NET_P4_IP_NAME)/src/verilog/$(VITIS_NET_P4_IP_NAME)_error_check_module.sv \
    $(VITIS_NET_P4_IP_NAME)/src/verilog/$(VITIS_NET_P4_IP_NAME)_extern_wrapper.sv \
    $(VITIS_NET_P4_IP_NAME)/src/verilog/$(VITIS_NET_P4_IP_NAME)_parser_engine.sv \
    $(VITIS_NET_P4_IP_NAME)/src/verilog/$(VITIS_NET_P4_IP_NAME)_deparser_engine.sv \
    $(VITIS_NET_P4_IP_NAME)/src/verilog/$(VITIS_NET_P4_IP_NAME)_action_engine.sv \
    $(VITIS_NET_P4_IP_NAME)/src/verilog/$(VITIS_NET_P4_IP_NAME)_lookup_engine.sv \
    $(VITIS_NET_P4_IP_NAME)/src/verilog/$(VITIS_NET_P4_IP_NAME)_axi4lite_interconnect.sv \
    $(VITIS_NET_P4_IP_NAME)/src/verilog/$(VITIS_NET_P4_IP_NAME)_statistics_registers.sv \
    $(VITIS_NET_P4_IP_NAME)/src/verilog/$(VITIS_NET_P4_IP_NAME)_match_action_engine.sv \
    $(VITIS_NET_P4_IP_NAME)/src/verilog/$(VITIS_NET_P4_IP_NAME)_top.sv \
    $(VITIS_NET_P4_IP_NAME)/src/verilog/$(VITIS_NET_P4_IP_NAME).sv

# Determine source, include and library dependencies based on Vivado version
ifeq ($(VIVADO_MAJOR_VERSION), 2023.2)
VITIS_NET_P4_INCLUDES = \
    -i $(VITIS_NET_P4_IP_NAME)/hdl/fpga_asic_macros_v1_0/hdl/include/fpga \
    -i $(VITIS_NET_P4_IP_NAME)/hdl/mcfh_v1_0/hdl/mcfh_include \
    -i $(VITIS_NET_P4_IP_NAME)/hdl/cue_v1_0/hdl \
    -i $(VITIS_NET_P4_IP_NAME)/hdl/infrastructure_v6_4/ic_infrastructure/libs/axi \
    -i $(VITIS_NET_P4_IP_NAME)/hdl/axil_mil_v2_4/axil_mil/sv/axil_mil \
    -i $(VITIS_NET_P4_IP_NAME)/src/hw/simulation \
    -i $(VITIS_NET_P4_IP_NAME)/src/verilog
VITIS_NET_P4_LIBS = -L vitis_net_p4_v2_0_0 -L cam_v2_6_0 -L cam_blk_lib_v1_0_0 -L cdcam_v_1_0_0 -L unisims_ver
VITIS_NET_P4_DEFINES = -d DPI_PKG_V2_0
else ifeq ($(VIVADO_MAJOR_VERSION), 2024.2)
VITIS_NET_P4_INCLUDES = \
	-i $(VITIS_NET_P4_IP_NAME)/hdl/include \
    -i $(VITIS_NET_P4_IP_NAME)/hdl/fpga_asic_macros_v1_0/hdl/include/fpga \
    -i $(VITIS_NET_P4_IP_NAME)/hdl/mcfh_v3_0/hdl/include \
    -i $(VITIS_NET_P4_IP_NAME)/hdl/cue_v2_0/hdl \
    -i $(VITIS_NET_P4_IP_NAME)/hdl/infrastructure_v6_4/ic_infrastructure/libs/axi \
    -i $(VITIS_NET_P4_IP_NAME)/hdl/atom_v1_1/hdl \
    -i $(VITIS_NET_P4_IP_NAME)/hdl/dbpl_v1_1/hdl \
    -i $(VITIS_NET_P4_IP_NAME)/hdl/axil_mil_v2_4/axil_mil/sv/axil_mil \
    -i $(VITIS_NET_P4_IP_NAME)/src/hw/simulation \
    -i $(VITIS_NET_P4_IP_NAME)/src/hw/top/hdl \
    -i $(VITIS_NET_P4_IP_NAME)/src/verilog
VITIS_NET_P4_LIBS = -L vitis_net_p4_v2_2_0 -L cam_v3_1_0 -L cam_blk_lib_v1_2_0 -L cdcam_v1_2_0 -L unisims_ver
else ifneq ($(filter 2025.1 2026.1 2026.2,$(VIVADO_MAJOR_VERSION)),)
VITIS_NET_P4_INCLUDES = \
    -i $(VITIS_NET_P4_IP_NAME)/hdl/include \
    -i $(VITIS_NET_P4_IP_NAME)/hdl/fpga_asic_macros_v1_0/hdl/include/fpga \
    -i $(VITIS_NET_P4_IP_NAME)/hdl/mcfh_v3_0/hdl/include \
    -i $(VITIS_NET_P4_IP_NAME)/hdl/cue_v2_0/hdl \
    -i $(VITIS_NET_P4_IP_NAME)/hdl/infrastructure_v6_4/ic_infrastructure/libs/axi \
    -i $(VITIS_NET_P4_IP_NAME)/hdl/atom_v1_1/hdl \
    -i $(VITIS_NET_P4_IP_NAME)/hdl/dbpl_v1_1/hdl \
    -i $(VITIS_NET_P4_IP_NAME)/hdl/axil_mil_v2_4/axil_mil/sv/axil_mil \
    -i $(VITIS_NET_P4_IP_NAME)/src/hw/simulation \
    -i $(VITIS_NET_P4_IP_NAME)/src/hw/top/hdl \
    -i $(VITIS_NET_P4_IP_NAME)/src/verilog
ifeq ($(VIVADO_MAJOR_VERSION),2025.1)
VITIS_NET_P4_LIBS = -L vitis_net_p4_v2_3_0 -L cam_v4_0_0 -L cam_blk_lib_v1_3_0 -L cdcam_v1_3_0 -L unisims_ver -L $(XILINX_VIVADO)/data/rsb/busdef
else
VITIS_NET_P4_INCLUDES += \
    -i $(VITIS_NET_P4_IP_NAME)/hdl \
    -i $(VITIS_NET_P4_IP_NAME)/hdl/dbcam_v2_0/hdl
ifeq ($(VIVADO_MAJOR_VERSION),2026.1)
VITIS_NET_P4_LIBS = -L vitis_net_p4_v2_5_0 -L cam_v5_1_0 -L cam_blk_lib_v1_5_0 -L cdcam_v2_1_0
else
VITIS_NET_P4_LIBS = -L vitis_net_p4_v3_0_0 -L cam_v6_0_0 -L cam_blk_lib_v1_5_1 -L cdcam_v3_0_0
endif
VITIS_NET_P4_LIBS += -L unisims_ver -L unisims_macro -L $(XILINX_VIVADO)/data/rsb/busdef
endif
else
ifneq ($(MAKECMDGOALS),clean)
$(error Unsupported Vivado release $(VIVADO_RELEASE) for the standalone example)
endif
endif

# DPI-C config
VITIS_NET_P4_DRV_DPI_LIB = vitisnetp4_drv_dpi
VITIS_NET_P4_DRV_DPI_FILE = $(shell find $(XILINX_VIVADO)/data/ip/xilinx/vitis_net_p4* -name "$(VITIS_NET_P4_DRV_DPI_LIB).so")
VITIS_NET_P4_DRV_DPI_DIR = $(dir $(VITIS_NET_P4_DRV_DPI_FILE))

# Export 'global' variables to reference in Tcl scripts
export VITIS_NET_P4_IP_NAME PART
export __P4_FILE = $(abspath $(P4_FILE))

# Targets

all: sim

ip: $(IP_XCI)

compile: $(BUILD_DIR)/xsim.dir/work/work.rlx

elab: $(BUILD_DIR)/xsim.dir/snapshot/xsimk

sim: elab
	@cd $(BUILD_DIR) && rm -f sim.log && xsim snapshot -wdb waves.wdb -log sim.log -t $(abspath sim.tcl)
	@grep -Fx 'PASS: standalone packet matched' $(BUILD_DIR)/sim.log

.PHONY: all ip compile elab sim clean

$(IP_XCI): $(P4_FILE) create_ip.tcl Makefile
	@mkdir -p $(BUILD_DIR)
	@cd $(BUILD_DIR) && vivado -mode batch -source $(abspath create_ip.tcl)

$(BUILD_DIR)/xsim.dir/work/work.rlx: $(BUILD_DIR)/xsim.dir/vitisnetp4/vitisnetp4.rlx $(BUILD_DIR)/xsim.dir/support/support.rlx test.sv
	@cd $(BUILD_DIR) && xvlog --sv -L vitisnetp4 -L support $(abspath test.sv) $(XILINX_VIVADO)/data/verilog/src/glbl.v

$(BUILD_DIR)/xsim.dir/support/support.rlx: src/string_pkg.sv src/extern_model.sv | $(BUILD_DIR)/xsim.dir/vitisnetp4/vitisnetp4.rlx
	@cd $(BUILD_DIR) && xvlog --sv -work support $(abspath $^)

$(BUILD_DIR)/xsim.dir/vitisnetp4/vitisnetp4.rlx: $(IP_XCI) src/driver_pkg.sv
	@cd $(BUILD_DIR) && xvlog --sv $(VITIS_NET_P4_INCLUDES) -d VITIS_NET_P4_PKG=$(VITIS_NET_P4_IP_NAME)_pkg $(VITIS_NET_P4_DEFINES) -work vitisnetp4 $(VITIS_NET_P4_FILES) $(abspath src/driver_pkg.sv)

$(BUILD_DIR)/xsim.dir/snapshot/xsimk: $(BUILD_DIR)/xsim.dir/work/work.rlx
	@cd $(BUILD_DIR) && xelab test glbl --relax -debug typical --sv_root $(VITIS_NET_P4_DRV_DPI_DIR) --sv_lib $(VITIS_NET_P4_DRV_DPI_LIB) $(VITIS_NET_P4_INCLUDES) -L vitisnetp4 $(VITIS_NET_P4_LIBS) -L xpm -L support -timescale 1ns/1ps -s snapshot

clean:
	@rm -rf .out xsim.dir xvlog* xelab* xsim* vivado* ip_proj ip_user_files waves.wdb .Xil $(VITIS_NET_P4_IP_NAME)
