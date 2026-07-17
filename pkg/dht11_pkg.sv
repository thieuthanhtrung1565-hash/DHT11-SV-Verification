`ifndef DHT11_PKG_SV
`define DHT11_PKG_SV

package dht11_pkg;

    //---------------------------------------------------------
    // Simulation Time
    //---------------------------------------------------------
    timeunit      1us;
    timeprecision 1ns;

    //---------------------------------------------------------
    // DHT11 Timing Parameters (Datasheet)
    //---------------------------------------------------------

    // MCU Start Signal
    parameter time MCU_START_MIN      = 18000;   // 18 ms
    parameter time MCU_START_MAX      = 20000;   // 20 ms (TB check upper limit)
    parameter time MCU_RELEASE_TIME   = 30;      // 20~40 us, chọn 30 us

    // Sensor Response
    parameter time DHT_RESPONSE_LOW   = 80;      // 80 us
    parameter time DHT_RESPONSE_HIGH  = 80;      // 80 us

    // Data Bit Timing
    parameter time BIT_START_LOW      = 50;      // 50 us

    parameter time BIT0_HIGH          = 27;      // 26~28 us
    parameter time BIT1_HIGH          = 70;      // 70 us

    //---------------------------------------------------------
    // DHT11 Frame & Types
    //---------------------------------------------------------
    parameter int FRAME_BITS = 40;
    parameter int BYTE_WIDTH = 8;

    typedef logic [7:0]  byte_t;
    typedef logic [39:0] frame_t;

    //---------------------------------------------------------
    // Logic Levels
    //---------------------------------------------------------
    parameter bit LOW  = 1'b0;
    parameter bit HIGH = 1'b1;

    //---------------------------------------------------------
    // Bus Direction
    //---------------------------------------------------------
    typedef enum bit {
        DHT_DRIVE = 1'b0,
        MCU_DRIVE = 1'b1
    } bus_dir_t;

    //---------------------------------------------------------
    // DHT11 FSM States
    //---------------------------------------------------------
    typedef enum logic [2:0] {
        IDLE          = 3'b000,
        INIT_LOW      = 3'b001,
        WAIT_ACK_LOW  = 3'b010,
        WAIT_ACK_HIGH = 3'b011,
        READ_BIT_LOW  = 3'b100,
        READ_BIT_HIGH = 3'b101,
        STOP          = 3'b110
    } dht_state_t;

    //---------------------------------------------------------
    // Debug & Print Control
    //---------------------------------------------------------
    parameter bit PRINT_GEN = 1;
    parameter bit PRINT_DRV = 1;
    parameter bit PRINT_MON = 1;
    parameter bit PRINT_SCO = 1;

    //---------------------------------------------------------
    // Number of Transactions
    //---------------------------------------------------------
    parameter int NUM_TRANSACTION = 20;

endpackage

`endif