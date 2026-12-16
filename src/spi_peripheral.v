`default_nettype none

module spi_peripheral (
    input  wire       clk,
    input  wire       rst_n,
    input  wire       SCLK,
    input  wire       COPI,
    input  wire       nCS,
    output reg  [7:0] en_reg_out_7_0,
    output reg  [7:0] en_reg_out_15_8,
    output reg  [7:0] en_reg_pwm_7_0,
    output reg  [7:0] en_reg_pwm_15_8,
    output reg  [7:0] pwm_duty_cycle
);


//2FF synchronizer for all signals, third is used as a edge detector for SCLK and nCS

reg copi_sync1, 
    copi_sync2;
reg sclk_sync1, 
    sclk_sync2, 
    sclk_sync3;
reg ncs_sync1,  
    ncs_sync2,  
    ncs_sync3;

wire edge_detect_nCS;
wire edge_detect_sclk;


always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        copi_sync1 <= 1'b0;
        copi_sync2 <= 1'b0;

        sclk_sync1 <= 1'b0;
        sclk_sync2 <= 1'b0;
        sclk_sync3 <= 1'b0;

        ncs_sync1  <= 1'b1;
        ncs_sync2  <= 1'b1;
        ncs_sync3  <= 1'b1;
    end else begin
        copi_sync1 <= COPI;
        copi_sync2 <= copi_sync1;

        sclk_sync1 <= SCLK;
        sclk_sync2 <= sclk_sync1;
        sclk_sync3 <= sclk_sync2;

        ncs_sync1  <= nCS;
        ncs_sync2  <= ncs_sync1;
        ncs_sync3  <= ncs_sync2;
    end
end

//Only detects on the falling edge, as only detects 1 when it goes from 1 to 0, which is the rising edge of the signal.

assign edge_detect_nCS  = ncs_sync2  && !ncs_sync3; 
assign edge_detect_sclk = sclk_sync2 && !sclk_sync3;

//Registers for SPI data, bi counting 


reg [15:0] spi_data_reg;
reg [4:0] bit_count;


always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        spi_data_reg <= 16'd0;
        bit_count <= 5'd0; 
    end else if (ncs_sync2 == 1'b0) begin  
        if (edge_detect_sclk) begin 
 //truncate bits and push in COPi (Register)
        spi_data_reg <= {spi_data_reg[14:0], copi_sync2 };  
        bit_count <= bit_count + 5'd1;

        end
    end else if (ncs_sync2 == 1'b1) begin 
        bit_count <= 5'd0;
        spi_data_reg <= 16'd0;
    end

end 
 
//This block and the above are seprate for readaiblity but run same time (parralel) 

localparam[6:0] max_address = 7'b0000100;


always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
    en_reg_out_7_0 <= 8'd0;
    en_reg_out_15_8 <= 8'd0;
    en_reg_pwm_7_0 <= 8'd0;
    en_reg_pwm_15_8 <= 8'd0;
    pwm_duty_cycle <= 8'd0;   
end else if (edge_detect_nCS) begin  
                                        //Check data R/W
           if (bit_count == 5'd16 && spi_data_reg[14:8] <= max_address && spi_data_reg[15] == 1'b1) begin
                case (spi_data_reg[14:8]) 
                    
                7'h00: en_reg_out_7_0  <= spi_data_reg[7:0];
                7'h01: en_reg_out_15_8 <= spi_data_reg[7:0];
                7'h02: en_reg_pwm_7_0  <= spi_data_reg[7:0];
                7'h03: en_reg_pwm_15_8 <= spi_data_reg[7:0];
                7'h04: pwm_duty_cycle  <= spi_data_reg[7:0];


                    default: ; 
                endcase 
           

           

        end 

    end 

end




 






 

endmodule