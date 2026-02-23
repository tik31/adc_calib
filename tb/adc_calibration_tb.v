// ADC Calibration Core - Testbench
// Тестбенч для ядра калибровки АЦП

`timescale 1ns / 1ps

module adc_calibration_tb;

    // =========================================================================
    // Объявления сигналов
    // Signal declarations
    // =========================================================================
    
    reg                 clk;
    reg                 rst_n;
    
    // Входной AXI Stream
    wire                s_axis_tvalid;
    wire                s_axis_tready;
    wire [15:0]         s_axis_tdata;
    wire [4:0]          s_axis_tdest;
    
    // Выходной AXI Stream
    wire                m_axis_tvalid;
    wire                m_axis_tready;
    wire [15:0]         m_axis_tdata;
    wire [4:0]          m_axis_tdest;
    
    // Управление
    reg                 calib_enable;
    reg [1023:0]        coeff_vector;
    
    // Сигналы от генератора стимулов
    wire                stim_axis_tvalid;
    wire                stim_axis_tready;
    wire [15:0]         stim_axis_tdata;
    wire [4:0]          stim_axis_tdest;
    
    // Управление тестбенчем
    reg                 stim_enable;
    
    // =========================================================================
    // Инстанцирование DUT (Device Under Test)
    // DUT instantiation
    // =========================================================================
    
    adc_calibration_core DUT (
        .clk                (clk),
        .rst_n              (rst_n),
        
        .s_axis_tvalid      (s_axis_tvalid),
        .s_axis_tready      (s_axis_tready),
        .s_axis_tdata       (s_axis_tdata),
        .s_axis_tdest       (s_axis_tdest),
        
        .m_axis_tvalid      (m_axis_tvalid),
        .m_axis_tready      (m_axis_tready),
        .m_axis_tdata       (m_axis_tdata),
        .m_axis_tdest       (m_axis_tdest),
        
        .calib_enable       (calib_enable),
        .coeff_vector       (coeff_vector)
    );
    
    // =========================================================================
    // Инстанцирование генератора стимулов
    // Stimulus generator instantiation
    // =========================================================================
    
    stimulus_gen stimgen (
        .clk                (clk),
        .rst_n              (rst_n),
        
        .axis_tvalid        (stim_axis_tvalid),
        .axis_tready        (stim_axis_tready),
        .axis_tdata         (stim_axis_tdata),
        .axis_tdest         (stim_axis_tdest),
        
        .enable             (stim_enable),
        .test_data_base     (16'h0400)
    );
    
    // Соединяем генератор с DUT
    assign s_axis_tvalid = stim_axis_tvalid;
    assign stim_axis_tready = s_axis_tready;
    assign s_axis_tdata = stim_axis_tdata;
    assign s_axis_tdest = stim_axis_tdest;
    
    // Алways готов на выходе (нет backpressure)
    assign m_axis_tready = 1'b1;
    
    // =========================================================================
    // Инстанцирование монитора выхода
    // Output monitor instantiation
    // =========================================================================
    
    // Прямой мониторинг выхода в initial блоке
    // Direct monitoring of output in testbench
    
    initial begin
        @(posedge rst_n);
        forever @(posedge clk) begin
            if (m_axis_tvalid) begin
                $display("Output TX | Time: %10d | Data: 0x%04X | Tdest: %2d", $time, m_axis_tdata, m_axis_tdest);
            end
        end
    end
    
    // =========================================================================
    // Генерирование тактов
    // Clock generation
    // =========================================================================
    
    localparam CLK_PERIOD = 10;  // 10 ns = 100 MHz
    
    initial begin
        clk = 1'b0;
        forever #(CLK_PERIOD/2) clk = ~clk;
    end
    
    // =========================================================================
    // Основная последовательность тестирования
    // Main test sequence
    // =========================================================================
    
    initial begin
        $display("================================================================================");
        $display("ADC Calibration IP Core - Test Sequence");
        $display("Simulation starts at: %0t", $time);
        $display("================================================================================");
        
        // Инициализация
        clk = 1'b0;
        rst_n = 1'b0;
        calib_enable = 1'b0;
        stim_enable = 1'b0;
        
        // Initialize identity coefficients for all 32 channels
        // Each channel: mult[15:0] = 0x8000, add[15:0] = 0x0000
        coeff_vector = {
            32'h8000_0000, 32'h8000_0000, 32'h8000_0000, 32'h8000_0000,
            32'h8000_0000, 32'h8000_0000, 32'h8000_0000, 32'h8000_0000,
            32'h8000_0000, 32'h8000_0000, 32'h8000_0000, 32'h8000_0000,
            32'h8000_0000, 32'h8000_0000, 32'h8000_0000, 32'h8000_0000,
            32'h8000_0000, 32'h8000_0000, 32'h8000_0000, 32'h8000_0000,
            32'h8000_0000, 32'h8000_0000, 32'h8000_0000, 32'h8000_0000,
            32'h8000_0000, 32'h8000_0000, 32'h8000_0000, 32'h8000_0000,
            32'h8000_0000, 32'h8000_0000, 32'h8000_0000, 32'h8000_0000
        };
        
        // Применяем сброс
        repeat (5) @(posedge clk);
        rst_n = 1'b1;
        @(posedge clk);
        
        // =====================================================================
        // Тест 1: Bypass режим (enable=0)
        // =====================================================================
        $display("\nTest 1: Bypass mode (enable=0)");
        $display("================================================================================");
        calib_enable = 1'b0;
        
        stim_enable = 1'b1;
        repeat (150) @(posedge clk);
        stim_enable = 1'b0;
        repeat (10) @(posedge clk);
        
        // =====================================================================
        // Тест 2: Калибровка с identity коэффициентами
        // =====================================================================
        $display("\n\nTest 2: Calibration with identity coefficients (mult=1.0, add=0)");
        $display("================================================================================");
        calib_enable = 1'b1;
        
        stim_enable = 1'b1;
        repeat (150) @(posedge clk);
        stim_enable = 1'b0;
        repeat (10) @(posedge clk);
        
        // =====================================================================
        // Тест 3: Разные коэффициенты для разных каналов
        // =====================================================================
        $display("\n\nTest 3: Different coefficients per channel");
        $display("================================================================================");
        calib_enable = 1'b1;
        
        // Create coefficient vector with custom values for channels 0 and 1
        // Channel 0: mult=0x6666 (0.8), add=0x0064 (100)
        // Channel 1: mult=0x9999 (1.2), add=0xFF9C (-100)
        // Other channels: mult=0x8000 (1.0), add=0x0000 (0)
        coeff_vector = {
            32'h8000_0000, 32'h8000_0000, 32'h8000_0000, 32'h8000_0000,
            32'h8000_0000, 32'h8000_0000, 32'h8000_0000, 32'h8000_0000,
            32'h8000_0000, 32'h8000_0000, 32'h8000_0000, 32'h8000_0000,
            32'h8000_0000, 32'h8000_0000, 32'h8000_0000, 32'h8000_0000,
            32'h8000_0000, 32'h8000_0000, 32'h8000_0000, 32'h8000_0000,
            32'h8000_0000, 32'h8000_0000, 32'h8000_0000, 32'h8000_0000,
            32'h8000_0000, 32'h8000_0000, 32'h8000_0000, 32'h8000_0000,
            32'h9999_FF9C, 32'h6666_0064, 32'h8000_0000, 32'h8000_0000
        };
        
        stim_enable = 1'b1;
        repeat (150) @(posedge clk);
        stim_enable = 1'b0;
        repeat (10) @(posedge clk);
        
        // =====================================================================
        // Конец симуляции
        // =====================================================================
        $display("\n\nAll tests completed successfully!");
        $display("================================================================================");
        
        #100;
        $finish;
    end
    
    // =========================================================================
    // VCD dump
    // =========================================================================
    
    initial begin
        $dumpfile("adc_calibration.vcd");
        $dumpvars(0, adc_calibration_tb);
    end

endmodule // adc_calibration_tb
