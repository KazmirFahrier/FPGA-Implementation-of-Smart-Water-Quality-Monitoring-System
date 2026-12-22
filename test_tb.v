// Self-checking testbench for test.v (Smart Water Quality Monitoring System).
// Run:  iverilog -o tb test_tb.v test.v && vvp tb
//
// The design is combinational with 9 input bits, so all 512 input
// combinations can be checked. The expected values are worked out here from the
// written requirements, not copied from the case tables in test.v.
`timescale 1ns/1ps
module tb;
  reg  [3:0] mq7in, waterLevel;
  reg        tempin;
  wire [6:0] leds, leds2;
  wire       mqled, waterled, tempout;
  integer    i, errors, checks;

  test dut(.mq7in(mq7in), .waterLevel(waterLevel), .leds(leds), .leds2(leds2),
           .mqled(mqled), .waterled(waterled), .tempin(tempin), .tempout(tempout));

  // Which digits light each segment? One mask per segment, bit d = digit d.
  // Bit order of the result is {a,b,c,d,e,f,g} and 0 means "on" (active low).
  localparam [9:0] SEG_A = 10'b11_1110_1101,   // all except 1, 4
                   SEG_B = 10'b11_1001_1111,   // all except 5, 6
                   SEG_C = 10'b11_1111_1011,   // all except 2
                   SEG_D = 10'b11_0110_1101,   // 0 2 3 5 6 8 9
                   SEG_E = 10'b01_0100_0101,   // 0 2 6 8
                   SEG_F = 10'b11_0111_0001,   // 0 4 5 6 8 9
                   SEG_G = 10'b11_0111_1100;   // 2 3 4 5 6 8 9

  function [6:0] expect_seg(input [3:0] v);
    if (v > 9) expect_seg = 7'b1111110;        // codes 10 to 15 show a dash
    else       expect_seg = ~{SEG_A[v], SEG_B[v], SEG_C[v], SEG_D[v],
                              SEG_E[v], SEG_F[v], SEG_G[v]};
  endfunction

  task check(input ok, input [8*8:1] name);
    begin
      checks = checks + 1;
      if (ok !== 1'b1) begin
        errors = errors + 1;
        $display("FAIL %0s: water=%0d co=%0d temp=%b leds=%b leds2=%b mqled=%b waterled=%b tempout=%b",
                 name, waterLevel, mq7in, tempin, leds, leds2, mqled, waterled, tempout);
      end
    end
  endtask

  initial begin
    errors = 0; checks = 0;
    for (i = 0; i < 512; i = i + 1) begin
      {tempin, mq7in, waterLevel} = i[8:0];
      #10;
      check(leds     === expect_seg(waterLevel), "leds");
      check(leds2    === expect_seg(mq7in),      "leds2");
      check(waterled === (waterLevel >= 6),      "waterled");
      check(mqled    === (mq7in != 0),           "mqled");
      check(tempout  === tempin,                 "tempout");
    end
    $display("%0d checks, %0d errors: %0s", checks, errors, errors ? "FAIL" : "PASS");
    $finish;
  end
endmodule
