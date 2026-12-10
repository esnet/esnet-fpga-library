# Build inputs for the VitisNetP4 behavioral model
#
# Include this file after the default target in a behavioral-model Makefile.
# The %.json rule compiles a P4 program with p4c-vitisnet for run-p4bm-vitisnet.
# Callers build their C++ extern shared libraries separately and add
# $(P4_TOOLCHAIN_FILE) as a prerequisite of each library.
#
# P4_MODEL_DIR defaults to the current directory. Set it to the enclosing
# model directory when building an extern from a subdirectory so both builds
# use the same .out/p4-toolchain record. The record identifies the Vivado build,
# SDK paths, and P4 compiler. Its timestamp changes only when those details
# change, so switching toolchains rebuilds the JSON and extern libraries.
# Vivado 2026.2 expects BMv2 JSON major version 3 and rejects older version 2
# JSON. Rebuilding the extern library also picks up the matching vendor ABI.
#
# Vivado 2025.2 and 2026.1 represent single-field UserExtern struct arguments
# as headers in the generated JSON. The C++ extern receives Header references
# and accesses the value through get_field(0). Vivado 2026.2 emits one-element
# field lists instead, which the behavioral model can unwrap into Field
# references. Add $(P4BM_STRUCT_EXTERN_CPPFLAGS) to the compile command for
# externs using these structs. On 2026.2 it defines P4BM_EXTERN_FIELD_ARGS so
# both the apply method and BM_REGISTER_EXTERN_METHOD can select the Field
# signature. Keep the Header signature for the earlier toolchains.

P4C_VITISNET ?= p4c-vitisnet
P4_MODEL_DIR ?= .
P4_TOOLCHAIN_FILE := $(abspath $(P4_MODEL_DIR)/.out/p4-toolchain)
P4_VIVADO_RELEASE = $(shell sed -n '1p' "$(P4_TOOLCHAIN_FILE)")
P4BM_STRUCT_EXTERN_CPPFLAGS = $(if $(filter 2026.2,$(P4_VIVADO_RELEASE)),-DP4BM_EXTERN_FIELD_ARGS)

$(P4_TOOLCHAIN_FILE): FORCE
	@set -eu; \
	mkdir -p "$(@D)"; \
	toolchain_file=$$(mktemp "$@.XXXXXX"); \
	trap 'rm -f "$$toolchain_file"' EXIT; \
	vivado_version=$$("$(XILINX_VIVADO)/bin/vivado" -version); \
	release=$$(printf '%s\n' "$$vivado_version" | sed -nE '1s/^vivado v([0-9]{4}\.[0-9]+).*/\1/p'); \
	if test -z "$$release"; then echo "Cannot determine the Vivado release" >&2; exit 1; fi; \
	p4_compiler=$$(command -v $(firstword $(P4C_VITISNET))); \
	printf '%s\n' "$$release" "$$vivado_version" "$(XILINX_VIVADO)" "$(XILINX_HLS)" \
	    "$(P4C_VITISNET)" "$$p4_compiler" > "$$toolchain_file"; \
	if ! cmp -s "$$toolchain_file" "$@"; then mv "$$toolchain_file" "$@"; fi

.PHONY: FORCE
FORCE:

.DELETE_ON_ERROR:

%.json: %.p4 $(P4_TOOLCHAIN_FILE)
	$(P4C_VITISNET) $< -o $@
