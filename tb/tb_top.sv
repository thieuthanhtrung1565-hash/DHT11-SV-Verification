`timescale 1us/1ns

// --- Include all verification files here (in the correct compilation order) ---
`include "dht11_pkg.sv"
`include "interface.sv"
`include "assertions_ver2.sv"

`include "transaction.sv"
`include "generator.sv"
`include "driver.sv"
`include "monitor.sv"
`include "scoreboard.sv"
//`include "coverage.sv"
`include "environment.sv"
`include "reset_test.sv"


import dht11_pkg::*;

module tb_top;

    // 1. Declare system signals
    logic clk;
    logic rst_n; // Testbench uses active-low reset

    // 2. Instantiate the Interface
    dht11_if vif(clk);

    // Add pull-up resistor here because tb_top is a module
    pullup(vif.dht_data);

    // 3. Instantiate the DUT (Design Under Test)
    dht11_interface dut (
        .clk             (clk),
        .rst_n             (vif.rst_n),          
        .dht_data        (vif.dht_data),
        .humidity        (vif.humidity),
        .humidity_dec    (vif.humidity_dec),
        .temperature     (vif.temperature),
        .temperature_dec (vif.temperature_dec),
        .checksum        (vif.checksum),
        .data_ready      (vif.data_ready),
        .debug_dir       (vif.debug_dir),
        .debug_state     (vif.debug_state),
        .debug_bit_cnt   (vif.debug_bit_cnt)
    );

    // 4. Bind Assertions to the DUT
    // Bind the dht11_assertions module inside the dht11_interface module
    bind dht11_interface dht11_assertions dht11_assert_inst (
        .clk             (clk),
     	.rst             (~vif.rst_n),            
        .dht_data        (dht_data),
        .humidity        (humidity),
        .humidity_dec    (humidity_dec),
        .temperature     (temperature),
        .temperature_dec (temperature_dec),
        .checksum        (checksum),
        .data_ready      (data_ready),
        .debug_dir       (debug_dir),
        .debug_state     (debug_state),
        .debug_bit_cnt   (debug_bit_cnt)
    );

    // 5. Clock Generation
    // Frequency: 50 MHz => Clock period: 20 ns = 0.02 us
    // Half-period: 10 ns = 0.01 us
    initial begin
        clk = 0;
        forever #0.01 clk = ~clk; 
    end

    // 6. Test Flow Control
    environment env;
    reset_test  rst_test;

    initial begin
    // Configure time display format for better readability ($time)
        $timeformat(-6, 2, " us", 10); 

        // Initialize the initial reset sequence
        vif.rst_n = 0;
        #0.1; // wait 100ns
        vif.rst_n = 1;

    // Initialize the verification environment
    env = new(vif);

    // TEST SCENARIO 1: RUN CORNER/RANDOM/SMOKE TEST
/*
    env.gen.mode = generator::RANDOM; // Fixed: Corrected enum name and encoding issue
    env.gen.num_transactions = 20; 
    env.run(); */


    // TEST SCENARIO 2: RUN RESET TEST (To run this scenario, comment out Scenario 1 and enable Scenario 2)

    rst_test = new(env, vif);
    // rst_test.mode = reset_test::RESET_ACK_LOW; <---- Updated: Test all 6 reset modes
    rst_test.run();



    #100; // Wait an additional 100 us before ending the simulation
    $display("[%0t] SIMULATION COMPLETED SUCCESSFULLY", $time);
    $finish;
    end 
    //---------------------------------------------------------
    // 7. Waveform Dumping
    initial begin
        //$dumpfile("dht11_wave.vcd");
       // $dumpvars(0, tb_top);
    end
endmodule 