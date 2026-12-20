`timescale 1ns / 1ps
module tb_DRRA;
reg clk,rst;
reg [3:0] req;
reg [35:0] packet_size;
wire [3:0] grant;
DRRA dut(grant,req,packet_size,clk,rst);
initial begin
        clk = 1'b0;
        rst = 1'b0;
        req = 4'b0000;
        packet_size = 36'b0;
end
always #5 clk = ~clk;
initial begin
        $dumpfile("dump.vcd");
        $dumpvars(0,tb_DRRA);
        $monitor("time=%0t | clk=%b | rst=%b | req=%b | packet_size=%h | grant=%b",$time,clk,rst,req,packet_size,grant);
                rst = 1'b1; #10;
                rst = 1'b0; req = 4'b1111 ; packet_size = 36'hFFFFFFFFF ; #360 ; 
                req = 4'b0010 ; packet_size = 36'h000019000; #150; 
                req = 4'b0001 ; packet_size = 36'h000000014; #60;
                req = 4'b0011 ; packet_size = 36'h000019014; #160;
                req = 4'b0001 ; packet_size = 36'h000000000; #60;
                req = 4'b1000 ; packet_size = 36'h0a0000000; #50;
                rst = 1'b1; #10;
                rst = 1'b0; req = 4'b0000; packet_size = 36'h000000000; #50;
        $finish;
end
endmodule

// `timescale 1ns / 1ps
// module tb_fairness;
//     reg         clk = 1'b0;
//     reg         rst = 1'b1;
//     reg  [3:0]  req = 4'b0000;
//     reg  [35:0] packet_size = 36'b0;
//     wire [3:0]  grant;

//     integer bytesA, bytesB, grantsA, grantsB;

//     DRRA dut(grant, req, packet_size, clk, rst);

//     always #5 clk = ~clk;

//     // Count each 1-clock grant pulse once (sampled on negedge)
//     always @(negedge clk) begin
//         if (!rst) begin
//             if (grant[0]) begin bytesA = bytesA + 20;  grantsA = grantsA + 1; end
//             if (grant[1]) begin bytesB = bytesB + 200; grantsB = grantsB + 1; end
//         end
//     end

//     initial begin
//         bytesA = 0; bytesB = 0; grantsA = 0; grantsB = 0;

//         // A = 20 (bits [8:0]), B = 200 (bits [17:9]), C and D idle
//         req         = 4'b0011;
//         packet_size = 36'h000019014;

//         #20 rst = 1'b0;          // release reset
//         #32000;                  // about 3200 clocks, roughly 400 rounds

//         $display("---------------- FAIRNESS RESULT ----------------");
//         $display("A: packets = %0d, bytes = %0d", grantsA, bytesA);
//         $display("B: packets = %0d, bytes = %0d", grantsB, bytesB);
//         $display("difference (A - B) = %0d bytes", bytesA - bytesB);
//         $display("-------------------------------------------------");
//         $finish;
//     end
// endmodule