module reservation_station (
    input  logic         clk,
    input  logic         reset,            // synchronous, active-high

    // allocation bundle from tomasulo_core
    input  logic         alloc_en,
    input  logic [3:0]   alloc_op,
    input  logic [31:0]  alloc_Vj,
    input  logic [31:0]  alloc_Vk,
    input  logic [3:0]   alloc_Qj,
    input  logic [3:0]   alloc_Qk,
    input  logic [4:0]   alloc_dest,

    // CDB
    input  logic         cdb_valid,
    input  logic [3:0]   cdb_tag,
    input  logic [31:0]  cdb_data,

    // outputs
    output logic [245:0] rs_entries,       // {entry2, entry1, entry0}
    output logic         has_free,
    output logic [3:0]   free_tag
);
    localparam logic [3:0] NONE = 4'd0;

    // One entry = 82 bits. First field is the MSB, so the layout is
    // {busy, op, Vj, Vk, Qj, Qk, dest}, same as before.
    typedef struct packed {
        logic        busy;
        logic [3:0]  op;
        logic [31:0] Vj;
        logic [31:0] Vk;
        logic [3:0]  Qj;
        logic [3:0]  Qk;
        logic [4:0]  dest;
    } rs_entry_t;

    rs_entry_t entry [3];                  // index 0..2 <-> tag 1..3

    localparam rs_entry_t EMPTY = '{busy: 1'b0, op: 4'd15, Vj: '0, Vk: '0,
                                    Qj: NONE, Qk: NONE, dest: '0};

    // ---------- free-entry select ----------
    always_comb begin
        has_free = !(entry[0].busy & entry[1].busy & entry[2].busy);

        if      (!entry[0].busy) free_tag = 4'd1;
        else if (!entry[1].busy) free_tag = 4'd2;
        else if (!entry[2].busy) free_tag = 4'd3;
        else                     free_tag = NONE;
    end

    // ---------- pack output ----------
    always_comb rs_entries = {entry[2], entry[1], entry[0]};

    // ---------- sequential update ----------
    always_ff @(posedge clk) begin
        if (reset) begin
            for (int i = 0; i < 3; i++)
                entry[i] <= EMPTY;
        end else begin
            // wake-up + release
            for (int i = 0; i < 3; i++) begin
                if (entry[i].busy) begin
                    if (cdb_valid && entry[i].Qj == cdb_tag && entry[i].Qj != NONE) begin
                        entry[i].Vj <= cdb_data;
                        entry[i].Qj <= NONE;
                    end
                    if (cdb_valid && entry[i].Qk == cdb_tag && entry[i].Qk != NONE) begin
                        entry[i].Vk <= cdb_data;
                        entry[i].Qk <= NONE;
                    end
                    if (cdb_valid && cdb_tag == 4'(i + 1))
                        entry[i].busy <= 1'b0;
                end
            end

            // allocate (last, so it wins any same-index conflict)
            if (alloc_en && has_free) begin
                entry[free_tag - 1] <= '{busy: 1'b1,
                                         op:   alloc_op,
                                         Vj:   alloc_Vj,
                                         Vk:   alloc_Vk,
                                         Qj:   alloc_Qj,
                                         Qk:   alloc_Qk,
                                         dest: alloc_dest};
            end
        end
    end
endmodule

