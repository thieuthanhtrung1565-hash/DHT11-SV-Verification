`ifndef DHT11_ASSERTIONS_SV
`define DHT11_ASSERTIONS_SV

module dht11_assertions (
    input logic clk,
    input logic rst, //Active-high, as defined by the module
    input logic dht_data,
    
    // DUT Outputs
    input dht11_pkg::byte_t humidity,
    input dht11_pkg::byte_t humidity_dec,
    input dht11_pkg::byte_t temperature,
    input dht11_pkg::byte_t temperature_dec,
    input dht11_pkg::byte_t checksum,
    input logic data_ready,
    
    // Debug Signals
    input logic debug_dir,
    input logic [2:0] debug_state,
    input logic [5:0] debug_bit_cnt
);

    import dht11_pkg::*;

    // 1. TIMING ASSERTIONS (Immediate)
    //---------------------------------------------------------
    realtime last_posedge_time;
    realtime last_negedge_time;
    realtime low_pulse_width;
    realtime high_pulse_width;
    parameter realtime TOLERANCE = 5.0; 
    realtime start_frame_time;
    realtime frame_duration;

    always @(negedge dht_data) begin
        if (!rst) begin
            high_pulse_width = $realtime - last_posedge_time;
            last_negedge_time = $realtime;
            
           // ACK HIGH timing (Measures the 80 µs ACK HIGH pulse at the end of the WAIT_ACK_END state)
            if (debug_state == 3'b111) begin 
                a_response_high: assert (high_pulse_width >= (DHT_RESPONSE_HIGH - TOLERANCE) && 
                                         high_pulse_width <= (DHT_RESPONSE_HIGH + TOLERANCE))
                else $error("[[TIMING] DHT_RESPONSE_HIGH violation: %0t us", high_pulse_width);
            end
            
           // Bit HIGH timing (Measured at the end of the READ_BIT_HIGH state)
            if (debug_state == 3'b101) begin 
                a_bit_high_width: assert (
                    (high_pulse_width >= (BIT0_HIGH - TOLERANCE) && high_pulse_width <= (BIT0_HIGH + TOLERANCE)) ||
                    (high_pulse_width >= (BIT1_HIGH - TOLERANCE) && high_pulse_width <= (BIT1_HIGH + TOLERANCE))
                )
               else
                    $error("[TIMING] Bit %0d HIGH pulse width violation: %0t us",
                        debug_bit_cnt, high_pulse_width);
            end
        end
    end

    always @(posedge dht_data) begin
        if (!rst) begin
            low_pulse_width = $realtime - last_negedge_time;
            last_posedge_time = $realtime;
            
            // Verify the 80 µs ACK LOW pulse at the end of the WAIT_ACK_HIGH state
            if (debug_state == 3'b011) begin 
                a_response_low: assert (low_pulse_width >= (DHT_RESPONSE_LOW - TOLERANCE) && 
                                        low_pulse_width <= (DHT_RESPONSE_LOW + TOLERANCE))
            
            else
                $error("[TIMING] DHT_RESPONSE_LOW pulse width violation: %0t us",
                    low_pulse_width);
            end 
        // Verify the 50 µs LOW pulse at the end of the READ_BIT_LOW state
            if (debug_state == 3'b100) begin 
                a_bit_start_low: assert (low_pulse_width >= (BIT_START_LOW - TOLERANCE) && 
                                         low_pulse_width <= (BIT_START_LOW + TOLERANCE))
            else
                $error("[TIMING] Bit %0d LOW pulse width violation: %0t us",
                    debug_bit_cnt, low_pulse_width);
            end 
        end
    end

//---------------------------------------------------------
// Additional Timing Check: Frame Length
// Measures the total duration of a complete DHT11 frame
//---------------------------------------------------------

always @(negedge dht_data) begin
    if (debug_state == 3'b010)
        start_frame_time = $realtime; // WAIT_ACK_LOW state
end

always @(posedge data_ready) begin
    if (!rst) begin
        frame_duration = $realtime - start_frame_time;

        // A valid DHT11 frame takes approximately:
        // ACK: 80 µs LOW + 80 µs HIGH
        // Data: 40 bits × (50 µs LOW + 26–28/70 µs HIGH)
        // End of frame: ~50 µs
        // Expected total duration: ~5 ms
        // Allowable range: 2 ms to 7 ms
        a_frame_length: assert (frame_duration >= 2000.0 && frame_duration <= 7000.0)
            else $error("[TIMING] Frame duration violation: %0t us",
                        frame_duration);
    end
end

//========================================================================
// 2. PROTOCOL & FUNCTIONAL ASSERTIONS (Concurrent)
//========================================================================

// Check that data_ready is asserted only after all 40 bits have been received.
// The previous state (STOP) must have completed bit index 39.
property p_40_bit_complete;
    @(posedge clk) disable iff (rst)
    $rose(data_ready) |-> ($past(debug_bit_cnt) == 39);
endproperty

a_40_bit_complete: assert property (p_40_bit_complete)
    else $error("[PROTOCOL] data_ready asserted before all 40 bits were received");

// Checksum verification (Modulo-256)
property p_checksum_valid;
    @(posedge clk) disable iff (rst)
    data_ready |-> (((humidity + humidity_dec + temperature + temperature_dec) & 8'hFF) == checksum);
endproperty

a_checksum_valid: assert property (p_checksum_valid)
    else $error("[FUNCTIONAL] Checksum verification failed");

// Output stability
property p_output_stable;
    @(posedge clk) disable iff (rst)
    data_ready |=> $stable(humidity) &&
                   $stable(humidity_dec) &&
                   $stable(temperature) &&
                   $stable(temperature_dec) &&
                   $stable(checksum)
                   s_until (debug_dir == 1'b1);
endproperty

a_output_stable: assert property (p_output_stable)
    else $error("[FUNCTIONAL] Output changed before the next frame started");

// Verify that data_ready is asserted for exactly one clock cycle
property p_data_ready_pulse;
    @(posedge clk) disable iff (rst)
    $rose(data_ready) |=> $fell(data_ready);
endproperty

a_data_ready_pulse: assert property (p_data_ready_pulse)
    else $error("[FUNCTIONAL] data_ready is not a single-cycle pulse");

//---------------------------------------------------------
// Additional Assertions Based on the Evaluation Criteria
//---------------------------------------------------------

// Direction control
property p_direction_control;
    @(posedge clk) disable iff (rst)
    debug_dir |-> (dht_data === 1'b0);
endproperty

a_direction_control: assert property (p_direction_control)
    else $error("[PROTOCOL] Bus contention detected: MCU is driving, but the data line is not LOW");

// Bit counter sequence
property p_bit_counter_seq;
    @(posedge clk) disable iff (rst)
    $changed(debug_bit_cnt) |->
        (debug_bit_cnt == $past(debug_bit_cnt) + 1 ||
         debug_bit_cnt == 0);
endproperty

a_bit_counter_seq: assert property (p_bit_counter_seq)
    else $error("[PROTOCOL] Unexpected bit counter sequence");

// ACK sequence
property p_ack_sequence;
    @(posedge clk) disable iff (rst)
    $fell(debug_dir)
        |=> (dht_data == 1'b1) [*1:$]
        ##1 (dht_data == 1'b0) [*1:$]
        ##1 (dht_data == 1'b1);
endproperty

a_ack_sequence: assert property (p_ack_sequence)
    else $error("[PROTOCOL] Invalid ACK sequence after the MCU released the data line");

//========================================================================
// 3. ASSERTION COVERAGE
//========================================================================

c_40_bit_complete   : cover property (p_40_bit_complete);
c_checksum_valid    : cover property (p_checksum_valid);
c_output_stable     : cover property (p_output_stable);
c_data_ready_pulse  : cover property (p_data_ready_pulse);
c_direction_control : cover property (p_direction_control);
c_bit_counter_seq   : cover property (p_bit_counter_seq);
c_ack_sequence      : cover property (p_ack_sequence);

endmodule

`endif