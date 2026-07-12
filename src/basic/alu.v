module alu(
    input  [3:0] a, b,
    input  [2:0] opcode,
    output reg [3:0] result,
    output zero, carry, overflow, negative
);
    wire [3:0] sum_out, b_operand;
    wire cout;
    reg  cin;

    // Subtraction trick: A - B = A + (~B) + 1
    assign b_operand = (opcode == 3'b001) ? ~b : b;

    always @(*) begin
        cin = (opcode == 3'b001) ? 1'b1 : 1'b0;
    end

    cla_adder_4bit adder_inst(
        .a(a), .b(b_operand), .cin(cin),
        .sum(sum_out), .cout(cout)
    );

    always @(*) begin
        case (opcode)
            3'b000: result = sum_out;          // ADD
            3'b001: result = sum_out;          // SUB
            3'b010: result = a & b;            // AND
            3'b011: result = a | b;            // OR
            3'b100: result = a ^ b;            // XOR
            3'b101: result = a << 1;           // Shift Left
            3'b110: result = a >> 1;           // Shift Right
            3'b111: result = (a < b) ? 4'b0001 : 4'b0000; // SLT
            default: result = 4'b0000;
        endcase
    end

    assign zero     = (result == 4'b0000);
    assign carry     = cout;
    assign negative  = result[3];
    assign overflow  = (opcode == 3'b000 || opcode == 3'b001) ?
                        ((a[3] == b_operand[3]) && (result[3] != a[3])) : 1'b0;
endmodule
