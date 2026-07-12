module alu_advanced(
    input  clk, reset,
    input  [3:0] a, b,
    input  [3:0] opcode,
    input  start,               // must be pulsed for 1 cycle to kick off MUL
    output reg [7:0] result,    // widened to 8 bits to hold the MUL product
    output zero, carry, overflow, negative,
    output busy, done
);
    localparam ADD    = 4'b0000;
    localparam SUB    = 4'b0001;
    localparam AND_OP = 4'b0010;
    localparam OR_OP  = 4'b0011;
    localparam XOR_OP = 4'b0100;
    localparam SHL    = 4'b0101;
    localparam SHR    = 4'b0110;
    localparam SLT    = 4'b0111;
    localparam MUL    = 4'b1000;

    wire [3:0] sum_out, b_operand;
    wire cout;
    reg  cin;

    assign b_operand = (opcode == SUB) ? ~b : b;
    always @(*) cin = (opcode == SUB) ? 1'b1 : 1'b0;

    cla_adder_4bit adder_inst(
        .a(a), .b(b_operand), .cin(cin),
        .sum(sum_out), .cout(cout)
    );

    wire [7:0] mult_product;
    wire mult_done, mult_busy;

    mult_fsm u_mult(
        .clk(clk), .reset(reset),
        .start(start && (opcode == MUL)),
        .a(a), .b(b),
        .product(mult_product), .done(mult_done), .busy(mult_busy)
    );

    assign busy = mult_busy;
    // combinational ops are always "done" the same cycle; MUL needs the FSM's done
    assign done = (opcode == MUL) ? mult_done : 1'b1;

    reg [3:0] comb_result;
    always @(*) begin
        case (opcode)
            ADD:    comb_result = sum_out;
            SUB:    comb_result = sum_out;
            AND_OP: comb_result = a & b;
            OR_OP:  comb_result = a | b;
            XOR_OP: comb_result = a ^ b;
            SHL:    comb_result = a << 1;
            SHR:    comb_result = a >> 1;
            SLT:    comb_result = (a < b) ? 4'b0001 : 4'b0000;
            default: comb_result = 4'b0000;
        endcase
    end

    always @(*) begin
        if (opcode == MUL)
            result = mult_product;
        else
            result = {4'b0000, comb_result};
    end

    assign zero     = (opcode == MUL) ? (mult_product == 8'b0) : (comb_result == 4'b0000);
    assign carry    = cout;                       // only meaningful for ADD/SUB
    assign negative = (opcode == MUL) ? 1'b0 : comb_result[3];  // MUL result is unsigned
    assign overflow = (opcode == ADD || opcode == SUB) ?
                       ((a[3] == b_operand[3]) && (sum_out[3] != a[3])) : 1'b0;
endmodule
