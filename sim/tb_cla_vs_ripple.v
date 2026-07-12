module tb_cla_vs_ripple;
    reg  [3:0] a, b;
    reg  cin;
    wire [3:0] sum_cla, sum_ripple;
    wire cout_cla, cout_ripple;

    cla_adder_4bit    u_cla(.a(a), .b(b), .cin(cin), .sum(sum_cla), .cout(cout_cla));
    ripple_adder #(4) u_rip(.a(a), .b(b), .cin(cin), .sum(sum_ripple), .cout(cout_ripple));

    integer i;
    initial begin
        for (i = 0; i < 50; i = i + 1) begin
            a = $random; b = $random; cin = $random;
            #10;
            if (sum_cla !== sum_ripple || cout_cla !== cout_ripple)
                $display("MISMATCH: a=%d b=%d cin=%d | CLA sum=%d cout=%d  RIPPLE sum=%d cout=%d",
                          a, b, cin, sum_cla, cout_cla, sum_ripple, cout_ripple);
            else
                $display("MATCH: a=%d b=%d cin=%d -> sum=%d cout=%d", a, b, cin, sum_cla, cout_cla);
        end
        $display("Comparison test complete.");
        $finish;
    end
endmodule
