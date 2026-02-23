# ADC Calibration IP Core - Makefile for ModelSim simulation
# Makefile для ModelSim симуляции ядра калибровки АЦП

.PHONY: all compile simulate clean help wave

# Переменные
MODELSIM_DIR = modelsim_work
RTL_DIR = ../rtl
TB_DIR = ../tb

# Флаги компиляции
VLOG_FLAGS = -sv

# Выходные файлы
VCD_FILE = adc_calibration.vcd
TRANSCRIPT = transcript

# Цели по умолчанию
all: compile simulate

# Справка
help:
	@echo "ADC Calibration IP Core - Makefile"
	@echo ""
	@echo "Available targets:"
	@echo "  make help       - Show this help message"
	@echo "  make all        - Compile and run simulation (default)"
	@echo "  make compile    - Compile Verilog files"
	@echo "  make simulate   - Run ModelSim simulation"
	@echo "  make wave       - Open results in gtkwave"
	@echo "  make clean      - Remove generated files"
	@echo ""

# Создание рабочей директории и компиляция
compile:
	@echo "Compiling Verilog files..."
	@mkdir -p $(MODELSIM_DIR)
	@cd $(MODELSIM_DIR) && vlib work 2>/dev/null
	@cd $(MODELSIM_DIR) && vlog $(VLOG_FLAGS) \
		../$(RTL_DIR)/adc_calibration_pkg.v \
		../$(RTL_DIR)/adc_calibration_core.v \
		../$(TB_DIR)/stimulus_gen.v \
		../$(TB_DIR)/axi_stream_monitor.v \
		../$(TB_DIR)/adc_calibration_tb.v
	@echo "Compilation successful!"

# Запуск симуляции
simulate: compile
	@echo "Running simulation..."
	@cd $(MODELSIM_DIR) && vsim -c -do "run -all; exit" \
		work.adc_calibration_tb 2>&1 | grep -E "(Output TX|Test|ADC|Error|Failure|All tests|failed)" || true
	@echo "Simulation completed!"
	@echo "Output: $(VCD_FILE)"

# Просмотр волн в gtkwave
wave:
	@if [ -f "$(MODELSIM_DIR)/$(VCD_FILE)" ]; then \
		gtkwave $(MODELSIM_DIR)/$(VCD_FILE) --vcd -o wave.gtkw 2>/dev/null & \
	else \
		echo "Error: $(VCD_FILE) not found. Run 'make simulate' first."; \
	fi

# Очистка
clean:
	@echo "Cleaning up..."
	@rm -rf $(MODELSIM_DIR) $(TRANSCRIPT) *.wdb
	@echo "Clean completed!"

.DEFAULT_GOAL := help
