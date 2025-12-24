`timescale 1ns/1ps
module rc5_enc_16bit (
    input clock,           // Positive edge-triggered clock
    input reset,           // Asynchronous active low reset
    input enc_start,       // When HIGH, encryption begins
    input [15:0] p,        // Plaintext input
    output reg [15:0] c,   // Ciphertext output
    output reg enc_done    // When HIGH, indicates the stable ciphertext output
);

    // Internal signal declarations
    reg [2:0] state;
    reg [7:0] A, B;
    reg [7:0] S [0:5];  // S-box keys for 2 rounds (2*(r+1) = 2*(2+1) = 6 keys)
    reg [2:0] key_counter;
    reg [7:0] CA_seed;
    wire [7:0] CA_key;
    reg CA_reset;
    reg [7:0] temp_A, temp_B;
    reg [7:0] rotate_amount;
    
    // State definitions
    localparam IDLE         = 3'b000;
    localparam KEY_GEN      = 3'b001;
    localparam PRE_MIXING   = 3'b010;
    localparam ROUND1       = 3'b011;
    localparam ROUND2       = 3'b100;
    localparam DONE         = 3'b101;
    
    // Instantiate the Key generation module based on cellular automata
    CA_8bit ca_inst (
        .clock(clock),
        .reset(CA_reset),
        .CA_seed(CA_seed),
        .CA_out(CA_key)
    );
    
    // Left rotation function
    function [7:0] rotl;
        input [7:0] value;
        input [7:0] amount;
        reg [7:0] shift_amt;
        begin
            shift_amt = amount[2:0];  // Only use lower 3 bits for 8-bit rotation
            rotl = (value << shift_amt) | (value >> (8 - shift_amt));
        end
    endfunction
    
    // FSM to handle two rounds of encryption
    always @(posedge clock or negedge reset) begin
        if (!reset) begin
            state <= IDLE;
            enc_done <= 1'b0;
            c <= 16'h0000;
            key_counter <= 3'd0;
            CA_reset <= 1'b0;
            CA_seed <= 8'hFF;
            A <= 8'h00;
            B <= 8'h00;
            // Initialize S-box keys
            S[0] <= 8'h00;
            S[1] <= 8'h00;
            S[2] <= 8'h00;
            S[3] <= 8'h00;
            S[4] <= 8'h00;
            S[5] <= 8'h00;
        end else begin
            case (state)
                IDLE: begin
                    enc_done <= 1'b0;
                    if (enc_start) begin
                        // Split plaintext into A (MSB) and B (LSB)
                        A <= p[15:8];
                        B <= p[7:0];
                        // Start key generation
                        CA_reset <= 1'b1;
                        key_counter <= 3'd0;
                        state <= KEY_GEN;
                    end
                end
                
                KEY_GEN: begin
                    // Generate 6 keys for 2 rounds
                    if (key_counter < 3'd6) begin
                        S[key_counter] <= CA_key;
                        key_counter <= key_counter + 1;
                    end else begin
                        state <= PRE_MIXING;
                    end
                end
                
                PRE_MIXING: begin
                    // A = A + S[0]; B = B + S[1]
                    A <= A + S[0];
                    B <= B + S[1];
                    state <= ROUND1;
                end
                
                ROUND1: begin
                    // Round 1: i = 1
                    // A = ((A XOR B) <<< B) + S[2*i] = ((A XOR B) <<< B) + S[2]
                    temp_A = A ^ B;
                    temp_A = rotl(temp_A, B);
                    A <= temp_A + S[2];
                    
                    // B = ((B XOR A) <<< A) + S[2*i+1] = ((B XOR A) <<< A) + S[3]
                    temp_B = B ^ A;
                    temp_B = rotl(temp_B, A);
                    B <= temp_B + S[3];
                    
                    state <= ROUND2;
                end
                
                ROUND2: begin
                    // Round 2: i = 2
                    // A = ((A XOR B) <<< B) + S[2*i] = ((A XOR B) <<< B) + S[4]
                    temp_A = A ^ B;
                    temp_A = rotl(temp_A, B);
                    A <= temp_A + S[4];
                    
                    // B = ((B XOR A) <<< A) + S[2*i+1] = ((B XOR A) <<< A) + S[5]
                    temp_B = B ^ A;
                    temp_B = rotl(temp_B, A);
                    B <= temp_B + S[5];
                    
                    state <= DONE;
                end
                
                DONE: begin
                    // Concatenate A and B to form ciphertext
                    c <= {A, B};
                    enc_done <= 1'b1;
                    if (!enc_start) begin
                        state <= IDLE;
                    end
                end
                
                default: state <= IDLE;
            endcase
        end
    end

endmodule
