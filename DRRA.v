module DRRA(grant,req,packet_size,clk,rst);
input clk,rst;
input [3:0] req;
input [35:0] packet_size;
output reg [3:0] grant;
reg [8:0] deficit [0:3];
wire [8:0] pkt [0:3];
reg [1:0] idx;
reg need_QUANTUM;
wire [8:0] sum  = need_QUANTUM ? (deficit[idx] + 64)>= 511 ? 511 : (deficit[idx] + 64) : deficit[idx];
assign pkt[0] = packet_size[8:0];
assign pkt[1] = packet_size[17:9];
assign pkt[2] = packet_size[26:18];
assign pkt[3] = packet_size[35:27];
wire valid = req[idx] && pkt[idx]!=0;
always @ (posedge clk) begin
        if(rst) begin
                grant <= 4'b0;
                deficit[0] <= 9'b0;
                deficit[1] <= 9'b0;
                deficit[2] <= 9'b0;
                deficit[3] <= 9'b0;
                idx <= 2'b00;
                need_QUANTUM <= 1'b1;
        end else begin
                grant <= 4'b0;
                if(valid) begin
                        if(sum>=pkt[idx]) begin
                                grant <= 4'b0001 << idx;
                                deficit[idx] <= sum - pkt[idx];
                                need_QUANTUM <= 1'b0;
                        end else begin
                                deficit[idx] <= sum;
                                idx <= idx + 2'b01;
                                need_QUANTUM <=1'b1;
                        end
                end else begin
                        deficit[idx] <= 9'b0;
                        idx <= idx + 2'b01;
                        need_QUANTUM <= 1'b1;
                end
        end
end
endmodule