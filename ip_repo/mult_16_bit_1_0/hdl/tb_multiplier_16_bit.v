`timescale 1ns / 1ps

module tb_multiplier_16_bit;

    localparam CLK_PERIOD = 8;  // 125 MHz = 8 ns period

    reg clk;
    reg rst_n;
    reg [15:0] a;
    reg [15:0] b;
    wire [31:0] prod;

    integer i;
    integer errors;

    // Instantiate your multiplier.
    multiplier_16_bit dut (
        .clk   (clk),
        .rst_n (rst_n),
        .a     (a),
        .b     (b),
        .prod  (prod)
    );

    // Generate the 125 MHz clock.
    initial clk = 1'b0;
    always #(CLK_PERIOD / 2) clk = ~clk;

    initial begin
        rst_n = 1'b0;
        a = 16'd0;
        b = 16'd0;
        errors = 0;

        // Hold the active-low reset for 10 clock cycles.
        repeat (10) @(negedge clk);
        rst_n = 1'b1;

        // Apply 32 pairs: 1 x 1 through 32 x 32.
        for (i = 1; i <= 32; i = i + 1) begin
            // Apply inputs on the falling edge.
            a = i;
            b = i;

            // Check after the rising edge updates the output.
            @(posedge clk);
            #1;

            if (prod !== (i * i)) begin
                $display("ERROR: %0d x %0d: expected %0d, got %0d",
                         a, b, i * i, prod);
                errors = errors + 1;
            end

            @(negedge clk);
        end

        // Return inputs to zero.
        a = 16'd0;
        b = 16'd0;
        repeat (3) @(negedge clk);

        if (errors == 0)
            $display("PASS: All 32 multiplication tests passed.");
        else
            $display("FAIL: %0d multiplication tests failed.", errors);

        $finish;
    end

endmodule