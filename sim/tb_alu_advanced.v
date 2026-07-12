module tb_alu_advanced;
    reg clk = 0, reset = 1;
    reg [3:0] a, b, opcode;
    reg start;
    wire [7:0] result;
    wire zero, carry, overflow, negative, busy, done;
    reg [3:0] expected_comb;   // 4-bit width, matches the DUT's combinational ops exactly
    reg [7:0] expected_mul;    // 8-bit width, only needed for the multiplier result

    alu_advanced dut(
        .clk(clk), .reset(reset), .a(a), .b(b), .opcode(opcode), .start(start),
        .result(result), .zero(zero), .carry(carry), .overflow(overflow),
        .negative(negative), .busy(busy), .done(done)
    );

    always #5 clk = ~clk;

    integer i;
    integer fail_count;

    initial begin
        fail_count = 0;
        start = 0;
        #12 reset = 0;

        // --- Test all combinational ops (single cycle, done should read 1 immediately) ---
        for (i = 0; i < 100; i = i + 1) begin
            a = $random; b = $random; opcode = $random % 8;
            @(posedge clk); #1;
            case (opcode)
                0: expected_comb = a + b;
                1: expected_comb = a - b;
                2: expected_comb = a & b;
                3: expected_comb = a | b;
                4: expected_comb = a ^ b;
                5: expected_comb = a << 1;
                6: expected_comb = a >> 1;
                7: expected_comb = (a < b) ? 1 : 0;
                default: expected_comb = 0;
            endcase
            // result is 8 bits wide (needed for MUL), so zero-extend expected_comb to match
            if (result !== {4'b0000, expected_comb}) begin
                $display("FAIL(comb): op=%0d a=%0d b=%0d got=%0d expected=%0d",
                          opcode, a, b, result, expected_comb);
                fail_count = fail_count + 1;
            end
        end

        // --- Test the FSM multiplier (multi-cycle, must wait for done) ---
        for (i = 0; i < 20; i = i + 1) begin
            a = $random % 16; b = $random % 16; opcode = 4'b1000;
            @(posedge clk);
            start = 1;
            @(posedge clk);
            start = 0;
            while (!done) @(posedge clk);
            #1;
            expected_mul = a * b;
            if (result !== expected_mul) begin
                $display("FAIL(mul): a=%0d b=%0d got=%0d expected=%0d", a, b, result, expected_mul);
                fail_count = fail_count + 1;
            end
        end

        if (fail_count == 0)
            $display("ALL TESTS PASSED (combinational ops + FSM multiplier).");
        else
            $display("%0d TESTS FAILED.", fail_count);

        $finish;
    end
endmodule