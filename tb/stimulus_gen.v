// ADC Calibration Core - Stimulus Generator
// Генератор стимулов для тестирования ядра калибровки АЦП

module stimulus_gen (
    input wire                 clk,
    input wire                 rst_n,
    
    // Выходной AXI Stream
    // Output AXI Stream
    output reg                 axis_tvalid,
    input wire                 axis_tready,
    output reg [15:0]          axis_tdata,
    output reg [4:0]           axis_tdest,
    
    // Управление генератором
    // Generator control
    input wire                 enable,
    input wire [15:0]          test_data_base    // Базовое значение данных для тестирования
);

    // Счетчики и состояние
    // Counters and state
    reg [5:0]   packet_count;     // Количество отправленных пакетов (0-31 в одном батче)
    reg [15:0]  batch_count;      // Номер батча
    reg [3:0]   state;            // Состояние генератора (для задержек между батчами)
    
    localparam STATE_ACTIVE = 4'h0;   // Передача данных
    localparam STATE_PAUSE  = 4'h1;   // Пауза между батчами
    
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            axis_tvalid <= 1'b0;
            axis_tdata <= 16'h0;
            axis_tdest <= 5'h0;
            packet_count <= 6'h0;
            batch_count <= 16'h0;
            state <= STATE_ACTIVE;
        end else if (enable) begin
            case (state)
                STATE_ACTIVE: begin
                    // Передаем 32 отсчета (по одному на каждый Tdest)
                    // Send 32 samples (one for each Tdest)
                    if (packet_count < 32) begin
                        axis_tvalid <= 1'b1;
                        axis_tdest <= packet_count[4:0];
                        
                        // Данные: базовое значение + небольшой offset для видимости
                        // Data: base value + small offset for visibility
                        axis_tdata <= test_data_base + {{11{1'b0}}, packet_count[4:0]};
                        
                        if (axis_tready) begin
                            packet_count <= packet_count + 1;
                        end
                    end else begin
                        // Конец батча, переходим на паузу
                        // End of batch, go to pause state
                        axis_tvalid <= 1'b0;
                        state <= STATE_PAUSE;
                        packet_count <= 6'h0;
                        batch_count <= batch_count + 1;
                    end
                end
                
                STATE_PAUSE: begin
                    // Пауза между батчами (~1000 тактов)
                    // Pause between batches (~1000 cycles)
                    axis_tvalid <= 1'b0;
                    if (packet_count >= 127) begin
                        state <= STATE_ACTIVE;
                        packet_count <= 6'h0;
                    end else begin
                        packet_count <= packet_count + 1;
                    end
                end
                
                default: begin
                    state <= STATE_ACTIVE;
                end
            endcase
        end else begin
            axis_tvalid <= 1'b0;
        end
    end

endmodule // stimulus_gen
