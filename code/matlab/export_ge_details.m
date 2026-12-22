function export_ge_details()
% Rank and peak of the known answer for the first 4,000 and 16,000 rows.
% Every method has 16 ranks. The mean rank differs from the number of
% bytes that are already ranked first.

here = fileparts(mfilename('fullpath'));
addpath(here);
P = pa_paths();
SBOX = aes_sbox();
[tr, pt, n] = load_traces(P.data);
nSamp = size(tr, 2);               % number of time columns
[H, HW] = aes_hypotheses(SBOX);
GRP2 = double(bitget(H,1)) + 2*double(bitget(H,2));  % two low bits
GRP3 = GRP2 + 4*double(bitget(H,3));  % add the third bit
TRUEKEY = 2:17;                    % row indices of the known key bytes
prefixes = [4000 16000];           % two trace counts to compare

out = struct();
for m = {'CPA', 'DPA1', 'DPA2', 'DPA3'}
    out.(m{1}) = struct('ge4000', zeros(16,1), 'ge16000', zeros(16,1), ...
                        'peak4000', zeros(16,1), 'peak16000', zeros(16,1));
end

for b = 1:16
    v = pt(:, b);
    for pi = 1:2                   % both sizes under study
        Np = prefixes(pi);
        G = zeros(256, nSamp); Q = zeros(256, nSamp); C = zeros(256, 1);
        done = 1;
        while done <= Np
            last = min(done + 9999, Np);  % at most ten thousand rows per block
            idx = done:last;
            oh = zeros(256, numel(idx), 'single');
            oh(v(idx).' + 1 + 256*(0:numel(idx)-1)) = 1;
            G = G + double(oh * tr(idx, :));  % add the sums
            Q = Q + double(oh * (tr(idx, :).^2));  % add the sums of squares
            C = C + double(sum(oh, 2));  % add the counts
            done = last + 1;       % first row of the next block
        end
        N = sum(C);
        tag = sprintf('ge%d', Np);
        pt_ = sprintf('peak%d', Np);

        % Correlation between weight and voltage
        Em1 = (HW * C) / N; Em2 = ((HW.^2) * C) / N; Vm = max(Em2 - Em1.^2, 1e-12);
        Emt = (HW * G) / N; Et1 = sum(G, 1) / N; Et2 = sum(Q, 1) / N;
        Vt = max(Et2 - Et1.^2, 1e-12);
        r = (Emt - Em1 .* Et1) ./ sqrt(Vm .* Vt);  % Pearson r per guess and sample
        [rk, pk] = rank_peak(r, TRUEKEY(b));  % rank and peak of the known answer
        out.CPA.(tag)(b) = rk; out.CPA.(pt_)(b) = pk;

        % Single-bit difference
        M = double(bitget(H, 1));
        d = abs((M * G) ./ max(M * C, 1) - ((1 - M) * G) ./ max((1 - M) * C, 1));
        [rk, pk] = rank_peak(d, TRUEKEY(b));
        out.DPA1.(tag)(b) = rk; out.DPA1.(pt_)(b) = pk;

        % Four-group comparison
        [rk, pk] = rank_peak(groups_dom(GRP2, 4, G, C), TRUEKEY(b));
        out.DPA2.(tag)(b) = rk; out.DPA2.(pt_)(b) = pk;

        % Eight-group comparison
        [rk, pk] = rank_peak(groups_dom(GRP3, 8, G, C), TRUEKEY(b));
        out.DPA3.(tag)(b) = rk; out.DPA3.(pt_)(b) = pk;
    end
    fprintf('byte %2d/16 done\n', b);
end
out.prefixes = prefixes;
write_json(fullfile(P.results, 'ge_details.json'), out);  % save per-byte details

for m = {'CPA', 'DPA1', 'DPA2', 'DPA3'}
    fprintf('\n%s  GE at 4000 traces : %s\n', m{1}, mat2str(out.(m{1}).ge4000(:).'));
    fprintf('%s  GE at 16000 traces: %s\n', m{1}, mat2str(out.(m{1}).ge16000(:).'));
end
end

function [rk, pk] = rank_peak(score, trueIdx)
sc = max(abs(score), [], 2);
[~, ord] = sort(sc, 'descend');
rk = find(ord == trueIdx, 1);
pk = sc(trueIdx);
end

function dom = groups_dom(GRP, q, G, C)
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
dom = mx - mn;
end
