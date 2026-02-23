// AXI Stream Monitor
// Монитор для наблюдения за AXI Stream трафиком

module axi_stream_monitor (
    input wire                 clk,
    input wire                 rst_n,
    
    // AXI Stream интерфейс
    // AXI Stream interface
    input wire                 axis_tvalid,
    input wire                 axis_tready,
    input wire [15:0]          axis_tdata,
    input wire [4:0]           axis_tdest,
    
    // Управление монитором
    // Monitor control
    input wire                 enable,
    input wire [31:0]          transaction_limit
);

    // Счетчик транзакций
    // Transaction counter
    reg [31:0]  transaction_count;
    
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            transaction_count <= 32'h0;
        end else if (enable) begin
            if (axis_tvalid && axis_tready) begin
                transaction_count <= transaction_count + 1;
                
                // Вывод информации о транзакции (на английском)
                // Print transaction information (in English)
                $display("Time: %10d | TX %d | Data: 0x%04X | Tdest: %2d",
                    $time, transaction_count, axis_tdata, axis_tdest);
                
                // Проверка лимита транзакций
                // Check transaction limit
                if (transaction_limit > 0 && transaction_count >= transaction_limit - 1) begin
                    $display("Transaction limit reached: %d transactions", transaction_count + 1);
                    $finish;
                end
            end
        end
    end

endmodule // axi_stream_monitor
