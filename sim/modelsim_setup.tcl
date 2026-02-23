# ADC Calibration IP Core - ModelSim TCL script
# TCL скрипт для ModelSim

# Прекращение при ошибке
set StdArithmeticFailureMsg 1

# Создание библиотеки
if {[file exists work]} {
    vdel -all -lib work
}
vlib work

# Компиляция исходников
puts "Compiling Verilog files..."

vlog -sv ../rtl/adc_calibration_pkg.v
vlog -sv ../rtl/adc_calibration_core.v
vlog -sv ../tb/stimulus_gen.v
vlog -sv ../tb/axi_stream_monitor.v
vlog -sv ../tb/adc_calibration_tb.v

# Инстанцирование тестбенча
vsim -t 1ns work.adc_calibration_tb

# Добавление сигналов на волновую форму
add wave -position insertpoint sim:/adc_calibration_tb/clk
add wave -position insertpoint sim:/adc_calibration_tb/rst_n
add wave -position insertpoint sim:/adc_calibration_tb/calib_enable

# Входной AXI Stream
add wave -position insertpoint -group "Input AXI" \
    sim:/adc_calibration_tb/s_axis_tvalid \
    sim:/adc_calibration_tb/s_axis_tready \
    sim:/adc_calibration_tb/s_axis_tdata \
    sim:/adc_calibration_tb/s_axis_tdest

# Выходной AXI Stream
add wave -position insertpoint -group "Output AXI" \
    sim:/adc_calibration_tb/m_axis_tvalid \
    sim:/adc_calibration_tb/m_axis_tready \
    sim:/adc_calibration_tb/m_axis_tdata \
    sim:/adc_calibration_tb/m_axis_tdest

# Внутренние стадии pipeline (DUT)
add wave -position insertpoint -group "DUT Pipeline" \
    sim:/adc_calibration_tb/DUT/s1_tvalid \
    sim:/adc_calibration_tb/DUT/s1_tdata \
    sim:/adc_calibration_tb/DUT/s1_mult \
    sim:/adc_calibration_tb/DUT/s2_tvalid \
    sim:/adc_calibration_tb/DUT/s2_mult_result \
    sim:/adc_calibration_tb/DUT/s3_tvalid \
    sim:/adc_calibration_tb/DUT/s3_tdata

# Коэффициенты
add wave -position insertpoint -group "Coefficients" \
    sim:/adc_calibration_tb/coeff_vector

# Запуск симуляции на 100000 ns с логированием каждые 1000 ns
run 100000ns

# Завершение
exit
