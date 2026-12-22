function [HD]= hamming_weight(X)
[m, n] = size(X);
HD = zeros(m,n);
for i = 1:m
    for j=1:n
        valBin = dec2bin(X(i,j));
        for k=1:length(valBin)
            HD(i,j) = HD(i,j) + (valBin(k) == '1');
        end
    end
end
% for i = 1:1230
%        
%     leakageModel(i) = mod(i+2,256);
% end