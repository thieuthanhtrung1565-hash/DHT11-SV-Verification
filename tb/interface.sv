`ifndef DHT11_IF_SV
`define DHT11_IF_SV

// SỬA BƯỚC 1: Khai báo rõ input ports để nhận clk và rst_n từ tb_top
interface dht11_if(input logic clk);
	
  

    import dht11_pkg::*;


    logic rst_n;
    
    //physical DHT11 bus
    tri dht_data;
    logic dht_drv;
    logic dht_oe;
    assign dht_data = dht_oe ? dht_drv : 1'bz;

    //DUT output
    byte_t humidity;
    byte_t humidity_dec;     
    byte_t temperature;
    byte_t temperature_dec;  
    byte_t checksum;

    logic data_ready;

    //Debug Signals

    logic debug_dir; //to indicate the direction of the data line (input/output)
    logic [2:0] debug_state;
    logic [5:0] debug_bit_cnt;

    //Driver blocking block
    clocking drv_cb @(posedge clk);
        default input #1step output #1step;
        output dht_drv;
        output dht_oe;

        input humidity;
        input humidity_dec; 
        input temperature;
        input temperature_dec;  
        input checksum;
        input data_ready;
        input debug_dir;
        input dht_data;
        input debug_state;
        input debug_bit_cnt;

    endclocking

    //Monitor Clocking Block

    clocking mon_cb @(posedge clk);

        default input #1step;

        input dht_data;
        input humidity;
        input humidity_dec; 
        input temperature;
        input temperature_dec;  
        input checksum;
        input data_ready;
        input debug_dir;
        input debug_state;
        input debug_bit_cnt;

    endclocking

    modport MONITOR
    (
        clocking mon_cb,

        input clk,
        input rst_n
    );
modport DUT (
    input clk,
    input rst_n,
    inout dht_data,
    output humidity,
    output humidity_dec,
    output temperature,
    output  temperature_dec, 
    output checksum,
    output data_ready,
    output debug_dir,
    output debug_state,
    output debug_bit_cnt
);

modport DRIVER (
    clocking drv_cb,
    input clk,
    input rst_n,
    input dht_data // SỬA BƯỚC 2: Cấp quyền truy cập dht_data cho Driver
);

endinterface

`endif
