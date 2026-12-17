module tb_meta_circular_adder4;
    logic [3:0] a, b;
    logic cin;
    logic [3:0] sum;
    logic cout;
    logic [4:0] expected;
    integer ai, bi, ci;

    adder4_core dut(.a(a), .b(b), .cin(cin), .sum(sum), .cout(cout));

    initial begin
        for (ai = 0; ai < 16; ai++) begin
            for (bi = 0; bi < 16; bi++) begin
                for (ci = 0; ci < 2; ci++) begin
                    a = ai[3:0];
                    b = bi[3:0];
                    cin = ci[0];
                    #1;
                    expected = ai + bi + ci;
                    assert ({cout, sum} === expected)
                        else $fatal(1,
                          "core mismatch a=%0d b=%0d cin=%0d got=%0d expected=%0d",
                          ai, bi, ci, {cout,sum}, expected);
                end
            end
        end
        $display("PASS: all 512 canonical 4-bit additions verified");
        $finish;
    end
endmodule

module tb_meta_circular_adapter;
    logic [3:0] ea, eb;
    logic cin;
    logic [3:0] es;
    logic cout;
    logic [3:0] a, b, decoded_sum;
    logic [4:0] expected;
    integer ai, bi, ci;

    meta_circular_adder4_adapter dut(
        .encoded_a(ea), .encoded_b(eb), .cin(cin),
        .encoded_sum(es), .cout(cout));

    function automatic logic [3:0] rev4(input logic [3:0] x);
        rev4 = {x[0], x[1], x[2], x[3]};
    endfunction

    initial begin
        for (ai = 0; ai < 16; ai++) begin
            for (bi = 0; bi < 16; bi++) begin
                for (ci = 0; ci < 2; ci++) begin
                    // Encode canonical words by the involution.
                    ea = rev4(ai[3:0]);
                    eb = rev4(bi[3:0]);
                    cin = ci[0];
                    #1;
                    decoded_sum = rev4(es);
                    expected = ai + bi + ci;
                    assert ({cout, decoded_sum} === expected)
                        else $fatal(1,
                          "adapter mismatch a=%0d b=%0d cin=%0d got=%0d expected=%0d",
                          ai, bi, ci, {cout,decoded_sum}, expected);
                end
            end
        end
        $display("PASS: all 512 adapted additions satisfy the commuting diagram");
        $finish;
    end
endmodule
