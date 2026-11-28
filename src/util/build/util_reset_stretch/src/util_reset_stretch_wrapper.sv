module util_reset_stretch_wrapper (
    input  logic clk,
    input  logic rst_in,
    output logic [3:0] rst_out
);
    localparam int HOLD_CYCLES [4] = '{1, 8, 19, 32};
    logic rst_sync;

    sync_areset #(
        .INPUT_ACTIVE_HIGH ( 1 )
    ) i_sync_areset (
        .rst_in,
        .clk_out ( clk ),
        .rst_out ( rst_sync )
    );

    for (genvar i = 0; i < 4; i++) begin : g_stretch
        util_reset_stretch #(
            .HOLD_CYCLES ( HOLD_CYCLES[i] )
        ) i_util_reset_stretch (
            .clk,
            .rst_in ( rst_sync ),
            .rst_out ( rst_out[i] )
        );
    end
endmodule : util_reset_stretch_wrapper
