`timescale 1 ns / 1 ps

module tb_sc_fifo_axi_v1_0;

    localparam integer AXI_CLK_PERIOD = 20;

    parameter integer FIFO_WIDTH = 16;
    parameter integer FIFO_DEPTH = 32;
    parameter integer FIFO_ALMOST_EMPTY_THRESHOLD = 1;
    parameter integer FIFO_ALMOST_FULL_THRESHOLD = 31;
    parameter integer FIFO_READ_LATENCY = 1;

    parameter integer C_S00_AXI_DATA_WIDTH = 32;
    parameter integer C_S00_AXI_ADDR_WIDTH = 6;

    localparam FPGA_REV_REG_ADDR   = 32'h0000_0000;
    localparam FIFO_RST_REG_ADDR   = 32'h0000_0004;
    localparam WR_DATA_REG_ADDR    = 32'h0000_0008;
    localparam RD_REQ_REG_ADDR     = 32'h0000_000C;
    localparam RD_DATA_REG_ADDR    = 32'h0000_0010;
    localparam STATUS_REG_ADDR     = 32'h0000_0014;
    localparam DATA_COUNT_REG_ADDR = 32'h0000_0018;
    localparam CONFIG_REG_ADDR     = 32'h0000_001C;
    localparam THRESHOLD_REG_ADDR  = 32'h0000_0020;

    localparam integer STATUS_RD_VALID = 4;
    localparam integer STATUS_FULL = 1;
    localparam integer STATUS_EMPTY = 0;

    reg [31:0] read_value;
    integer errors;
    integer k;
    integer polls;

    // Clock and reset
    reg S00_AXI_ACLK;
    reg S00_AXI_ARESETN;

    // Write address channel
    reg [C_S00_AXI_ADDR_WIDTH-1:0] S00_AXI_AWADDR;
    reg [2:0] S00_AXI_AWPROT;
    reg S00_AXI_AWVALID;
    wire S00_AXI_AWREADY;

    // Write data channel
    reg [C_S00_AXI_DATA_WIDTH-1:0] S00_AXI_WDATA;
    reg [(C_S00_AXI_DATA_WIDTH/8)-1:0] S00_AXI_WSTRB;
    reg S00_AXI_WVALID;
    wire S00_AXI_WREADY;

    // Write response channel
    wire [1:0] S00_AXI_BRESP;
    wire S00_AXI_BVALID;
    reg S00_AXI_BREADY;

    // Read address channel
    reg [C_S00_AXI_ADDR_WIDTH-1:0] S00_AXI_ARADDR;
    reg [2:0] S00_AXI_ARPROT;
    reg S00_AXI_ARVALID;
    wire S00_AXI_ARREADY;

    // Read data channel
    wire [C_S00_AXI_DATA_WIDTH-1:0] S00_AXI_RDATA;
    wire [1:0] S00_AXI_RRESP;
    wire S00_AXI_RVALID;
    reg S00_AXI_RREADY;

    // This module name must match your AXI slave's module declaration.
    SC_FIFO_IL_v1_0_S00_AXI #(
        .FIFO_WIDTH(FIFO_WIDTH),
        .FIFO_DEPTH(FIFO_DEPTH),
        .FIFO_ALMOST_EMPTY_THRESHOLD(FIFO_ALMOST_EMPTY_THRESHOLD),
        .FIFO_ALMOST_FULL_THRESHOLD(FIFO_ALMOST_FULL_THRESHOLD),
        .FIFO_READ_LATENCY(FIFO_READ_LATENCY),
        .C_S_AXI_DATA_WIDTH(C_S00_AXI_DATA_WIDTH),
        .C_S_AXI_ADDR_WIDTH(C_S00_AXI_ADDR_WIDTH)
    ) SC_FIFO_IL_v1_0_S00_AXI_inst (
        .S_AXI_ACLK(S00_AXI_ACLK),
        .S_AXI_ARESETN(S00_AXI_ARESETN),
        .S_AXI_AWADDR(S00_AXI_AWADDR),
        .S_AXI_AWPROT(S00_AXI_AWPROT),
        .S_AXI_AWVALID(S00_AXI_AWVALID),
        .S_AXI_AWREADY(S00_AXI_AWREADY),
        .S_AXI_WDATA(S00_AXI_WDATA),
        .S_AXI_WSTRB(S00_AXI_WSTRB),
        .S_AXI_WVALID(S00_AXI_WVALID),
        .S_AXI_WREADY(S00_AXI_WREADY),
        .S_AXI_BRESP(S00_AXI_BRESP),
        .S_AXI_BVALID(S00_AXI_BVALID),
        .S_AXI_BREADY(S00_AXI_BREADY),
        .S_AXI_ARADDR(S00_AXI_ARADDR),
        .S_AXI_ARPROT(S00_AXI_ARPROT),
        .S_AXI_ARVALID(S00_AXI_ARVALID),
        .S_AXI_ARREADY(S00_AXI_ARREADY),
        .S_AXI_RDATA(S00_AXI_RDATA),
        .S_AXI_RRESP(S00_AXI_RRESP),
        .S_AXI_RVALID(S00_AXI_RVALID),
        .S_AXI_RREADY(S00_AXI_RREADY)
    );

    // 50 MHz clock
    initial S00_AXI_ACLK = 1'b0;

    always #(AXI_CLK_PERIOD/2)
        S00_AXI_ACLK = ~S00_AXI_ACLK;

    task check_equal;
        input [31:0] actual;
        input [31:0] expected;
        begin
            if (actual !== expected) begin
                errors = errors + 1;

                $display(
                    "FAIL at %0t: got %08h, expected %08h",
                    $time, actual, expected
                );
            end
        end
    endtask

    task axi_write;
        input [31:0] address;
        input [31:0] data;

        reg address_done;
        reg data_done;

        begin
            address_done = 0;
            data_done = 0;

            @(negedge S00_AXI_ACLK);

            S00_AXI_AWADDR =
                address[C_S00_AXI_ADDR_WIDTH-1:0];

            S00_AXI_AWVALID = 1;
            S00_AXI_WDATA = data;

            S00_AXI_WSTRB =
                {(C_S00_AXI_DATA_WIDTH/8){1'b1}};

            S00_AXI_WVALID = 1;

            while (!address_done || !data_done) begin
                @(posedge S00_AXI_ACLK);

                if (S00_AXI_AWVALID && S00_AXI_AWREADY)
                    address_done = 1;

                if (S00_AXI_WVALID && S00_AXI_WREADY)
                    data_done = 1;

                @(negedge S00_AXI_ACLK);

                if (address_done)
                    S00_AXI_AWVALID = 0;

                if (data_done)
                    S00_AXI_WVALID = 0;
            end

            wait (S00_AXI_BVALID === 1'b1);
            #1;

            check_equal({30'b0, S00_AXI_BRESP}, 0);

            @(negedge S00_AXI_ACLK);
            S00_AXI_BREADY = 1;

            @(posedge S00_AXI_ACLK);
            @(negedge S00_AXI_ACLK);

            S00_AXI_BREADY = 0;
        end
    endtask

    task axi_read;
        input [31:0] address;
        output [31:0] data;

        begin
            @(negedge S00_AXI_ACLK);

            S00_AXI_ARADDR =
                address[C_S00_AXI_ADDR_WIDTH-1:0];

            S00_AXI_ARVALID = 1;

            @(posedge S00_AXI_ACLK);

            while (S00_AXI_ARREADY !== 1'b1)
                @(posedge S00_AXI_ACLK);

            @(negedge S00_AXI_ACLK);
            S00_AXI_ARVALID = 0;

            wait (S00_AXI_RVALID === 1'b1);
            #1;

            data = S00_AXI_RDATA;
            check_equal({30'b0, S00_AXI_RRESP}, 0);

            @(negedge S00_AXI_ACLK);
            S00_AXI_RREADY = 1;

            @(posedge S00_AXI_ACLK);
            @(negedge S00_AXI_ACLK);

            S00_AXI_RREADY = 0;
        end
    endtask

    task check_state;
        input integer count;

        reg [31:0] actual;
        reg [31:0] expected_flags;

        begin
            axi_read(DATA_COUNT_REG_ADDR, actual);
            check_equal(actual, count);

            expected_flags = 0;

            expected_flags[0] = (count == 0);
            expected_flags[1] = (count == FIFO_DEPTH);

            expected_flags[2] =
                (count <= FIFO_ALMOST_EMPTY_THRESHOLD);

            expected_flags[3] =
                (count >= FIFO_ALMOST_FULL_THRESHOLD);

            axi_read(STATUS_REG_ADDR, actual);

            // Ignore RD_VALID when checking the other status bits.
            check_equal(
                actual & 32'hFFFF_FFEF,
                expected_flags
            );
        end
    endtask

    // Stop if an AXI transaction never completes.
    initial begin
        #(AXI_CLK_PERIOD * 50000);

        $display(
            "FAIL: testbench timeout waiting for AXI/FIFO activity"
        );

        $finish;
    end

    initial begin
        errors = 0;

        S00_AXI_ARESETN = 0;

        S00_AXI_AWADDR = 0;
        S00_AXI_AWPROT = 0;
        S00_AXI_AWVALID = 0;

        S00_AXI_WDATA = 0;
        S00_AXI_WSTRB = {(C_S00_AXI_DATA_WIDTH/8){1'b1}};
        S00_AXI_WVALID = 0;
        S00_AXI_BREADY = 0;

        S00_AXI_ARADDR = 0;
        S00_AXI_ARPROT = 0;
        S00_AXI_ARVALID = 0;
        S00_AXI_RREADY = 0;

        // Apply AXI reset.
        repeat (5) @(posedge S00_AXI_ACLK);

        @(negedge S00_AXI_ACLK);
        S00_AXI_ARESETN = 1;

        repeat (10) @(posedge S00_AXI_ACLK);

        // ---------------------------------------------------------
        // Test 1: Read FPGA revision and FIFO parameters.
        // ---------------------------------------------------------
        $display("TEST 1: FPGA revision and FIFO parameters");

        axi_read(FPGA_REV_REG_ADDR, read_value);
        check_equal(read_value, 32'h5200_0004);

        axi_read(CONFIG_REG_ADDR, read_value);
        check_equal(
            read_value,
            {
                4'b0,
                FIFO_READ_LATENCY[3:0],
                FIFO_DEPTH[15:0],
                FIFO_WIDTH[7:0]
            }
        );

        axi_read(THRESHOLD_REG_ADDR, read_value);
        check_equal(
            read_value,
            {
                FIFO_ALMOST_FULL_THRESHOLD[15:0],
                FIFO_ALMOST_EMPTY_THRESHOLD[15:0]
            }
        );

        // ---------------------------------------------------------
        // Test 2: Reset values.
        // STATUS = 0x05: EMPTY and ALMOST_EMPTY.
        // DATA_COUNT = 0.
        // ---------------------------------------------------------
        $display("TEST 2: Reset values");

        axi_read(STATUS_REG_ADDR, read_value);
        check_equal(read_value, 32'h0000_0005);

        axi_read(DATA_COUNT_REG_ADDR, read_value);
        check_equal(read_value, 0);

        axi_read(RD_DATA_REG_ADDR, read_value);
        check_equal(read_value, 0);

        check_state(0);

        // ---------------------------------------------------------
        // Test 3: Write-only registers read back as zero.
        // ---------------------------------------------------------
        $display("TEST 3: Write-only registers read as zero");

        axi_read(FIFO_RST_REG_ADDR, read_value);
        check_equal(read_value, 0);

        axi_read(WR_DATA_REG_ADDR, read_value);
        check_equal(read_value, 0);

        axi_read(RD_REQ_REG_ADDR, read_value);
        check_equal(read_value, 0);

        // Additional check: revision register ignores writes.
        axi_write(FPGA_REV_REG_ADDR, 32'hFFFF_FFFF);

        axi_read(FPGA_REV_REG_ADDR, read_value);
        check_equal(read_value, 32'h5200_0004);

        // ---------------------------------------------------------
        // Test 4: Push 1, 4, 9, ..., 1024.
        // Each write must push exactly one word.
        // ---------------------------------------------------------
        $display("TEST 4: Push k*k for k = 1 through FIFO_DEPTH");

        for (k = 1; k <= FIFO_DEPTH; k = k + 1) begin
            axi_write(WR_DATA_REG_ADDR, k * k);
            check_state(k);
        end

        // Full FIFO must ignore an extra write.
        axi_write(WR_DATA_REG_ADDR, 32'hDEAD);
        check_state(FIFO_DEPTH);

        // Writing zero to command registers must do nothing.
        axi_write(FIFO_RST_REG_ADDR, 0);
        axi_write(RD_REQ_REG_ADDR, 0);
        check_state(FIFO_DEPTH);

        //--------------
        // Test 5
        //--------------------
            axi_write(DATA_COUNT_REG_ADDR, 32'hDEAD_BEEF);
            axi_read(DATA_COUNT_REG_ADDR,read_value); check(FIFO_DEPTH);
            
        // ---------------------------------------------------------
        // Test 6
        // ---------------------------------------------------------
        for (k = 1; k <= FIFO_DEPTH; k = k + 1) begin
            axi_write(RD_REQ_REG_ADDR, 32'h0000_0001);
            axi_read(STATUS_REG_ADDR,read_value);
            while(!read_value[STATUS_RD_VALID])
                axi_read(STATUS_REG_ADDR,read_value);
            axi_read(RD_DATA_REG_ADDR,read_value); check(k*k);
        end
        axi_read(STATUS_REG_ADDR, read_value); check(32'h0000_0015);
        axi_read(DATA_COUNT_REG_ADDR, read_value); check(0);
        
        //-----------------------------------------------
        // Test 7 
        //-----------------------------------
        axi_write(WR_DATA_REG_ADDR, 32'h0000_AAAA);
        axi_write(WR_DATA_REG_ADDR, 32'h0000_5555);
        axi_write(WR_DATA_REG_ADDR, 32'h0000_FFFF);
        axi_read(DATA_COUNT_REG_ADDR, read_value); check (3);
        axi_write(FIFO_RST_REG_ADDR, 32'h0000_0001);
        axi_read(FIFO_RST_REG_ADDR, read_value); check(0);
        axi_read(DATA_COUNT_REG_ADDR, read_value); check(0);
        axi_read(STATUS_REG_ADDR, read_value); check (32'h0000_0005);
        axi_read(RD_DATA_REG_ADDR, read_value);
        
        //---------------------------------------
        //Test 8
        //---------------------------------------
        axi_write(WR_DATA_REG_ADDR, 32'h0000_1234);
        axi_write(RD_REQ_REG_ADDR, 32'h0000_0001);
        axi_read(STATUS_REG_ADDR,read_value);
        while (!read_value[STATUS_RD_VALID])
            axi_read(STATUS_REG_ADDR,read_value);
        axi_read(RD_DATA_REG_ADDR,read_value); check(32'h0000_1234);
        
        repeat(10) @(posedge S00_AXI_ACLK);
        if (errors == 0)
            $display("PASS: AXI FIFO test completed");
        else
            $display("FAIL: %0d error(s)", errors);

        $finish;
    end

endmodule