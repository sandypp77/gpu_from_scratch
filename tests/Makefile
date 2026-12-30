SIM ?= icarus
TOPLEVEL_LANG = verilog
SRC = $(PWD)/../gpu

VERILOG_SOURCES = $(SRC)/alu.sv $(SRC)/register.sv $(SRC)/pc.sv \
                  $(SRC)/decoder.sv $(SRC)/fetcher.sv $(SRC)/lsu.sv \
                  $(SRC)/scheduler.sv $(SRC)/core.sv \
                  $(SRC)/dcr.sv $(SRC)/dispatcher.sv $(SRC)/controller.sv $(SRC)/gpu.sv
VERILOG_SOURCES += $(SRC)/icache.sv
VERILOG_SOURCES += $(SRC)/warp.sv
COMPILE_ARGS += -g2012

COCOTB_TOPLEVEL     ?= gpu
COCOTB_TEST_MODULES ?= 32bits/test_matadd
WAVES=1

include $(shell cocotb-config --makefiles)/Makefile.sim