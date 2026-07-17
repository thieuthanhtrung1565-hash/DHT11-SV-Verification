module dht11_interface (
    input clk,            // 50 MHz input clock
    input rst_n,            // Reset
    inout dht_data,       // Bidirectional data line
    output reg [7:0] humidity,
    output reg [7:0] humidity_dec,   
    output reg [7:0] temperature,
    output reg [7:0] temperature_dec, 
    output reg data_ready, // Pulled high for 1 clock cycle upon success
    output debug_dir,      // Optional debug output
    output reg [7:0] checksum,

    output logic [2:0] debug_state,
    output logic [5:0] debug_bit_cnt
);


    // Trạng thái (State machine)
    parameter IDLE          = 3'b000;
    parameter INIT_LOW      = 3'b001;
    parameter WAIT_ACK_LOW  = 3'b010;
    parameter WAIT_ACK_HIGH = 3'b011;
    parameter WAIT_ACK_END  = 3'b111; 
    parameter READ_BIT_LOW  = 3'b100;
    parameter READ_BIT_HIGH = 3'b101;
    parameter STOP          = 3'b110;

    reg [2:0] state;
    reg [25:0] timer_cnt;  
    reg dht_dir;           // Direction control: 1 = drive LOW, 0 = release (High-Z)
    
    reg [39:0] rcv_data;   
    reg [5:0] bit_index;   

    assign debug_state = state;
    assign debug_bit_cnt = bit_index;
    

    assign dht_data = dht_dir ? 1'b0 : 1'bz;
    assign debug_dir = dht_dir;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= IDLE;
            dht_dir <= 1'b0; 
            data_ready <= 1'b0;
            humidity <= 8'd0;
            humidity_dec <= 0;
            temperature <= 8'd0;
            temperature_dec  <= 0;
            timer_cnt <= 0;
            bit_index <= 0;
            rcv_data <= 40'b0;
            checksum <= 8'd0;
        end else begin
            data_ready <= 1'b0;

            case (state)
                IDLE: begin
                    dht_dir <= 1'b0; 
                    timer_cnt <= timer_cnt + 1;
                    // Waiting 1s (50_000_000 clock cycles at 50MHz)
                    if (timer_cnt >= 26'd50_000) begin // Reduced to 50,000 cycles for faster simulation
                        state <= INIT_LOW;
                        timer_cnt <= 0;
                    end
                end

                /// 1. The MCU actively pulls the data line LOW for at least 18 ms to initiate communication with the sensor.
                INIT_LOW: begin
                    dht_dir <= 1'b1; // // MCU drives the data line LOW
                    timer_cnt <= timer_cnt + 1;
                    if (timer_cnt >= 26'd900_000) begin // 18 ms
                        dht_dir <= 1'b0;  // Release the data line to receive the sensor ACK
                        state <= WAIT_ACK_LOW;
                        timer_cnt <= 0;
                    end
                end

               // 2. Wait for the sensor to pull the data line LOW (ACK start)
                WAIT_ACK_LOW: begin
                    if (dht_data == 1'b0) begin
                        state <= WAIT_ACK_HIGH;
                    end
                end

                // 3. Wait for the sensor ACK HIGH pulse
                WAIT_ACK_HIGH: begin
                    if (dht_data == 1'b1) begin
                        state <= WAIT_ACK_END; 
                    end
                end
                WAIT_ACK_END: begin
                    if (dht_data == 1'b0) begin
                        state <= READ_BIT_LOW;
                    end
                end
                // 4. Start reading data (wait for the 50 µs LOW pulse before each data bit)
                READ_BIT_LOW: begin
                    if (dht_data == 1'b1) begin 
                        state <= READ_BIT_HIGH;
                        timer_cnt <= 0; 
                    end
                end

                // 5. Measure the HIGH pulse width to decode the received bit
                READ_BIT_HIGH: begin
                    if (dht_data == 1'b1) begin
                        timer_cnt <= timer_cnt + 1; 
                    end else begin

                        if (timer_cnt > 26'd2000) 
                            rcv_data[39 - bit_index] <= 1'b1; //  bit 1
                        else 
                            rcv_data[39 - bit_index] <= 1'b0; //  bit 0
                        
                        if (bit_index == 39) begin
                            state <= STOP;
                        end else begin
                            bit_index <= bit_index + 1;
                            state <= READ_BIT_LOW; // Return to waiting for the 50 µs LOW pulse before the next data bit
                        end
                    end
                end

                // 6. Verify the checksum and store the received data
                STOP: begin
                    dht_dir <= 1'b0; // Ensure the data line is released
                    if (rcv_data[39:32] + rcv_data[31:24] + rcv_data[23:16] + rcv_data[15:8] == rcv_data[7:0]) begin
                        humidity <= rcv_data[39:32];
                        humidity_dec <= rcv_data[31:24];       
                        temperature <= rcv_data[23:16];
                        temperature_dec <= rcv_data[15:8];     
                        data_ready <= 1'b1;
                        checksum <= rcv_data[7:0];
                    end
                    state <= IDLE;
                    timer_cnt <= 0;
                    bit_index <= 0;
                end
                
                default: state <= IDLE;
            endcase
        end
    end
endmodule