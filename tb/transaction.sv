`ifndef TRANSACTION_SV
`define TRANSACTION_SV

import dht11_pkg::*;

class transaction;

    // Data Fields 
    byte_t humidity_int;
    byte_t humidity_dec;

    byte_t temperature_int;
    byte_t temperature_dec;

    // Calculated Field
    byte_t checksum;

// Constraints (Disabled because randomization is unavailable
// without a Questa license.)
    /*
    constraint humidity_c
    {
        humidity_int inside {[0:100]};
        humidity_dec inside {[0:99]};
    }
    constraint temperature_c
    {
        temperature_int inside {[0:100]};
        temperature_dec inside {[0:99]};
    }
    */
    // Constructor
    function new();
    endfunction

    // Calculate Checksum
    function void calc_checksum();

        checksum =
              humidity_int
            + humidity_dec
            + temperature_int
            + temperature_dec;

    endfunction

// Post-randomization callback (Disabled because randomize()
// is no longer used. The generator calls calc_checksum() directly instead.
//------------------------------------------------------------
    /*
    function void post_randomize();
        calc_checksum();
    endfunction
    */

    
    // Copy
    //------------------------------------------------------------

    function transaction copy();

        transaction tr;

        tr = new();

        tr.humidity_int    = humidity_int;
        tr.humidity_dec    = humidity_dec;

        tr.temperature_int = temperature_int;
        tr.temperature_dec = temperature_dec;

        tr.checksum        = checksum;

        return tr;

    endfunction

    //------------------------------------------------------------
    // Compare
    //------------------------------------------------------------

    function bit compare(transaction rhs);

        if(rhs == null)
            return 0;

        if(humidity_int    != rhs.humidity_int)
            return 0;

        if(humidity_dec    != rhs.humidity_dec)
            return 0;

        if(temperature_int != rhs.temperature_int)
            return 0;

        if(temperature_dec != rhs.temperature_dec)
            return 0;

        if(checksum        != rhs.checksum)
            return 0;

        return 1;

    endfunction

    //------------------------------------------------------------
    // Display
    //------------------------------------------------------------

    function void display(string tag = "TRANS");

        $display("----------------------------------------------");
        $display("[%s]", tag);
        $display("Humidity    : %0d.%0d",
                    humidity_int,
                    humidity_dec);

        $display("Temperature : %0d.%0d",
                    temperature_int,
                    temperature_dec);

        $display("Checksum    : %0d (0x%02h)",
                    checksum,
                    checksum);

        $display("----------------------------------------------");

    endfunction

endclass

`endif