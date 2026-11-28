COMPONENT_ROOT := ../..
include $(COMPONENT_ROOT)/config.mk

TOP = util_reset_stretch_wrapper
SUBCOMPONENTS = util.rtl sync.rtl

all: opt validate
pre_synth: _pre_synth
synth: _build_core_synth
opt: _build_core_opt
place: _build_core_place
validate: _build_core_validate
info: _build_core_info
clean: _build_clean
proj: _proj
proj_clean: _proj_clean
.PHONY: all pre_synth synth opt place validate info clean proj proj_clean

include $(SCRIPTS_ROOT)/Makefiles/vivado_build_core.mk
