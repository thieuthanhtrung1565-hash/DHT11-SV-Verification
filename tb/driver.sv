`ifndef DRIVER_SV
`define DRIVER_SV

import dht11_pkg::*;

class driver;

    virtual dht11_if.DRIVER vif;
    transaction tr;
    mailbox #(transaction) gen2drv;
    event drv_done;
    // Local Variables
    frame_t frame;

    // Constructor
    function new
    (
        virtual dht11_if.DRIVER vif,
        mailbox #(transaction) gen2drv
    );

        this.vif     = vif;
        this.gen2drv = gen2drv;
    endfunction
    // assign dht_data = (dht_oe) ? dht_drv : 1'bz;
    //TASK DRIVE LOW
    task automatic drive_low();
        vif.drv_cb.dht_drv <= LOW;
        vif.drv_cb.dht_oe  <= 1'b1;
    endtask


    // Drive HIGH
    //------------------------------------------------------------
    task automatic drive_high();
        vif.drv_cb.dht_drv <= HIGH;
        vif.drv_cb.dht_oe  <= 1'b1;
    endtask

    // Release Bus
    //------------------------------------------------------------
    task automatic release_bus();
        vif.drv_cb.dht_oe <= 1'b0;
    endtask


    // Read Bus to check MCU RELEASE
    //------------------------------------------------------------
    function automatic bit read_bus();
        return vif.drv_cb.dht_data;
    endfunction

    // Wait Until DUT Owns Bus
    //------------------------------------------------------------
    task automatic wait_dut_drive();
        wait(vif.drv_cb.debug_dir == DHT_DRIVE);  //=0
    endtask

    // Wait Until MCU Owns Bus
    //------------------------------------------------------------
    task automatic wait_mcu_drive();
        wait(vif.drv_cb.debug_dir == MCU_DRIVE);  //==1
    endtask

    // Reset
    //------------------------------------------------------------
    task automatic reset();
        release_bus();
        @(posedge vif.clk);
        while(vif.rst_n == 0)
        begin
            release_bus();
            @(posedge vif.clk);
        end

        // Clear the gen2drv mailbox after reset
        // ====================================================
        // while (gen2drv.try_get(tr)) begin
        //     // Keep retrieving transactions until the mailbox is empty
        //     // (try_get() returns 0 when no more transactions are available)
        // end

        $display("[%0t][DRV] Reset completed", $time);


    endtask

   /* //task mearsure pulse
    task automatic measure_full_pulse(output time low_width, output time high_width);
        time t_start;
        time t_mid;
        time t_end;

        // 1. Chờ cạnh xuống (Bắt đầu chu kỳ xung)
        @(negedge vif.dht_data);
        t_start = $time;

        // 2. Chờ cạnh lên (Chuyển từ LOW sang HIGH)
        @(posedge vif.dht_data);
        t_mid = $time;

        // 3. Chờ cạnh xuống tiếp theo (Kết thúc khoảng HIGH)
        @(negedge vif.dht_data);
        t_end = $time;

        // Tính toán độ rộng của từng khoảng     <---- sai gây treo
        low_width  = t_mid - t_start;
        high_width = t_end - t_mid;
    endtask*/   

    //task Wait MCU Start Signal
task automatic wait_start_signal();
        time t_start;
        time t_end;
        time mcu_low_time;

        $display("[%0t][DRV] Waiting MCU Start Signal", $time);

        // 1. Wait for the MCU to pull the data line LOW (Start of the 18 ms start signal)
        @(negedge vif.dht_data);
        t_start = $time;

        // 2. Wait for the MCU to release the bus (End of the start signal)
        @(posedge vif.dht_data);
        t_end = $time;

        //  Calculate the duration of the MCU LOW pulse
        mcu_low_time = t_end - t_start;
        $display("[%0t][DRV] MCU LOW = %0t us", $time, mcu_low_time);

        // Timing Check 
        if( mcu_low_time < MCU_START_MIN ) begin
            $error("[DRV] MCU Start Too Short");
            $fatal;
        end
        if ( mcu_low_time > MCU_START_MAX ) begin
            $error("[DRV] MCU Start Too Long");
            $fatal;
        end

        // 3. The MCU has released the bus. Wait for the bus release interval (20–40 µs) before sending the sensor ACK.
        #MCU_RELEASE_TIME;
        
        if(read_bus() !== HIGH) begin
            $error("[DRV] MCU failed to release the bus");
            $fatal;
        end

        $display("[%0t][DRV] Start signal detected. Ready to send ACK.", $time);
    endtask
    //Send response
    task automatic send_response();
        $display("[DRV] Sending ACK response");

        drive_low();
        #DHT_RESPONSE_LOW; //80us 

        drive_high();
        #DHT_RESPONSE_HIGH; //80us 

        $display("[DRV] ACK response completed");
    endtask

    // Send a single data bit
    task automatic send_bit(bit tx_bit);

      // Each bit begins with a 50 µs LOW pulse
        drive_low();
        #BIT_START_LOW;   //50us


        // Drive the HIGH pulse
        drive_high();

        if(tx_bit)
        begin
            // Logic '1'
            #BIT1_HIGH; 
        end
        else
        begin
            // Logic '0'
            #BIT0_HIGH;
        end
    endtask
    // Send One Byte (MSB First)
    task automatic send_byte(byte_t tx_byte);

    // Transmit bits from bit7 to bit0
        for(int i = BYTE_WIDTH-1; i >= 0; i--)
        begin
            send_bit(tx_byte[i]);
        end

        if(PRINT_DRV)   //to use debug 
        begin
            $display("[%0t][DRV] Byte Sent = 0x%02h (%0d)",
                        $time,
                        tx_byte,
                        tx_byte);
        end
    endtask

    // Send Complete DHT11 Frame
    task automatic send_frame();

    // Receive a transaction from the generator
        gen2drv.get(tr);
        if(PRINT_DRV)
        begin
            tr.display("DRV");
        end
        send_byte(tr.humidity_int);
        send_byte(tr.humidity_dec);
        send_byte(tr.temperature_int);
        send_byte(tr.temperature_dec);
        send_byte(tr.checksum);

        // End-of-frame (EOF) signal, the sensor pulls the data line LOW for approximately 50 µs before releasing the bus.
        drive_low();
        #BIT_START_LOW; // 50us

       // Release the data line
        release_bus();

        if(PRINT_DRV)
        begin
        $display("[DRV] Frame transmitted successfully");
        end
    endtask 
    //Drive main task
    task run();
        $display("=================================");
        $display(" DRIVER STARTED");
        $display("=================================");
        reset();
        
        forever begin
            // Run in parallel:
            // - Complete the current transaction
            // - Abort immediately if a reset occurs
            fork
                begin : normal_operation
                    wait_start_signal();
                    send_response();
                    send_frame();
                    ->drv_done;
                end
                
                begin : reset_monitor
                    wait(vif.rst_n == 0); // Detect an unexpected reset
                    $display("[%0t][DRV] Operation interrupted by reset", $time);
                    release_bus();
                    // Wait until reset is deasserted before restarting
                    wait(vif.rst_n == 1);
                end
            join_any
            
            disable fork;   // Terminate the remaining process
                            // (If the transaction completes normally, stop reset_monitor.
                            // If a reset occurs, stop normal_operation.)
        end
    endtask
endclass
`endif
