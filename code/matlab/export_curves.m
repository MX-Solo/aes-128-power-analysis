function export_curves()
% Export the data of figures 5 and 6 to curves.json.
% Byte 10 is the example. The strongest rival is picked separately per method.

here = fileparts(mfilename('fullpath'));  % folder of this file
addpath(here);                     % add it to the MATLAB path
P = pa_paths();                    % project paths
SBOX = aes_sbox();                 % AES substitution table
[tr, pt] = load_traces(P.data);    % traces and plaintexts
[H, HW] = aes_hypotheses(SBOX);    % S-box outputs and their weights

meanTrace = mean(tr, 1);           % mean of all runs at each sample
oneTrace  = double(tr(1, :));      % the first trace for comparison

b = 10;                            % byte position 10 in this example
[G, Q, C] = group_sums(tr, pt, b);  % sums and counts
N   = sum(C);                      % total rows
Em1 = (HW * C) / N;                % mean weight per guess
Em2 = ((HW.^2) * C) / N;           % mean squared weight
Vm  = max(Em2 - Em1.^2, 1e-12);    % weight variance, floored
Emt = (HW * G) / N;                % mean of weight times voltage
Et1 = sum(G, 1) / N;               % mean voltage at each sample
Et2 = sum(Q, 1) / N;               % mean squared voltage
Vt  = max(Et2 - Et1.^2, 1e-12);    % voltage variance, floored
R   = abs((Emt - Em1 .* Et1) ./ sqrt(Vm .* Vt));  % absolute correlation

trueIdx = b + 1;                   % key byte 10 is row 11
sc = max(R, [], 2);  [~, ord] = sort(sc, 'descend');  % sort peaks high to low
wrongIdx = ord(1);  if wrongIdx == trueIdx, wrongIdx = ord(2); end  % best other row
cpaTrue  = R(trueIdx, :);          % curve of the correct guess
cpaWrong = R(wrongIdx, :);         % curve of the strongest rival

% Compare the groups for bit 0 equal to zero and one
M = double(bitget(H, 1));          % least significant bit
D = abs((M * G) ./ max(M * C, 1) - ((1 - M) * G) ./ max((1 - M) * C, 1));  % difference of means
sc = max(D, [], 2);  [~, ord] = sort(sc, 'descend');  % order the peaks
wd = ord(1);  if wd == trueIdx, wd = ord(2); end  % first row that is not the answer
domTrue  = D(trueIdx, :);          % differences of the correct guess
domWrong = D(wd, :);               % differences of the strongest rival

% Print the two correlation peaks
fprintf('CPA: true peak %.4f, wrong peak %.4f\n', max(cpaTrue), max(cpaWrong));
% Print the two voltage-difference peaks
fprintf('DPA: true peak %.6f, wrong peak %.6f\n', max(domTrue), max(domWrong));

out.cpa_true  = cpaTrue;
out.cpa_wrong = cpaWrong;
out.dom_true  = domTrue;
out.dom_wrong = domWrong;
out.mean_trace = meanTrace;
out.one_trace  = oneTrace;
out.sample_index = 100:800;        % original sample numbers
write_json(fullfile(P.results, 'curves.json'), out);  % save every curve in one file
fprintf('wrote %s\n', fullfile(P.results, 'curves.json'));  % print the path
end                                % end function
