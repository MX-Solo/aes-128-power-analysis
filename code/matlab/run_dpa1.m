function res = run_dpa1(nTraces)
% Single-bit DPA: difference of group means based on the LSB of the S-box output.
%   res = run_dpa1()        uses all traces of data100 (108000 traces)
%   res = run_dpa1(54000)   uses only the first 54000 traces
% The reference DPA.m has two limits (see the comments below):
%       for BYTE = 1:1                      % only byte 1
%           for K = 0:255                   % loop over 256 guesses
%               ...
%               for L = 1:numberOfTraces    % loop over 108000 traces
%                   group1 = group1 + traces(L,:);   % bug: always added
%                   if bitget(Hypothesis(L,K+1),1) == 1
%                       group1 = group1 + traces(L,:);  % added a second time
%                   else
%                       group2 = group2 + traces(L,:);
%                   end
%               end
%               groupFin(K+1,:) = abs(group1/nbTracesG1 - group2/nbTracesG2);
%           end
%       end
% The reference checks only byte 1 and adds every trace to group1 before the
% if; traces with a one bit are added to group1 twice. Here the sums are kept
% separate, so the results are not guaranteed to match the reference run.
% Run from code/matlab:
%       cd code/matlab
%       res = run_dpa1();

% Shared loading of traces and inputs
here = fileparts(mfilename('fullpath'));  % folder of this file
addpath(here);                     % add it to the MATLAB path
P = pa_paths();                    % project paths
SBOX = aes_sbox();                 % AES substitution table
[tr, pt, n] = load_traces(P.data);  % traces, matching plaintexts and run count
if nargin >= 1 && ~isempty(nTraces) && nTraces < n  % fewer traces requested
    tr = tr(1:nTraces, :);         % keep the first rows, all samples
    pt = pt(1:nTraces, :);         % same rows of plaintexts
    n  = nTraces;                  % remaining run count
end                                % end if
nSamp = size(tr, 2);               % number of time samples per trace
% 256 x 256 table: rows are key guesses, columns plaintext byte values.
[H, ~] = aes_hypotheses(SBOX);     % S-box outputs only, no Hamming weights
LSB = double(bitget(H, 1));        % least significant bit of every output

solvedKey = zeros(1, 16);          % one slot for each key byte
peakDoM   = zeros(1, 16);          % peak DoM for each byte
t0 = tic;                          % start timing after preparation
for b = 1:16                       % attack each of the 16 byte positions
    % The initial bins depend on the plaintext; the final groups depend on the guess.
    [G, ~, C] = group_sums(tr, pt, b);  % sums and counts for each byte value
    M1 = LSB;                      % select odd S-box outputs
    M0 = 1 - LSB;                  % select even S-box outputs
    n1 = max(M1 * C, 1);           % size of group 1, at least 1 for the divisor
    n0 = max(M0 * C, 1);           % size of group 0, at least 1 for the divisor
    % For every guess, compare the two means at the same time sample.
    dom = abs((M1 * G) ./ n1 - (M0 * G) ./ n0);  % absolute difference of the means
    [pk, kk] = max(max(dom, [], 2));  % max over time, then over guesses
    solvedKey(b) = kk - 1;         % row index minus one is the byte value
    peakDoM(b)   = pk;             % store the peak itself
    % Print position, byte in hex and peak
    fprintf('DPA-1bit byte %2d -> 0x%02X   peak DoM = %.6f\n', b, solvedKey(b), pk);
end                                % end byte loop
elapsed = toc(t0);                 % elapsed time in seconds

key_hex = hexkey(solvedKey);       % two hex digits per byte
% Print the recovered key, runtime and trace count
fprintf('DPA-1bit KEY = %s   (%.1f s, %d traces)\n', key_hex, elapsed, n);

res.key      = solvedKey;          % numeric byte vector
res.key_hex  = key_hex;            % text form of the same vector
res.correct  = isequal(solvedKey, 1:16);  % does every byte match the known key?
res.peak     = peakDoM;            % per-byte peaks before rounding
res.runtime_s = round(elapsed, 1);  % runtime rounded to one decimal
res.n_traces = n;                  % number of runs used
res.n_samples = nSamp;             % samples per trace
write_json(fullfile(P.results, 'dpa1_result.json'), res);  % save the result
end                                % end function
