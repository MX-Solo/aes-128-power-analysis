function res = run_ge(prefixes)
% Compare the four attacks on growing prefixes of the dataset.
% A rank of one for a byte means that byte was recovered correctly; a full
% key needs rank one on all 16 bytes.
%
%   res = run_ge()   evaluates the attacks on growing prefixes of the
%                    dataset: 1000, 2000, 4000, 8000, 16000, 32000, 64000
%                    and all 108000 traces.

% Paths and data
here = fileparts(mfilename('fullpath'));  % folder of this function
addpath(here);                     % add the helper functions to the path
P = pa_paths();
SBOX = aes_sbox();
[tr, pt, n] = load_traces(P.data);
nSamp = size(tr, 2);
[H, HW] = aes_hypotheses(SBOX);
GRP2 = double(bitget(H,1)) + 2*double(bitget(H,2));  % two low bits -> 4 groups
GRP3 = GRP2 + 4*double(bitget(H,3));                 % three low bits -> 8 groups

if nargin < 1 || isempty(prefixes)
    prefixes = [1000 2000 4000 8000 16000 32000 64000 108000];
end
prefixes = prefixes(prefixes <= n);  % drop sizes larger than the run count
nP = numel(prefixes);              % number of remaining sizes

% The known key bytes are 1..16; table rows are one higher.
TRUEKEY = 2:17;                    % row index of each known key byte

GE = struct('CPA',  zeros(16, nP), 'DPA1', zeros(16, nP), ...
            'DPA2', zeros(16, nP), 'DPA3', zeros(16, nP));

t0 = tic;
for b = 1:16
    v  = pt(:, b);
    Gr = zeros(256, nSamp, 'single');  % accumulated sums up to this step
    Qr = zeros(256, nSamp, 'single');  % accumulated sums of squares
    Cr = zeros(256, 1);            % number of rows for each input value
    done = 1;                      % first row not yet accumulated

    for pi = 1:nP
        nAdd = prefixes(pi);
        blk = done:nAdd;           % rows added since the previous step
        if ~isempty(blk)
            oh = zeros(256, numel(blk), 'single');
            oh(v(blk).' + 1 + 256*(0:numel(blk)-1)) = 1;
            Gr = Gr + oh * tr(blk, :);
            Qr = Qr + oh * (tr(blk, :).^2);
            Cr = Cr + double(sum(oh, 2));
        end
        done = nAdd + 1;

        G = double(Gr); Q = double(Qr); C = Cr;
        N = sum(C);
        if N == 0, continue; end

        % Correlation between Hamming weight and voltage
        Em1 = (HW * C) / N;        % mean weight per guess
        Em2 = ((HW.^2) * C) / N;   % mean squared weight
        Vm  = max(Em2 - Em1.^2, 1e-12);  % weight variance, floored
        Emt = (HW * G) / N;        % mean of weight times voltage
        Et1 = sum(G, 1) / N;       % mean voltage at each sample
        Et2 = sum(Q, 1) / N;       % mean squared voltage at each sample
        Vt  = max(Et2 - Et1.^2, 1e-12);  % voltage variance, floored
        r   = (Emt - Em1 .* Et1) ./ sqrt(Vm .* Vt);  % Pearson r per guess and sample
        GE.CPA(b, pi) = rank_of(r, TRUEKEY(b));  % rank of the true key at this position

        % Two groups by the least significant bit
        M  = double(bitget(H, 1));
        d  = abs((M * G) ./ max(M * C, 1) - ((1 - M) * G) ./ max((1 - M) * C, 1));
        GE.DPA1(b, pi) = rank_of(d, TRUEKEY(b));

        % 2-bit grouping
        GE.DPA2(b, pi) = rank_of(groups_dom(GRP2, 4, G, C), TRUEKEY(b));

        % 3-bit grouping
        GE.DPA3(b, pi) = rank_of(groups_dom(GRP3, 8, G, C), TRUEKEY(b));
    end
    fprintf('byte %2d/16 done  (%.0f s)\n', b, toc(t0));
end

res.prefixes = prefixes;
res.engine   = version;
for m = {'CPA', 'DPA1', 'DPA2', 'DPA3'}
    name = m{1};
    ge = GE.(name);
    s.mean   = round(mean(ge, 1), 2);  % mean rank over the 16 bytes
    s.median = median(ge, 1);      % median rank
    s.solved = sum(ge == 1, 1);    % number of bytes ranked first
    s.ge     = ge;                 % rank of every single byte
    res.(name) = s;
end
write_json(fullfile(P.results, 'ge_results.json'), res);  % save the comparison

fprintf('\nMean guessing entropy (rank of correct key, 1 = recovered)\n');
fprintf('%8s %8s %8s %8s %8s\n', 'traces', 'CPA', 'DPA2', 'DPA3', 'DPA1');
for pi = 1:nP
    fprintf('%8d %8.1f %8.1f %8.1f %8.1f\n', prefixes(pi), ...
        res.CPA.mean(pi), res.DPA2.mean(pi), res.DPA3.mean(pi), res.DPA1.mean(pi));
end
fprintf('\nBytes recovered (of 16)\n');
for pi = 1:nP
    fprintf('%8d %8d %8d %8d %8d\n', prefixes(pi), ...
        res.CPA.solved(pi), res.DPA2.solved(pi), res.DPA3.solved(pi), res.DPA1.solved(pi));
end
fprintf('\nwrote %s\n', fullfile(P.results, 'ge_results.json'));
end

function r = rank_of(score, trueIdx)
% Rank of the known answer, counted from one.
sc = max(abs(score), [], 2);       % peak of each guess
[~, ord] = sort(sc, 'descend');    % sort descending
r = find(ord == trueIdx, 1);       % position of the known answer in the list
end

function dom = groups_dom(GRP, q, G, C)
% Largest group mean minus smallest group mean at each sample.
mn = []; mx = [];
for g = 0:q-1
    M  = double(GRP == g);
    gm = (M * G) ./ max(M * C, 1);
    if g == 0
        mn = gm; mx = gm;
    else
        mn = min(mn, gm); mx = max(mx, gm);
    end
end
dom = mx - mn;                     % range of the group means
end
