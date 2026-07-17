`ifndef RESET_TEST_SV
`define RESET_TEST_SV

import dht11_pkg::*;

class reset_test;

    typedef enum {
        RESET_ACK_LOW,
        RESET_ACK_HIGH,
        RESET_BIT0,
        RESET_BIT20,
        RESET_BIT39,
        RESET_STOP
    } reset_mode_t;

    environment env;
    virtual dht11_if vif;
    reset_mode_t mode;

    function new(environment env, virtual dht11_if vif);
        this.env = env;
        this.vif = vif;
    endfunction

    task automatic apply_reset();
        $display("[%0t][TEST] Assert Reset", $time);
        vif.rst_n = 0;
        repeat(5) @(posedge vif.clk);
        vif.rst_n = 1;
        $display("[%0t][TEST] Release Reset", $time);
    endtask

    task automatic wait_position();
        case(mode)
        RESET_ACK_LOW: begin
            wait(vif.debug_state == WAIT_ACK_LOW);
        end
        RESET_ACK_HIGH: begin
            wait(vif.debug_state == WAIT_ACK_HIGH);
        end
        RESET_BIT0: begin
            wait((vif.debug_state == READ_BIT_LOW || vif.debug_state == READ_BIT_HIGH) && vif.debug_bit_cnt == 0);
        end
        RESET_BIT20: begin
            wait((vif.debug_state == READ_BIT_LOW || vif.debug_state == READ_BIT_HIGH) && vif.debug_bit_cnt == 20);
        end
        RESET_BIT39: begin
            wait((vif.debug_state == READ_BIT_LOW || vif.debug_state == READ_BIT_HIGH) && vif.debug_bit_cnt == 39);
        end
        RESET_STOP: begin
            wait(vif.debug_state == STOP);
        end
        endcase
    endtask

    // Run

    task run();
        env.gen.mode = generator::RANDOM; 
        
        env.gen.num_transactions = 40;

        fork
            // 1. Run the verification environment continuously
            env.run();

            // 2. Thread to continuously monitor all reset scenarios
            begin
                mode = mode.first(); 
                
                forever begin
                    $display("\n==================================================");
                    $display("[%0t][TEST] Running reset mode: %s", $time, mode.name());
                    $display("==================================================");

                    wait_position();
                    apply_reset();
                    // Flush all mailboxes after reset
                    // ====================================================
                    env.flush_mailboxes();

                    // Post-reset verification
                    // Verify and report the DUT status after the reset event
                    // ====================================================
                    $display("\n[%0t][TEST] POST-RESET DUT STATUS CHECK", $time);
                    
                    // Verify that data_ready is deasserted after reset
                    if (vif.data_ready !== 1'b0) begin
                        $error("[%0t][TEST] ERROR: data_ready was not cleared after reset!", $time);
                    end
                    else begin
                        $display("[%0t][TEST] data_ready = 0 (PASS)", $time);
                    end

                    // Verify that all output registers are cleared after reset
                    if (vif.humidity !== 8'd0 || vif.temperature !== 8'd0 || vif.checksum !== 8'd0) begin
                        $error("[%0t][TEST] ERROR: Output registers were not cleared after reset!", $time);
                        $display("           Current values: Hum=%0d, Temp=%0d, Checksum=%0d",
                                vif.humidity, vif.temperature, vif.checksum);
                    end
                    else begin
                        $display("[%0t][TEST] Output registers cleared successfully (PASS)", $time);
                    end
                    
                   $display("[%0t][TEST] ---------------------------------------------", $time);
                // ====================================================
                // Resume the generator and scoreboard
                -> env.gen.drv_done;
                -> env.gen.sco_done;

                // ====================================================
                // Wait for two successful transactions to verify
                // stable operation after reset
                // ====================================================
                $display("[%0t][TEST] Waiting for two successful transactions to verify system stability...", $time);

                repeat(2) begin
                    @(posedge vif.data_ready);
                end

                #1; // Allow the scoreboard to print its log before continuing

                $display("[%0t][TEST] System is stable. Preparing to switch to the next reset mode.", $time);
                // ====================================================

                if (mode == mode.last()) begin
                    $display("\n==================================================");
                    $display("[TEST] ---> All six reset scenarios completed successfully <---");
                    $display("==================================================\n");
                    break;
                end

                    mode = mode.next(); 
                end
            end
        join_any
        
        disable fork; 
        $display("[TEST] Reset Test Finished");
    endtask
endclass

`endif