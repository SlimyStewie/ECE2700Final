`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/15/2026 10:53:51 AM
// Design Name: 
// Module Name: Top
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


module Top
(
    input wire clk,
    input wire [15:0] sw,
    input wire start_btn,
    input wire reset_btn,
    input wire kill_btn,
    output wire [15:0] led,
    output wire [6:0] seg,
    output wire [3:0] an,
    output wire dp
);

reg [2:0] state;
reg [2:0] life;
reg dead;
reg [7:0] score;

reg start_meta;
reg start_sync;
reg start_prev;

always @(posedge clk) begin
    if (gameReset) begin
        start_meta <= 0;
        start_sync <= 0;
        start_prev <= 0;
    end
    else begin
        start_meta <= start_btn;
        start_sync <= start_meta;
        start_prev <= start_sync;
    end
end

wire start_pulse = start_sync & ~start_prev;


// Random number generator
wire [3:0] randomNum;

Rand_Num rnd (
    .clk(clk),
    .reset(gameReset),
    .btn(1'b1),
    .num(randomNum)
);


// Decode random number
wire [15:0] initialPos;

FourSixteenDec decoder (
    .d(randomNum),
    .en(1'b1),
    .y(initialPos)
);

SevenSegDisplay display (
    .clk(clk),
    .reset(reset_btn),
    .value(score),
    .life(life),
    .seg(seg),
    .an(an),
    .dp(dp)
);



//clock divider
reg [24:0] moveCounter;
wire moveEnable;

assign moveEnable = (moveCounter == 15000000);

always @(posedge clk) begin
    if (gameReset) begin
        moveCounter <= 0;
    end
    else if (moveEnable) begin
        moveCounter <= 0;
    end
    else begin
        moveCounter <= moveCounter + 1;
    end
end


reg kill_meta;
reg kill_sync;
reg kill_prev;

always @(posedge clk) begin
    if (gameReset) begin
        kill_meta <= 0;
        kill_sync <= 0;
        kill_prev <= 0;
    end
    else begin
        kill_meta <= kill_btn;
        kill_sync <= kill_meta;
        kill_prev <= kill_sync;
    end
end

wire kill_pulse = kill_sync & ~kill_prev;
wire gameReset = reset_btn || dead;


// Position of light and target
reg [15:0] movingPos;
reg [15:0] killPos;




// el State machineo (ish)
localparam IDLE = 0;
localparam MOVE = 1;

always @(posedge clk) begin

    if (gameReset) begin
        state <= IDLE;
        score <= 8'd0;
        killPos <= 16'b0;
        movingPos <= 16'b0;
        life <= 3'd3;
        dead <=0;
    end

    else begin
        
       if ((sw != 16'b0) && ((sw & (sw - 1'b1)) == 16'b0)) 
        begin
        killPos <= sw;
        end
        
        
        case(state)

            IDLE: begin
                if(start_pulse) begin
                    movingPos <= initialPos;
                    state <= MOVE;
                end
            end

            MOVE: 
            begin

                if (kill_pulse) 
                begin
    
                    if (killPos == movingPos ||
                    (moveEnable && ({movingPos[14:0], movingPos[15]} == killPos))) 
                        begin
            
                        score <= score + 1'b1;
            
                        end
        
                    else if(movingPos != killPos)
                        begin
                
                            if (life > 0)
                            life <= life - 1'b1;

                            if (life == 1)
                                dead <= 1'b1;
                
                        end
        
                end

                if (moveEnable) 
                begin
                    movingPos <= {movingPos[14:0], movingPos[15]};
                end 

            end
           

            default: begin
                state <= IDLE;
            end

        endcase

    end
end
//assign led = killPos; bugfixing
assign led = movingPos;

endmodule














module Rand_Num (
    input  wire       clk,
    input  wire       reset,
    input  wire       btn,
    output reg  [3:0] num
);

    wire maximal = num[3] ^ num[0] ;

    always @(posedge clk) begin
        if (reset) begin
            num <= 4'b0001;
        end 
        else if(btn)
         begin
            num <= {num[2:0], maximal};
        end
    end

endmodule


module ThreeEightDec(
input wire [2:0] d, 
input en,
output reg [7:0] y
    );
    
always @* 
    begin
        
        if(en)
        begin
        y = 8'b0;
        y[d] = 1'b1;
        end
        else
        y = 8'b0;
    end
    
endmodule

module FourSixteenDec(
input wire [3:0] d, 
input wire en,
output wire [15:0] y
    );
// Lower 8 outputs (0-7)
    ThreeEightDec low (
        .d(d[2:0]),
        .en(en & ~d[3]),
        .y(y[7:0])
    );

    // Upper 8 outputs (8-15)
    ThreeEightDec up (
        .d(d[2:0]),
        .en(en & d[3]),
        .y(y[15:8])
    );

    
endmodule




module SevenSegDisplay (
    input wire clk,
    input wire reset,
    input wire [7:0] value,
    input wire [2:0] life,
    output reg [6:0] seg,
    output reg [3:0] an,
    output wire dp
);

    //  refresh counter
    reg [16:0] refreshCounter;

    always @(posedge clk) begin
        if (reset)
            refreshCounter <= 0;
        else
            refreshCounter <= refreshCounter + 1'b1;
    end

    wire [1:0] digitSelect = refreshCounter[16:15];

    // Convert binary to dec
    wire [3:0] ones;
    wire [3:0] tens;
    wire [3:0] hundreds;
    wire [3:0] thousands;

    assign ones      = value % 10;
    assign tens      = (value / 10) % 10;
    assign hundreds  = (value / 100) % 10;
    assign thousands = life;

    reg [3:0] currentDigit;

    always @(*) begin

        case(digitSelect)

            2'b00: begin
                an = 4'b1110;
                currentDigit = ones;
            end

            2'b01: begin
                an = 4'b1101;
                currentDigit = tens;
            end

            2'b10: begin
                an = 4'b1011;
                currentDigit = hundreds;
            end

            2'b11: begin
                an = 4'b0111;
                currentDigit = thousands;
            end

            default: begin
                an = 4'b1111;
                currentDigit = 0;
            end

        endcase

        // Active-low seven segment decoder
        case(currentDigit)

            4'd0: seg = 7'b1000000;
            4'd1: seg = 7'b1111001;
            4'd2: seg = 7'b0100100;
            4'd3: seg = 7'b0110000;
            4'd4: seg = 7'b0011001;
            4'd5: seg = 7'b0010010;
            4'd6: seg = 7'b0000010;
            4'd7: seg = 7'b1111000;
            4'd8: seg = 7'b0000000;
            4'd9: seg = 7'b0010000;

            default: seg = 7'b1111111;

        endcase

    end

    assign dp = 1'b1;

endmodule
