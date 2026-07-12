module mult_fsm(
    input  clk, reset,
    input  start,
    input  [3:0] a, b,
    output reg [7:0] product,
    output reg done,
    output reg busy
);
    reg [7:0] multiplicand;
    reg [3:0] multiplier;
    reg [1:0] count;

    wire [7:0] add_result;
    wire       add_cout;

    adder8_from_cla u_add(.a(product), .b(multiplicand), .sum(add_result), .cout(add_cout));

    localparam IDLE  = 3'b000;
    localparam ADD   = 3'b001;
    localparam SHIFT = 3'b010;
    localparam DONE  = 3'b011;

    reg [2:0] state;

    always @(posedge clk) begin
        if (reset) begin
            state    <= IDLE;
            done     <= 1'b0;
            busy     <= 1'b0;
            product  <= 8'b0;
        end else begin
            case (state)
                IDLE: begin
                    done <= 1'b0;
                    if (start) begin
                        busy         <= 1'b1;
                        multiplicand <= {4'b0000, b};
                        multiplier   <= a;
                        product      <= 8'b0;
                        count        <= 2'd0;
                        state        <= ADD;
                    end
                end

                // Add multiplicand into product ONLY if current LSB of multiplier is 1
                ADD: begin
                    if (multiplier[0])
                        product <= add_result;
                    state <= SHIFT;
                end

                // Shift multiplicand left, multiplier right -- classic shift-and-add step
                SHIFT: begin
                    multiplicand <= multiplicand << 1;
                    multiplier   <= multiplier   >> 1;
                    if (count == 2'd3)
                        state <= DONE;
                    else begin
                        count <= count + 1'b1;
                        state <= ADD;
                    end
                end

                DONE: begin
                    done  <= 1'b1;
                    busy  <= 1'b0;
                    state <= IDLE;
                end

                default: state <= IDLE;
            endcase
        end
    end
endmodule
