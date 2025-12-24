`timescale 1ns/1ps
module CA_8bit (
    input clock,           // Clock input
    input reset,           // Asynchronous active LOW reset
    input [7:0] CA_seed,   // 8-bit CA seed
    output reg [7:0] CA_out // 8-bit CA output
);

    // Internal wire to hold next state
    wire [7:0] next_CA;
    
    // Apply rules: R90, R90, R150, R90, R150, R90, R150, R90
    // Bit 7 (MSB): R90 = x(i-1) XOR x(i+1) = 0 XOR CA_out[6]
    assign next_CA[7] = CA_out[6];
    
    // Bit 6: R90 = x(i-1) XOR x(i+1) = CA_out[7] XOR CA_out[5]
    assign next_CA[6] = CA_out[7] ^ CA_out[5];
    
    // Bit 5: R150 = x(i-1) XOR x(i) XOR x(i+1) = CA_out[6] XOR CA_out[5] XOR CA_out[4]
    assign next_CA[5] = CA_out[6] ^ CA_out[5] ^ CA_out[4];
    
    // Bit 4: R90 = x(i-1) XOR x(i+1) = CA_out[5] XOR CA_out[3]
    assign next_CA[4] = CA_out[5] ^ CA_out[3];
    
    // Bit 3: R150 = x(i-1) XOR x(i) XOR x(i+1) = CA_out[4] XOR CA_out[3] XOR CA_out[2]
    assign next_CA[3] = CA_out[4] ^ CA_out[3] ^ CA_out[2];
    
    // Bit 2: R90 = x(i-1) XOR x(i+1) = CA_out[3] XOR CA_out[1]
    assign next_CA[2] = CA_out[3] ^ CA_out[1];
    
    // Bit 1: R150 = x(i-1) XOR x(i) XOR x(i+1) = CA_out[2] XOR CA_out[1] XOR CA_out[0]
    assign next_CA[1] = CA_out[2] ^ CA_out[1] ^ CA_out[0];
    
    // Bit 0 (LSB): R90 = x(i-1) XOR x(i+1) = CA_out[1] XOR 0
    assign next_CA[0] = CA_out[1];
    
    // Sequential logic
    always @(posedge clock or negedge reset) begin
        if (!reset) begin
            CA_out <= 8'hFF;  // Initialize to 0xFF on reset
        end else begin
            CA_out <= next_CA;  // Update on rising clock edge
        end
    end

endmodule

