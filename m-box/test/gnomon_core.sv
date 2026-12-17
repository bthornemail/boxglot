module gnomon_core (
    input  logic        clk,
    input  logic        rst,
    output logic [15:0] state,
    output logic [15:0] sid
);
    // Pure wire permutations (zero logic gates)
    logic [15:0] rotl1, rotl3, rotr2;
    assign rotl1 = {state[14:0], state[15]};
    assign rotl3 = {state[12:0], state[15:13]};
    assign rotr2 = {state[1:0],  state[15:2]};

    // Combinational next-state kernel K(p, 0x1D)
    assign sid = rotl1 ^ rotl3 ^ rotr2 ^ 16'h001D;

    // 16-bit state register
    always_ff @(posedge clk) begin
        if (rst)
            state <= 16'h4242;
        else
            state <= sid;
    end
endmodule
