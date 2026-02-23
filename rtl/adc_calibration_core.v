// ADC Calibration IP Core - Main Module
// Основной модуль ядра калибровки АЦП
// Функция: применение коэффициентов калибровки (мультипликативный и аддитивный)
// к отсчетам АЦП поступающим по шине AXI Stream

module adc_calibration_core (
    // Системные сигналы
    // System signals
    input wire                          clk,
    input wire                          rst_n,
    
    // Входной AXI Stream
    // Input AXI Stream
    input wire                          s_axis_tvalid,
    output wire                         s_axis_tready,
    input wire [15:0]                   s_axis_tdata,
    input wire [4:0]                    s_axis_tdest,
    
    // Выходной AXI Stream
    // Output AXI Stream
    output wire                         m_axis_tvalid,
    input wire                          m_axis_tready,
    output wire [15:0]                  m_axis_tdata,
    output wire [4:0]                   m_axis_tdest,
    
    // Управление калибровкой
    // Calibration control
    input wire                          calib_enable,
    input wire [1023:0]                 coeff_vector   // 32 канала × 32 бита (mult[15:0] || add[15:0])
);

    // Параметры (из пакета)
    localparam TDATA_W = 16;
    localparam TDEST_W = 5;
    localparam NUM_CH = 32;
    localparam MULT_W = 16;
    localparam ADD_W = 16;
    localparam MULT_RES_W = 32;
    localparam ADD_RES_W = 33;

    // =========================================================================
    // STAGE 0: Input stage (combinatorial)
    // Стадия 0: входная стадия (комбинаторная)
    // =========================================================================
    
    wire [15:0] input_tdata   = s_axis_tdata;
    wire [4:0]  input_tdest   = s_axis_tdest;
    wire        input_tvalid  = s_axis_tvalid;
    
    // Выборка коэффициентов по индексу Tdest
    // Select coefficients based on Tdest index
    wire [31:0] selected_coeff = coeff_vector[input_tdest * 32 +: 32];
    wire [15:0] coeff_mult     = selected_coeff[31:16];  // Мультипликативный (Q1.15)
    wire [15:0] coeff_add      = selected_coeff[15:0];   // Аддитивный (signed)
    
    // Получить реальные коэффициенты в зависимости от enable
    // Get actual coefficients based on enable signal
    wire [15:0] mult_active    = calib_enable ? coeff_mult : 16'h8000;  // identity: Q1.15 = 1.0 = 0x8000
    wire [15:0] add_active     = calib_enable ? coeff_add  : 16'h0000;   // identity: add = 0
    
    // Знаковое расширение входного данного для умножения
    // Sign extend input data for multiplication
    wire [31:0] tdata_extended = {{16{input_tdata[15]}}, input_tdata};
    
    // =========================================================================
    // STAGE 1: First pipeline register (at clock edge)
    // Стадия 1: первый регистр конвейера
    // =========================================================================
    
    reg [15:0]  s1_tdata;
    reg [4:0]   s1_tdest;
    reg         s1_tvalid;
    reg [15:0]  s1_mult;
    reg [15:0]  s1_add;
    reg [31:0]  s1_tdata_ext;
    
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            s1_tdata <= 16'h0000;
            s1_tdest <= 5'h00;
            s1_tvalid <= 1'b0;
            s1_mult <= 16'h8000;
            s1_add <= 16'h0000;
            s1_tdata_ext <= 32'h0;
        end else if (input_tvalid) begin
            s1_tdata <= input_tdata;
            s1_tdest <= input_tdest;
            s1_tvalid <= input_tvalid;
            s1_mult <= mult_active;
            s1_add <= add_active;
            s1_tdata_ext <= tdata_extended;
        end
    end
    
    // =========================================================================
    // STAGE 1: Multiplication (signed 16-bit × Q1.15 → 32-bit)
    // Стадия 1: умножение (16 бит × Q1.15 → 32 бита)
    // =========================================================================
    
    // Умножение знаковое в Verilog (по умолчанию)
    // Signed multiplication
    wire [31:0] mult_result = s1_tdata_ext * {s1_mult[15], s1_mult[14:0]};
    // Примечание: результат содержит полную точность 32-бита
    // Note: result contains full 32-bit precision from 16×16 multiplication
    
    // =========================================================================
    // STAGE 2: Second pipeline register + Addition
    // Стадия 2: второй регистр конвейера + сложение
    // =========================================================================
    
    reg [31:0]  s2_mult_result;
    reg [15:0]  s2_add;
    reg [4:0]   s2_tdest;
    reg         s2_tvalid;
    
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            s2_mult_result <= 32'h0;
            s2_add <= 16'h0;
            s2_tdest <= 5'h0;
            s2_tvalid <= 1'b0;
        end else if (s1_tvalid) begin
            s2_mult_result <= mult_result;
            s2_add <= s1_add;
            s2_tdest <= s1_tdest;
            s2_tvalid <= s1_tvalid;
        end
    end
    
    // Знаковое расширение коэффициента добавки (16 бит → 33 бита)
    // Sign extend add coefficient for addition
    wire [32:0] add_extended = {{17{s2_add[15]}}, s2_add};
    
    // Результат сложения (32 + 33 → 33 бита)
    // Addition result (need to be careful with widths)
    wire [32:0] add_result = $signed(s2_mult_result) + add_extended;
    
    // =========================================================================
    // STAGE 3: Third pipeline register + Scaling back to 16-bit
    // Стадия 3: третий регистр конвейера + масштабирование обратно к 16 битам
    // =========================================================================
    
    // Масштабирование: результат >> 15 (убрать дробную часть Q1.15)
    // Scaling: result >> 15 (remove Q1.15 fractional part)
    wire [31:0] scaled_result = {add_result[32], add_result[32:15]};  // Знак + 16 бит
    
    // Насыщение к 16-битным границам [-32768, 32767]
    // Saturation to 16-bit boundaries
    reg [15:0] saturated_result;
    
    always @* begin
        if ($signed(scaled_result) > 16'sh7FFF)
            saturated_result = 16'sh7FFF;  // Положительное насыщение
        else if ($signed(scaled_result) < 16'sh8000)
            saturated_result = 16'sh8000;  // Отрицательное насыщение
        else
            saturated_result = scaled_result[15:0];
    end
    
    // Третий регистр (выходной)
    // Third register (output)
    reg [15:0]  s3_tdata;
    reg [4:0]   s3_tdest;
    reg         s3_tvalid;
    
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            s3_tdata <= 16'h0;
            s3_tdest <= 5'h0;
            s3_tvalid <= 1'b0;
        end else if (s2_tvalid) begin
            s3_tdata <= saturated_result;
            s3_tdest <= s2_tdest;
            s3_tvalid <= s2_tvalid;
        end
    end
    
    // =========================================================================
    // Выходные назначения
    // Output assignments
    // =========================================================================
    
    assign m_axis_tvalid = s3_tvalid;
    assign m_axis_tdata = s3_tdata;
    assign m_axis_tdest = s3_tdest;
    
    // В нашей реализации нет backpressure (ready всегда 1)
    // No backpressure in our implementation (ready is always 1)
    assign s_axis_tready = 1'b1;

endmodule // adc_calibration_core
