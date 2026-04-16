// =============================================================================
// tb_alu.v — ALU Testbench
// =============================================================================
//
// HOW TO RUN:
//   iverilog -o alu_test tb/tb_alu.v rtl/core/alu.v && vvp alu_test
//
// WHAT IT DOES:
//   Tests each ALU operation with known inputs and checks the output.
//   Prints PASSED or FAILED for each test.
//
// =============================================================================

`timescale 1ns/1ps

module tb_alu;

// Declare signals to connect to the ALU
reg  [31:0] operand_a;
reg  [31:0] operand_b;
reg  [3:0]  alu_op;
wire [31:0] result;
wire        zero;

// Instantiate the ALU
alu dut (
    .operand_a  (operand_a),
    .operand_b  (operand_b),
    .alu_op     (alu_op),
    .result     (result),
    .zero       (zero)
);

// Track number of passed/failed tests
integer passed = 0;
integer failed = 0;

// Helper task: check result and print pass/fail
task check;
    input [63:0] test_num;
    input [31:0] expected;
    input [255:0] test_name;
    begin
        #1; // small delay to let combinational logic settle
        if (result === expected) begin
            $display("Test %0d PASSED: %s | result = 0x%08h", test_num, test_name, result);
            passed = passed + 1;
        end else begin
            $display("Test %0d FAILED: %s | expected 0x%08h, got 0x%08h",
                     test_num, test_name, expected, result);
            failed = failed + 1;
        end
    end
endtask

initial begin
    $display("=== ALU Testbench ===");

    // Test 1: ADD
    operand_a = 32'd10; operand_b = 32'd5; alu_op = 4'b0000;
    check(1, 32'd15, "ADD 10+5=15");

    // Test 2: ADD with larger numbers
    operand_a = 32'hFFFF0000; operand_b = 32'h0000FFFF; alu_op = 4'b0000;
    check(2, 32'hFFFFFFFF, "ADD 0xFFFF0000 + 0x0000FFFF");

    // Test 3: SUB
    operand_a = 32'd10; operand_b = 32'd5; alu_op = 4'b0001;
    check(3, 32'd5, "SUB 10-5=5");

    // Test 4: SUB resulting in 0 (check zero flag too)
    operand_a = 32'd7; operand_b = 32'd7; alu_op = 4'b0001;
    check(4, 32'd0, "SUB 7-7=0");
    #1;
    if (zero === 1'b1)
        $display("Test 4b PASSED: zero flag set correctly");
    else
        $display("Test 4b FAILED: zero flag should be 1, got %b", zero);

    // Test 5: AND
    operand_a = 32'hFF00FF00; operand_b = 32'hFFFFFFFF; alu_op = 4'b0010;
    check(5, 32'hFF00FF00, "AND 0xFF00FF00 & 0xFFFFFFFF");

    // Test 6: AND masking
    operand_a = 32'hDEADBEEF; operand_b = 32'h0000FFFF; alu_op = 4'b0010;
    check(6, 32'h0000BEEF, "AND mask lower 16 bits");

    // Test 7: OR
    operand_a = 32'hFF000000; operand_b = 32'h00FF0000; alu_op = 4'b0011;
    check(7, 32'hFFFF0000, "OR 0xFF000000 | 0x00FF0000");

    // Test 8: XOR
    operand_a = 32'hFFFFFFFF; operand_b = 32'hFFFFFFFF; alu_op = 4'b0100;
    check(8, 32'h00000000, "XOR same values = 0");

    // Test 9: SLT (signed less than) — true case
    operand_a = 32'hFFFFFFFF; // -1 in signed
    operand_b = 32'h00000001; // 1 in signed
    alu_op = 4'b0101;
    check(9, 32'd1, "SLT: -1 < 1 = 1");

    // Test 10: SLT — false case
    operand_a = 32'h00000005;
    operand_b = 32'h00000003;
    alu_op = 4'b0101;
    check(10, 32'd0, "SLT: 5 < 3 = 0");

    // Test 11: SLTU (unsigned) — 0xFFFFFFFF is large when unsigned
    operand_a = 32'h00000001;
    operand_b = 32'hFFFFFFFF;
    alu_op = 4'b0110;
    check(11, 32'd1, "SLTU: 1 < 0xFFFFFFFF (unsigned) = 1");

    // Test 12: SLL (shift left)
    operand_a = 32'h00000001; operand_b = 32'h00000004; alu_op = 4'b0111;
    check(12, 32'h00000010, "SLL: 1 << 4 = 16");

    // Test 13: SRL (shift right logical)
    operand_a = 32'h80000000; operand_b = 32'h00000001; alu_op = 4'b1000;
    check(13, 32'h40000000, "SRL: 0x80000000 >> 1 = 0x40000000 (no sign extend)");

    // Test 14: SRA (shift right arithmetic — sign extends)
    operand_a = 32'h80000000; operand_b = 32'h00000001; alu_op = 4'b1001;
    check(14, 32'hC0000000, "SRA: 0x80000000 >>> 1 = 0xC0000000 (sign extended)");

    // Test 15: PASS through
    operand_a = 32'hDEADBEEF; operand_b = 32'hCAFEBABE; alu_op = 4'b1010;
    check(15, 32'hCAFEBABE, "PASS: output = operand_b");

    // Summary
    $display("\n=== Results: %0d/%0d tests passed ===", passed, passed+failed);
    if (failed == 0)
        $display("All tests passed! ALU is working correctly.");
    else
        $display("%0d test(s) failed. Check your ALU implementation.", failed);

    $finish;
end

endmodule
