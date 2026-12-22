function [tr, pt, nTraces, nSamp] = load_traces(dataDir)
% Row i of the plaintext belongs to row i of the traces (same run).
% The reference DPA.m selects the time window:
%       offset = 100; segmentLength1 = 800;
%       load('traces.mat'); plaintext = load('inputs.mat').inputs;
%       traces = traces(:, offset:segmentLength1);      % window 100:800
% The reference CPA.m keeps every sample (1841 columns).
% Here all three attacks use the same 100:800 window.
S = load(fullfile(dataDir, 'traces.mat'));  % measured voltage traces
I = load(fullfile(dataDir, 'inputs.mat'));  % plaintexts
tr = single(S.traces(:, 100:800));  % 701 columns, single precision
pt = double(I.inputs);              % 16 bytes per run, double precision
[nTraces, nSamp] = size(tr);        % runs and samples after cropping
end                                 % end function
