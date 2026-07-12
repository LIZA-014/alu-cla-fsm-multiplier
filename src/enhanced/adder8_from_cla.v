module adder8_from_cla(
    input  [7:0] a, b,
    output [7:0] sum,
    output cout
);
    wire c4;
    cla_adder_4bit lo(.a(a[3:0]), .b(b[3:0]), .cin(1'b0), .sum(sum[3:0]), .cout(c4));
    cla_adder_4bit hi(.a(a[7:4]), .b(b[7:4]), .cin(c4),   .sum(sum[7:4]), .cout(cout));
endmodule
