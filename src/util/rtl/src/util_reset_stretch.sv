// Reset pulse stretcher
// - asserts asynchronously and releases synchronously
// - rst_in deassertion must already be synchronized to clk
// - holds for at least HOLD_CYCLES complete clock periods after rst_in releases
module util_reset_stretch #(
    parameter int HOLD_CYCLES = 8
) (
    input  logic clk,
    input  logic rst_in,
    output logic rst_out
);
    // Parameters
    localparam int COUNT_WID = (HOLD_CYCLES > 0) ? $clog2(HOLD_CYCLES + 1) : 1;
    typedef logic [COUNT_WID-1:0] count_t;

    initial std_pkg::param_check_gt(HOLD_CYCLES, 1, "HOLD_CYCLES");

    // Start in reset, including when the clock has not started.
    count_t remaining = count_t'(HOLD_CYCLES);
    logic __rst_out = 1'b1;
    assign rst_out = __rst_out;

    always_ff @(posedge clk or posedge rst_in) begin
        if (rst_in) begin
            remaining <= count_t'(HOLD_CYCLES);
            __rst_out <= 1'b1;
        end else begin
            if (remaining != '0) remaining <= remaining - 1'b1;
            // Retain reset through HOLD_CYCLES edges, then release on the next.
            __rst_out <= (remaining != '0);
        end
    end
endmodule : util_reset_stretch
