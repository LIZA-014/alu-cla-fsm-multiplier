module tb_alu;
    reg  [3:0] a, b;
    reg  [2:0] op;
    wire [3:0] result;
    wire zero, carry, overflow, negative;
    reg  [3:0] expected;

    alu dut(
        .a(a), .b(b), .opcode(op), .result(result),
        .zero(zero), .carry(carry), .overflow(overflow), .negative(negative)
    );

    integer i;
    integer fail_count;

    initial begin
        fail_count = 0;
        for (i = 0; i < 200; i = i + 1) begin
            a  = $random;
            b  = $random;
            op = $random % 8;
            #10;

            case (op)
                3'b000: expected = a + b;
                3'b001: expected = a - b;
                3'b010: expected = a & b;
                3'b011: expected = a | b;
                3'b100: expected = a ^ b;
                3'b101: expected = a << 1;
                3'b110: expected = a >> 1;
                3'b111: expected = (a < b) ? 4'b0001 : 4'b0000;
                default: expected = 4'b0000;
            endcase

            if (result !== expected) begin
                $display("FAIL: op=%0d a=%0d b=%0d got=%0d expected=%0d",
                          op, a, b, result, expected);
                fail_count = fail_count + 1;
            end
        end

        if (fail_count == 0)
            $display("ALL 200 TESTS PASSED.");
        else
            $display("%0d TESTS FAILED.", fail_count);

        $finish;
    end
endmodule
