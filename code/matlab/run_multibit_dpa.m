function res = run_multibit_dpa(nbits, nTraces)
% Group traces by the two or three least significant bits of the S-box output.
% First input: number of bits. Second input: optional number of traces.
%   res = run_multibit_dpa(2)          % 2-bit DPA, 4 groups, full dataset
%   res = run_multibit_dpa(3)          % 3-bit DPA, 8 groups, full dataset
%   res = run_multibit_dpa(2, 32000)   % only the first 32000 traces
% Run from code/matlab:
%       cd code/matlab
%       res2 = run_multibit_dpa(2);
%       res3 = run_multibit_dpa(3);

here = fileparts(mfilename('fullpath'));  % folder of this file
addpath(here);                     % add it to the MATLAB path
P = pa_paths();                    % project paths
SBOX = aes_sbox();                 % AES substitution table
[tr, pt, n] = load_traces(P.data);  % traces, matching plaintexts and run count
if nargin >= 2 && ~isempty(nTraces) && nTraces < n  % fewer traces requested
    tr = tr(1:nTraces, :);         % keep the first rows, all samples
    pt = pt(1:nTraces, :);         % same rows of plaintexts
    n  = nTraces;                  % remaining run count
end                                % end if
nSamp = size(tr, 2);               % number of time samples per trace
[H, ~] = aes_hypotheses(SBOX);     % keep the S-box outputs

% Groups are numbered from zero. Two bits give 4 groups, three bits 8.
GRP = zeros(256, 256);             % group index for every guess and input value
for i = 1:nbits                    % read from the least significant bit
    GRP = GRP + double(bitget(H, i)) * 2^(i-1);  % add the bit at its place value
end                                % end group index
q = 2^nbits;                       % number of possible groups

solvedKey = zeros(1, 16);          % one slot for each key byte
peakDoM   = zeros(1, 16);          % peak DoM for each byte
t0 = tic;                          % start timing after preparation
for b = 1:16                       % attack each of the 16 byte positions
    [G, ~, C] = group_sums(tr, pt, b);  % sums and counts by plaintext byte value
    mn = []; mx = [];              % start with two empty arrays
    for g = 0:q-1                  % walk through the groups from zero
        M  = double(GRP == g);     % membership of the current group
        gm = (M * G) ./ max(M * C, 1);  % group mean, divisor at least one
        if g == 0                  % first group
            mn = gm; mx = gm;      % initialise the minimum and maximum
        else                       % later groups
            mn = min(mn, gm); mx = max(mx, gm);  % update both bounds
        end                        % end if
    end                            % end group loop
    dom = mx - mn;                 % largest mean minus smallest mean
    [pk, kk] = max(max(dom, [], 2));  % max over time, then over guesses
    solvedKey(b) = kk - 1;         % row index minus one is the byte value
    peakDoM(b)   = pk;             % store the peak itself
    % Print position, byte in hex and peak
    fprintf('DPA-%dbit byte %2d -> 0x%02X   DoM = %.6f\n', nbits, b, solvedKey(b), pk);
end                                % end byte loop
elapsed = toc(t0);                 % elapsed time in seconds

key_hex = hexkey(solvedKey);       % two hex digits per byte
% Print the recovered key, runtime and trace count
fprintf('DPA-%dbit KEY = %s   (%.1f s, %d traces)\n', nbits, key_hex, elapsed, n);

res.bits     = nbits;              % number of bits used for grouping
res.key      = solvedKey;          % numeric byte vector
res.key_hex  = key_hex;            % text form of the same vector
res.correct  = isequal(solvedKey, 1:16);  % does every byte match the known key?
res.peak     = peakDoM;            % per-byte peaks before rounding
res.runtime_s = round(elapsed, 1);  % runtime rounded to one decimal
res.n_traces = n;                  % number of runs used
res.n_samples = nSamp;             % samples per trace
write_json(fullfile(P.results, sprintf('dpa%d_result.json', nbits)), res);  % save
end                                % end function
