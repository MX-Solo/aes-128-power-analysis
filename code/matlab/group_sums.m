function [G, Q, C] = group_sums(tr, pt, b)
% Summarise the traces by the value of one plaintext byte.
% These bins are fixed; the final DPA groups depend on the key guess.
% G and Q are 256 x nSamp: sums of traces and sums of squared traces.
% C is 256 x 1: number of traces for each plaintext byte value.
% Compare with the reference loop (DPA.m):
%       for K = 0:255
%           group1 = zeros(1,segmentLength); group2 = zeros(1,segmentLength);
%           for L = 1:numberOfTraces
%               group1 = group1 + traces(L,:);          % bug: always added
%               if bitget(Hypothesis(L,K+1),1)==1, group1 = group1+traces(L,:); ...
%               else group2 = group2+traces(L,:); ...
%               end
%           end
%           groupFin(K+1,:) = abs(group1/nbTracesG1 - group2/nbTracesG2);
%       end
% Here every column of the membership matrix belongs to one trace and has
% exactly one 1, in the row of that trace's plaintext byte value.
nTraces = size(pt, 1);             % number of plaintext rows
v = pt(:, b);                      % the selected byte in every trace
oh = zeros(256, nTraces, 'single');  % one column per trace
oh(v.' + 1 + 256*(0:nTraces-1)) = 1;  % mark one row per column
G = double(oh * tr);               % sum of traces per byte value and sample
Q = double(oh * (tr.^2));          % sum of squares (not the square of the sum)
C = double(sum(oh, 2));            % number of traces per byte value
end                                % end function
