`ifndef SCOREBOARD_SV
`define SCOREBOARD_SV

import dht11_pkg::*;

class scoreboard;

    virtual dht11_if vif;
    // Mailboxes
    //------------------------------------------------------------
    mailbox #(transaction) gen2sco;
    mailbox #(transaction) mon2sco;

    //------------------------------------------------------------
    // Transactions
    //------------------------------------------------------------
    transaction exp_tr;
    transaction act_tr;

    //------------------------------------------------------------
    // Statistic
    //------------------------------------------------------------
    int total_count;

    int pass_count;

    int fail_count;

    event sco_done;

    //------------------------------------------------------------
    // Constructor
    //------------------------------------------------------------
function new(
            virtual dht11_if vif, 
            mailbox #(transaction) gen2sco, 
            mailbox #(transaction) mon2sco
        );
        this.vif = vif;
        this.gen2sco = gen2sco;
        this.mon2sco = mon2sco;

        total_count = 0;
        pass_count  = 0;
        fail_count  = 0;

    endfunction
// Compare Expected vs Actual
function automatic bit compare();

    // Compare Transaction
    if(exp_tr.compare(act_tr))  //
    begin
        pass_count++;
        return 1;
    end
    else
    begin
        fail_count++;
        return 0;
    end

endfunction

// Add a task to flush the mailbox when a reset occurs
    task automatic flush_mailboxes();
        transaction dummy;
// try_get() retrieves a transaction if available; otherwise, it returns immediately without blocking.
        while(gen2sco.try_get(dummy)) begin end
        while(mon2sco.try_get(dummy)) begin end
    endtask
//------------------------------------------------------------
// Display Compare Result
//------------------------------------------------------------
task automatic display_compare(bit result);

    $display("");
    $display("==========================================================");
    $display("SCOREBOARD RESULT");
    $display("==========================================================");

    $display("Expected Transaction");
    exp_tr.display("EXPECTED");

    $display("");

    $display("Actual Transaction");
    act_tr.display("ACTUAL");

    $display("");

    if(result)
    begin
        $display("RESULT : PASS");
    end
    else
    begin
        $display("RESULT : FAIL");
    end

    $display("==========================================================");
    $display("");

endtask
//------------------------------------------------------------
// Scoreboard Main Task
//------------------------------------------------------------
    task automatic run();

        bit result;

        $display("");
        $display("========================================");
        $display("         SCOREBOARD START");
        $display("========================================");
        $display("");

        forever begin
                fork
                    // Thread 1: Normal transaction processing
                    begin : normal_compare
                        gen2sco.get(exp_tr);
                        mon2sco.get(act_tr); // Không còn sợ kẹt ở đây nữa
                        
                        total_count++;
                        result = compare();
                        display_compare(result);
                    end
                    
                    // Thread 2: Monitor for asynchronous reset
                    begin : reset_monitor
                        wait(vif.rst_n == 0); 
                        $display("[%0t][SCO] DUT reset detected. Flushing pending transactions...", $time);
                        //flush_mailboxes();
                        
                        // Wait until reset is deasserted before restarting the main loop
                        wait(vif.rst_n == 1);
                    end
                join_any
                
        // Forcefully terminate the remaining thread.
        // For example, if a reset occurs, the normal_compare thread is terminated immediately.
            disable fork; 
            -> sco_done;
        end
    endtask
//------------------------------------------------------------
// Print Final Scoreboard Report
//------------------------------------------------------------
    task automatic report();

        real pass_rate;

        if(total_count == 0)
            pass_rate = 0.0;
        else
            pass_rate = (pass_count * 100.0) / total_count;

        $display("");
        $display("======================================================");
        $display("                SCOREBOARD REPORT");
        $display("======================================================");
        $display("Total Frames    : %0d", total_count);
        $display("PASS            : %0d", pass_count);
        $display("FAIL            : %0d", fail_count);
        $display("Pass Rate       : %0.2f %%", pass_rate);
        $display("======================================================");

        if(fail_count == 0)
            $display("TEST RESULT : PASS");
        else
            $display("TEST RESULT : FAIL");

        $display("======================================================");
        $display("");

    endtask
endclass
`endif