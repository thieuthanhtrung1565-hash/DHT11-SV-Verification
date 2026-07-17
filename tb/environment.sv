`ifndef ENVIRONMENT_SV
`define ENVIRONMENT_SV

import dht11_pkg::*;

class environment;

    // Components)
    generator      gen;
    driver         drv;
    monitor        mon;
    scoreboard     sco;
// Coverage collector disabled due to simulator license limitations
// dht11_coverage cov;

    // Mailboxes)
    mailbox #(transaction) gen2drv;
    mailbox #(transaction) gen2sco;
    mailbox #(transaction) mon2sco;

    // Virtual Interface
    virtual dht11_if vif;


    function new(virtual dht11_if vif);
        this.vif = vif;

        gen2drv = new();
        gen2sco = new();
        mon2sco = new();

        // 2. Instantiate and connect the verification components
        gen = new(gen2drv, gen2sco, generator::CORNER); 
        drv = new(vif, gen2drv);
        mon = new(vif, mon2sco);
        
        // Updated scoreboard requires the virtual interface to monitor reset events
        sco = new(vif, gen2sco, mon2sco); 
        sco.sco_done = gen.sco_done;
        
        // Coverage collector requires vif to sample data and FSM states
        // cov = new(vif); // Disabled due to simulator license limitations
    endfunction

    // Run all verification components in parallel
    task automatic test();
        $display("[%0t][ENV] Starting verification processes (threads)...", $time);
        fork
            gen.run();
            drv.run();
            mon.run();
            sco.run();
            // cov.run(); //Disabled
        join_any 
    endtask

// Wait for the system to complete the remaining transactions
    task automatic post_test();
    $display("[%0t][ENV] Generator completed. Waiting for pending transactions to complete...", $time);
        
        // Wait for the generator completion event
        wait(gen.gen_done.triggered);
        
    // Add a safety delay to allow the Monitor and Scoreboard
    // to process and verify the final bus transaction
    // (~10 ms, 500,000 clock cycles at 50 MHz)
        repeat(500000) @(posedge vif.clk); 
    endtask
    // Add a mailbox cleanup task for reset handling
    task flush_mailboxes();
        transaction tmp_tr;
        while(gen2drv.try_get(tmp_tr));
        while(gen2sco.try_get(tmp_tr));
        while(mon2sco.try_get(tmp_tr));
    endtask
//------------------------------------------------------------
// Main execution flow of the Environment
//------------------------------------------------------------
task automatic run();
    $display("==================================================");
    $display("           VERIFICATION ENVIRONMENT STARTED       ");
    $display("==================================================");
    
    // 1. Execute the main test sequence
    test();
    
    // 2. Wait for all remaining transactions to complete
    post_test();
    
    $display("==================================================");
    $display("           SIMULATION COMPLETED. GENERATING REPORT");
    $display("==================================================");
    
    // 3. Generate the verification report
    sco.report();
    // cov.report_coverage(); // Disabled due to simulator license limitations
    endtask

endclass

`endif