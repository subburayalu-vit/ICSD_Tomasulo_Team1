module functional_unit #(            // # is used in case we need to paramaterize it but it can be changed if required...
    parameter [3:0] FU_TAG = 4'd1
)(
    input         clk,              // unused, kept for interface uniformity
    input         reset,
    input  [81:0] rs_entry,

    output        out_valid,
    output [3:0]  out_tag,
    output reg [31:0] out_data,
    output [4:0]  out_dest
);
    // unpack {busy, op, Vj, Vk, Qj, Qk, dest}
    wire        busy = rs_entry[81];
    wire [3:0]  op   = rs_entry[80:77];
    wire [31:0] a    = rs_entry[76:45];   // Vj
    wire [31:0] b    = rs_entry[44:13];   // Vk
    wire [3:0]  qj   = rs_entry[12:9];
    wire [3:0]  qk   = rs_entry[8:5];
    wire [4:0]  dest = rs_entry[4:0];

    wire [4:0] sh = b[4:0];

    localparam [3:0] ADD=0, SUB=1, SLL=2, SLT=3, SLTU=4,
                     XOR_=5, SRL=6, SRA=7, OR_=8, AND_=9, NOP=15;

    always @(*) begin
        case (op)
            ADD:   out_data = a + b;
            SUB:   out_data = a - b;
            SLL:   out_data = a << sh;
            SLT:   out_data = ($signed(a) < $signed(b)) ? 32'd1 : 32'd0;
            SLTU:  out_data = (a < b) ? 32'd1 : 32'd0;
            XOR_:  out_data = a ^ b;
            SRL:   out_data = a >> sh;
            SRA:   out_data = $signed(a) >>> sh;
            OR_:   out_data = a | b;
            AND_:  out_data = a & b;
            default: out_data = 32'd0;   // NOP
        endcase
    end

    assign out_valid = busy && (qj == 4'd0) && (qk == 4'd0) && (op != NOP);
    assign out_tag   = FU_TAG;
    assign out_dest  = dest;
endmodule
