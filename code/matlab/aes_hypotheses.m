function [H, HW] = aes_hypotheses(SBOX)
% SBOX probabilities: H(k+1, v+1) = SBOX(v XOR k), HW its Hamming weight.
% Rows are the 256 key guesses, columns the 256 plaintext byte values.
% The reference code stores one row per trace; here a row represents one guess.
v = 0:255;                         % all possible values of a byte
H = zeros(256, 256, 'uint8');      % output table, unsigned 8-bit
for k = 0:255                      % one candidate key at a time
    H(k+1, :) = SBOX(bitxor(v, k) + 1);  % S-box output for every input in this row
end                                % end key loop
HW0 = sum(dec2bin(0:255) == '1', 2);  % count the ones in each binary byte
HW  = HW0(double(H) + 1);          % Hamming weight of every S-box output
end                                % end function
