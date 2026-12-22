function res = run_cpa(nTraces)
% Correlation Power Analysis using the Hamming-weight leakage model.
%   res = run_cpa()        uses all traces of data100 (108000 traces)
%   res = run_cpa(16000)   uses only the first 16000 traces
% Run from code/matlab:
%       cd code/matlab
%       res = run_cpa();          % full dataset
%       fprintf('%s\n', res.key_hex);
% The reference CPA.m only handles the last byte and a few dataset sizes:
%       end_step = 9000; st_step = 3000; len_step = 3000;
%       for t_len = st_step:len_step:end_step        % only 3000, 6000, 9000 traces
%           trace_unq = single(traces);              % all 1841 columns, no window
%           trace_unq = trace_unq(1:t_len,:);
%           for sbox_number = 16:1:16                % only byte 16
%               H_all = load(sprintf('H_all%d.mat', sbox_number));  % prebuilt file
%               H_all = H_all.H_all(1:t_len,:);
%               p = abs(corr(H_all, trace_unq));     % built-in corr
%               max_peaks(sbox_number,:) = max(p,[],2)';
%               [~, numberKey] = max(max_peaks(sbox_number,:));
%               solvedKey(1, sbox_number) = numberKey - 1;
%           end
%       end
% Here every one of the 16 bytes is attacked on the full dataset by default.
% The model comes from the S-box table and the correlation is computed from
% group means, so no prebuilt hypothesis files are needed.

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
% Each row is a key guess and each column a plaintext byte value.
[H, HW] = aes_hypotheses(SBOX);    % S-box outputs and their Hamming weights

solvedKey = zeros(1, 16);          % one slot for each key byte
peakCorr  = zeros(1, 16);          % peak correlation for each byte
t0 = tic;                          % start timing after preparation
for b = 1:16                       % attack each of the 16 byte positions
    % Bins with the same plaintext byte value at position b.
    [G, Q, C] = group_sums(tr, pt, b);  % sums, sums of squares and counts
    N   = sum(C);                  % total runs for this position
    % One mean and one variance per key guess.
    Em1 = (HW * C) / N;            % mean Hamming weight per guess
    Em2 = ((HW.^2) * C) / N;       % mean squared weight per guess
    Vm  = max(Em2 - Em1.^2, 1e-12);  % weight variance, floored for the divisor
    % For each time column, the mean and variance over runs.
    Et1 = sum(G, 1) / N;           % mean voltage at each sample
    Et2 = sum(Q, 1) / N;           % mean squared voltage at each sample
    Vt  = max(Et2 - Et1.^2, 1e-12);  % voltage variance, floored for the divisor
    % Numerator is the covariance, denominator the product of deviations.
    Emt = (HW * G) / N;            % mean of weight times voltage
    r   = (Emt - Em1 .* Et1) ./ sqrt(Vm .* Vt);  % Pearson r per guess and sample
    [pk, kk] = max(max(abs(r), [], 2));  % max over time, then over guesses
    solvedKey(b) = kk - 1;         % row index minus one is the byte value
    peakCorr(b)  = pk;             % store the peak itself
    % Print position, byte in hex and peak
    fprintf('CPA byte %2d -> 0x%02X   |r|max = %.4f\n', b, solvedKey(b), pk);
end                                % end byte loop
elapsed = toc(t0);                 % elapsed time in seconds

key_hex = hexkey(solvedKey);       % two hex digits per byte
% Print the recovered key, runtime and trace count
fprintf('CPA KEY = %s   (%.1f s, %d traces)\n', key_hex, elapsed, n);

res.key      = solvedKey;          % numeric byte vector
res.key_hex  = key_hex;            % text form of the same vector
res.correct  = isequal(solvedKey, 1:16);  % does every byte match the known key?
res.peak     = peakCorr;           % per-byte peaks before rounding
res.runtime_s = round(elapsed, 1);  % runtime rounded to one decimal
res.n_traces = n;                  % number of runs used
res.n_samples = nSamp;             % samples per trace
write_json(fullfile(P.results, 'cpa_result.json'), res);  % save the result
end                                % end function
