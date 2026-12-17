// Synthesizable 4-bit ripple-carry adder plus reversible coordinate adapter.
// “Holomorphic” here means a bijective representation adapter whose
// encode/decode boundary commutes with the canonical adder. It does not mean
// complex-analytic differentiation.

module full_adder (
    input  logic a,
    input  logic b,
    input  logic cin,
    output logic sum,
    output logic cout
);
    assign sum  = a ^ b ^ cin;
    assign cout = (a & b) | (a & cin) | (b & cin);
endmodule

module adder4_core (
    input  logic [3:0] a,
    input  logic [3:0] b,
    input  logic       cin,
    output logic [3:0] sum,
    output logic       cout
);
    logic c1, c2, c3;

    full_adder fa0(.a(a[0]), .b(b[0]), .cin(cin), .sum(sum[0]), .cout(c1));
    full_adder fa1(.a(a[1]), .b(b[1]), .cin(c1),  .sum(sum[1]), .cout(c2));
    full_adder fa2(.a(a[2]), .b(b[2]), .cin(c2),  .sum(sum[2]), .cout(c3));
    full_adder fa3(.a(a[3]), .b(b[3]), .cin(c3),  .sum(sum[3]), .cout(cout));
endmodule

module holomorphic_word4_adapter (
    input  logic [3:0] encoded,
    output logic [3:0] decoded
);
    // Concrete involution: reverse nibble coordinates.
    assign decoded = {encoded[0], encoded[1], encoded[2], encoded[3]};
endmodule

module meta_circular_adder4_adapter (
    input  logic [3:0] encoded_a,
    input  logic [3:0] encoded_b,
    input  logic       cin,
    output logic [3:0] encoded_sum,
    output logic       cout
);
    logic [3:0] a, b, canonical_sum;

    holomorphic_word4_adapter decode_a(.encoded(encoded_a), .decoded(a));
    holomorphic_word4_adapter decode_b(.encoded(encoded_b), .decoded(b));

    // The implementation calls the same canonical adder named by the model.
    adder4_core core(.a(a), .b(b), .cin(cin),
                     .sum(canonical_sum), .cout(cout));

    // Because reversal is involutive, the same adapter encodes the result.
    holomorphic_word4_adapter encode_sum(
        .encoded(canonical_sum), .decoded(encoded_sum));
endmodule
