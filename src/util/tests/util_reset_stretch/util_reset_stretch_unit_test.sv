`include "svunit_defines.svh"

`undef SVUNIT_TIMEOUT
`define SVUNIT_TIMEOUT 100us

module util_reset_stretch_unit_test;
    timeunit 1ns;
    timeprecision 1ps;

    import svunit_pkg::svunit_testcase;
    string name = "util_reset_stretch_ut";
    svunit_testcase svunit_ut;

    // DUTs cover one cycle, power-of-two and non-power-of-two hold counts.
    localparam int CASES = 4;
    localparam int HOLD_CYCLES [CASES] = '{1, 2, 8, 19};
    logic clk;
    logic clock_enable = 1'b0;
    logic rst_in = 1'b0;
    wire dut_clk = clk && clock_enable;
    wire [CASES-1:0] rst_out;
    `SVUNIT_CLK_GEN(clk, 5ns);

    for (genvar i = 0; i < CASES; i++) begin : g_dut
        util_reset_stretch #(
            .HOLD_CYCLES ( HOLD_CYCLES[i] )
        ) DUT (
            .clk ( dut_clk ), .rst_in, .rst_out ( rst_out[i] )
        );
    end

    bit captured_startup = 0;
    logic [CASES-1:0] startup_samples [21];
    int remaining [CASES];

    function void build();
        svunit_ut = new(name);
    endfunction

    task setup();
        svunit_ut.setup();
        if (!captured_startup) begin
            #1ps;
            startup_samples[0] = rst_out;
            clock_enable = 1'b1;
            for (int cycle = 1; cycle <= 20; cycle++) begin
                @(posedge clk);
                #1ps;
                startup_samples[cycle] = rst_out;
            end
            captured_startup = 1;
        end
        @(negedge clk);
        clock_enable = 1'b1;
        rst_in = 1'b1;
        #1ps;
        foreach (remaining[i]) remaining[i] = HOLD_CYCLES[i];
    endtask

    task teardown();
        svunit_ut.teardown();
    endtask

    task automatic tick(input bit reset);
        @(posedge clk);
        #1ps;
        foreach (remaining[i]) begin
            if (reset) begin
                remaining[i] = HOLD_CYCLES[i];
                `FAIL_UNLESS_EQUAL(rst_out[i], 1'b1);
            end else if (remaining[i] != 0) begin
                remaining[i]--;
                `FAIL_UNLESS_EQUAL(rst_out[i], 1'b1);
            end else begin
                `FAIL_UNLESS_EQUAL(rst_out[i], 1'b0);
            end
        end
    endtask

    task automatic step(input bit reset);
        @(negedge clk);
        rst_in = reset;
        tick(reset);
    endtask

    `SVUNIT_TESTS_BEGIN

        `SVTEST(startup)
            for (int cycle = 0; cycle <= 20; cycle++) begin
                for (int i = 0; i < CASES; i++) begin
                    `FAIL_UNLESS_EQUAL(startup_samples[cycle][i], cycle <= HOLD_CYCLES[i]);
                end
            end
        `SVTEST_END

        `SVTEST(release_delay)
            repeat (24) step(0);
        `SVTEST_END

        `SVTEST(held_reset)
            repeat (32) step(1);
            repeat (24) step(0);
        `SVTEST_END

        `SVTEST(reassertion_restarts_hold)
            repeat (5) step(0);
            step(1);
            repeat (24) step(0);
        `SVTEST_END

        `SVTEST(short_pulse_with_clock_stopped)
            repeat (24) step(0);
            @(negedge clk);
            clock_enable = 1'b0;
            #1ns;
            rst_in = 1'b1;
            #1ps;
            `FAIL_UNLESS_EQUAL(rst_out, '1);
            #1ns;
            rst_in = 1'b0;
            foreach (remaining[i]) remaining[i] = HOLD_CYCLES[i];
            // A sub-cycle request must be captured without a clock edge.
            repeat (4) begin
                @(posedge clk);
                #1ps;
                `FAIL_UNLESS_EQUAL(rst_out, '1);
            end
            @(negedge clk);
            clock_enable = 1'b1;
            repeat (24) tick(0);
        `SVTEST_END

        `SVTEST(clock_stall_preserves_remaining_hold)
            step(0);
            @(negedge clk);
            clock_enable = 1'b0;
            repeat (8) begin
                @(posedge clk);
                #1ps;
                `FAIL_UNLESS_EQUAL(rst_out, '1);
            end
            @(negedge clk);
            clock_enable = 1'b1;
            repeat (24) tick(0);
        `SVTEST_END

        `SVTEST(randomized_requests)
            repeat (200) step($urandom_range(0, 7) == 0);
            repeat (24) step(0);
        `SVTEST_END

    `SVUNIT_TESTS_END
endmodule : util_reset_stretch_unit_test
