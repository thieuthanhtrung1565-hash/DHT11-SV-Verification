`ifndef GENERATOR_SV
`define GENERATOR_SV

import dht11_pkg::*;

class generator;
    typedef enum {SMOKE, RANDOM, CORNER} test_mode_t;
    transaction tr;
    mailbox #(transaction) gen2drv;
    mailbox #(transaction) gen2sco; 
    event drv_done;
    event sco_done;
    event gen_done;
    test_mode_t mode;
    int num_transactions=0;

    function new(mailbox #(transaction) gen2drv, mailbox #(transaction) gen2sco, test_mode_t mode);
        this.gen2drv = gen2drv;
        this.mode = mode;
        this.gen2sco = gen2sco;     
    endfunction

    // Smoke mode: Generate a single transaction and send it to the driver and scoreboard
    task smoke();
        $display("[GEN] Starting Smoke test");
        tr = new();
        tr.humidity_int = 50;
        tr.humidity_dec = 0;
        tr.temperature_int = 25;
        tr.temperature_dec = 0;
        
        // Calculate the checksum manually
        tr.calc_checksum();

        gen2drv.put(tr.copy());
        gen2sco.put(tr.copy());
        @(sco_done);
        $display("[GEN] Smoke test completed");
        -> gen_done;
    endtask

    task random();
        int current_trans = 1; // Local transaction counter (starts from 1)
        $display("[GEN] Starting Random test");
        repeat (num_transactions) begin
            $display("[%0t][GEN] Generating transaction %0d of %0d",
                     $time, current_trans, num_transactions);

            tr = new();
            
            // Use $urandom_range() instead of randomize() due to simulator license limitations
            tr.humidity_int    = $urandom_range(20, 90);
            tr.humidity_dec    = $urandom_range(0, 9);
            tr.temperature_int = $urandom_range(15, 45);
            tr.temperature_dec = $urandom_range(0, 9);

            // Calculate the checksum manually
            tr.calc_checksum();

            gen2drv.put(tr.copy());
            gen2sco.put(tr.copy());
            @(sco_done);
            current_trans++;
        end
        $display("[GEN] Random test completed");
        -> gen_done;
    endtask

    task corner();
        $display("[GEN] Starting Corner test");
        for(int i = 0; i < 4; i++) begin
            tr = new();
            case(i)
                0: begin
                    tr.humidity_int = 0;
                    tr.humidity_dec = 0;
                    tr.temperature_int = 0;
                    tr.temperature_dec = 0;
                end
                1: begin
                    tr.humidity_int = 100;
                    tr.humidity_dec = 0;
                    tr.temperature_int = 100;
                    tr.temperature_dec = 0;
                end
                2: begin
                    tr.humidity_int = 50;
                    tr.humidity_dec = 0;
                    tr.temperature_int = 25;
                    tr.temperature_dec = 0;
                end
                3: begin
                    tr.humidity_int = 75;
                    tr.humidity_dec = 5;
                    tr.temperature_int = 30;
                    tr.temperature_dec = 5;
                end
            endcase
            
            // Calculate the checksum manually
            tr.calc_checksum();

            gen2drv.put(tr.copy());
            gen2sco.put(tr.copy());
            @(sco_done);
        end
        $display("[GEN] Corner test completed");
        -> gen_done;
    endtask
    
    task run();
        case(mode)
            SMOKE: smoke();
            RANDOM: random();
            CORNER: corner();
            default: $fatal(1, "Unknown test mode");
        endcase
    endtask
endclass
`endif