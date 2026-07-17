`ifndef MONITOR_SV
`define MONITOR_SV

import dht11_pkg::*;

class monitor;

    // Virtual Interface
    virtual dht11_if.MONITOR vif;

    mailbox #(transaction) mon2sco;
    transaction tr;
    function new
    (
        virtual dht11_if.MONITOR vif,
        mailbox #(transaction) mon2sco
    );
        this.vif     = vif;
        this.mon2sco = mon2sco;
    endfunction
    task automatic reset();

        while(vif.rst_n == 0)   //wait to out reset
            @(vif.mon_cb);
            @(vif.mon_cb);
        $display("[MON] Reset Completed");

    endtask

    task automatic capture_output();

        forever begin
            @(vif.mon_cb);

            //----------------------------------------------------
            // DUT has valid data
            if(vif.mon_cb.data_ready) begin

                tr = new();

                tr.humidity_int    = vif.mon_cb.humidity;
                tr.humidity_dec    = vif.mon_cb.humidity_dec;

                tr.temperature_int = vif.mon_cb.temperature;
                tr.temperature_dec = vif.mon_cb.temperature_dec;

                tr.checksum        = vif.mon_cb.checksum;

                //------------------------------------------------
                // Send to Scoreboard
                //------------------------------------------------
                mon2sco.put(tr);

                if(PRINT_MON) begin
                    tr.display("MON");
                end

            end

        end

    endtask

    //------------------------------------------------------------
    // Run
    //------------------------------------------------------------
    task run();

        $display("");
        $display("=================================");
        $display("MONITOR START");
        $display("=================================");
        $display("");

        reset();

        capture_output();

    endtask

endclass

`endif