// ADC Calibration IP Core - Package of constants and definitions
// Пакет констант и определений для ядра калибровки АЦП

`ifndef ADC_CALIBRATION_PKG_V
`define ADC_CALIBRATION_PKG_V

// Параметры AXI Stream интерфейса
// AXI Stream interface parameters
parameter AXI_TDATA_WIDTH   = 16;    // Ширина данных (16 бит)
parameter AXI_TDEST_WIDTH   = 5;     // Ширина Tdest (5 бит = 32 канала)
parameter NUM_CHANNELS      = 32;    // Количество каналов (2^TDEST_WIDTH)

// Параметры коэффициентов
// Coefficient parameters
parameter COEFF_MULT_WIDTH  = 16;    // Ширина мультипликативного коэффициента (Q1.15)
parameter COEFF_ADD_WIDTH   = 16;    // Ширина аддитивного коэффициента (signed)
parameter COEFF_PAIR_WIDTH  = COEFF_MULT_WIDTH + COEFF_ADD_WIDTH;  // 32 бита на канал
parameter COEFF_VECTOR_WIDTH= NUM_CHANNELS * COEFF_PAIR_WIDTH;     // 1024 бита всего

// Параметры pipeline
// Pipeline parameters
parameter PIPELINE_DEPTH    = 3;     // Глубина конвейера (3 стадии)

// Промежуточные размеры для вычислений
// Intermediate computation widths
parameter MULT_RESULT_WIDTH = AXI_TDATA_WIDTH + COEFF_MULT_WIDTH;  // 32 бита (16+16)
parameter ADD_RESULT_WIDTH  = MULT_RESULT_WIDTH + 1;               // 33 бита для сложения

// Индексирование коэффициентов в векторе
// Coefficient indexing in vector
// coeff_vector[i*32+31:i*32+16] = mult, coeff_vector[i*32+15:i*32+0] = add
// где i = 0..31

`endif // ADC_CALIBRATION_PKG_V
