LIB_ROOT := $(abspath ../../../..)
include $(LIB_ROOT)/paths.mk

BUILD_DIR := .out
MODEL := $(BUILD_DIR)/pipeline.json
EXTERN := $(BUILD_DIR)/increment_sequence.so
RUN_P4BM_VITISNET ?= run-p4bm-vitisnet

.PHONY: test build clean
test: $(MODEL) $(EXTERN) $(BUILD_DIR)/packets_in.user
	rm -f $(BUILD_DIR)/packets_out.user
	cd $(BUILD_DIR) && $(RUN_P4BM_VITISNET) -l commands -j pipeline.json -s ../commands.txt -m ./increment_sequence.so
	@awk '!/^%/ {for (i = 1; i <= NF; ++i) print tolower($$i)}' expected.user > $(BUILD_DIR)/expected.hex
	@awk '!/^%/ {for (i = 1; i <= NF; ++i) print tolower($$i)}' $(BUILD_DIR)/packets_out.user > $(BUILD_DIR)/actual.hex
	@diff -u $(BUILD_DIR)/expected.hex $(BUILD_DIR)/actual.hex
	@echo "PASS: the extern incremented the packet sequence byte"

build: $(MODEL) $(EXTERN)

include $(SCRIPTS_ROOT)/Makefiles/p4bm_compile.mk

$(BUILD_DIR)/pipeline.p4 $(BUILD_DIR)/packets_in.user: $(BUILD_DIR)/%: %
	@mkdir -p $(@D)
	cp $< $@

$(EXTERN): increment_sequence.cpp $(P4_TOOLCHAIN_FILE) Makefile
	$(CXX) $(CPPFLAGS) $(P4BM_STRUCT_EXTERN_CPPFLAGS) $(CXXFLAGS) -std=c++17 -fPIC -shared \
	    -I"$(XILINX_HLS)/include" \
	    -I"$(XILINX_VIVADO)/examples/vitis_net_p4_examples/user_externs/include" \
	    -I"$(XILINX_VIVADO)/tps/boost_1_72_0" $< -o $@

clean:
	rm -rf $(BUILD_DIR)
