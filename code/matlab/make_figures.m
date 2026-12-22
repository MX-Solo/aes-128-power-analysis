function make_figures()
% Draw the six figures from the result files in data/.
% Titles are fixed. Check the result files for the numbers.
% Run from code/matlab:
%       cd code/matlab
%       make_figures;

here = fileparts(mfilename('fullpath'));
addpath(here);
P = pa_paths();
FIG = P.images;                    % figure folder
if ~isfolder(FIG), mkdir(FIG); end  % create it if needed

% Rank results and number of recovered bytes
ge = jsondecode(fileread(fullfile(P.results, 'ge_results.json')));
prefixes = ge.prefixes(:).';
names = {'CPA', 'DPA2', 'DPA3', 'DPA1'};
cols  = [0.839 0.153 0.157;        % red for correlation
         1.000 0.498 0.055;        % orange for 2-bit
         0.173 0.627 0.173;        % green for 3-bit
         0.122 0.467 0.706];       % blue for 1-bit
labels = {'CPA (Hamming weight)', 'DPA 2-bit', 'DPA 3-bit', 'DPA 1-bit'};
ink = [0.10 0.10 0.10];

% Figure 1: mean rank of the correct answer
f = newfig(7.6, 4.2);
hold on;
for i = 1:4
    y = ge.(names{i}).mean(:).';
    plot(prefixes, y, 'o-', 'Color', cols(i, :), 'LineWidth', 1.9, ...
         'MarkerSize', 5, 'MarkerFaceColor', cols(i, :));
end
set(gca, 'XScale', 'log', 'YScale', 'log');
xlim([800 130000]); ylim([0.9 160]);
xlabel('Number of traces');
ylabel({'Mean guessing entropy', '(rank of correct key; 1 = recovered)'});
title('Key-recovery effort: CPA needs far fewer traces than DPA', 'Color', ink);
lg = legend(labels, 'Location', 'northeast'); style_legend(lg, ink);
style_axes(ink);
print(f, fullfile(FIG, 'fig1_guessing_entropy.png'), '-dpng', '-r150');
close(f);

% Figure 2: number of correct bytes out of 16
f = newfig(7.6, 3.8);
hold on;
for i = 1:4
    y = ge.(names{i}).solved(:).';
    plot(prefixes, y, 'o-', 'Color', cols(i, :), 'LineWidth', 1.9, ...
         'MarkerSize', 5, 'MarkerFaceColor', cols(i, :));
end
plot([800 130000], [16 16], '--', 'Color', [0.5 0.5 0.5]);
set(gca, 'XScale', 'log');
xlim([800 130000]); ylim([-0.5 17.5]);
xlabel('Number of traces');
ylabel('Bytes recovered (of 16)');
title('Success rate vs. number of traces', 'Color', ink);
lg = legend([labels, {'all 16 bytes'}], 'Location', 'southeast'); style_legend(lg, ink);
style_axes(ink);
print(f, fullfile(FIG, 'fig2_success_rate.png'), '-dpng', '-r150');
close(f);

% Figure 3: smallest tested size with 16 correct bytes
need = zeros(1, 4);
for i = 1:4
    s = ge.(names{i}).solved(:).';
    idx = find(s == 16, 1);
    if isempty(idx), need(i) = NaN; else, need(i) = prefixes(idx); end
end
f = newfig(7.2, 3.8);
b = bar(1:4, need, 0.62, 'FaceColor', 'flat');
for i = 1:4, b.CData(i, :) = cols(i, :); end
set(gca, 'YScale', 'log', 'XTick', 1:4, ...
    'XTickLabel', {'CPA', 'DPA 2-bit', 'DPA 3-bit', 'DPA 1-bit'});
xlim([0.4 4.6]); ylim([1e4 2.2e5]);
ylabel('Traces needed for the full 16-byte key');
title('Cost of a full key recovery', 'Color', ink);
text(1:4, need * 1.10, arrayfun(@fmt_int, need, 'UniformOutput', false), ...
     'HorizontalAlignment', 'center', 'FontWeight', 'bold', 'FontSize', 10, 'Color', ink);
style_axes(ink);
print(f, fullfile(FIG, 'fig3_traces_needed.png'), '-dpng', '-r150');
close(f);

% Figure 4: recovered bytes in hexadecimal
res = cell(1, 4);
for i = 1:4
    r = jsondecode(fileread(fullfile(P.results, sprintf('%s_result.json', lower(names{i})))));
    res{i} = r.key(:).';
end
f = newfig(9.0, 2.5);
ax = axes('Position', [0.115 0.04 0.865 0.80]);
hold(ax, 'on');
axis(ax, 'off');
xlim(ax, [0.4 16.6]); ylim(ax, [0.3 5.7]);
rowLab = {'Recovered key', 'CPA', 'DPA 2-bit', 'DPA 3-bit', 'DPA 1-bit'};
for j = 1:16
    for r = 0:4
        if r == 0
            fc = [1.00 0.91 0.66]; fw = 'bold';
        else
            fc = 0.80 * cols(r, :) + 0.20 * [1 1 1]; fw = 'normal';
        end
        patch(ax, [j-0.5 j+0.5 j+0.5 j-0.5], [4.5-r 4.5-r 5.5-r 5.5-r], ...
              fc, 'EdgeColor', [0.25 0.25 0.25]);
        if r == 0
            txt = sprintf('%02X', j);
        else
            txt = sprintf('%02X', res{r}(j));
        end
        text(ax, j, 5-r, txt, 'HorizontalAlignment', 'center', ...
             'FontWeight', fw, 'FontSize', 9, 'Color', ink);
    end
end
for r = 1:5
    text(ax, 0.30, 5.5-r, rowLab{r}, 'HorizontalAlignment', 'right', ...
         'FontSize', 9, 'Color', ink);
end
title(ax, 'All four attacks recover the same AES-128 round key  (01 02 03 04 05 06 07 08 09 0A 0B 0C 0D 0E 0F 10)', ...
      'FontSize', 10.5, 'FontWeight', 'normal', 'Color', ink);
print(f, fullfile(FIG, 'fig4_keys.png'), '-dpng', '-r150');
close(f);

% Figure 5: the two curves for byte 10
cv = jsondecode(fileread(fullfile(P.results, 'curves.json')));
x = 100:800;
f = newfig(8.6, 5.2);
subplot(2, 1, 1); hold on;
plot(x, cv.cpa_true, '-', 'Color', cols(1,:), 'LineWidth', 0.9);
plot(x, cv.cpa_wrong, '-', 'Color', cols(4,:), 'LineWidth', 0.7);
ylabel('|Pearson r|');
title('CPA and DPA traces for plaintext byte 10 (strongest leakage)', 'Color', ink);
lg = legend({'correct key 0x0A', 'best wrong key'}, 'Location', 'northeast', 'FontSize', 8.5); style_legend(lg, ink);
xlim([100 800]); style_axes(ink);
subplot(2, 1, 2); hold on;
plot(x, cv.dom_true, '-', 'Color', cols(1,:), 'LineWidth', 0.9);
plot(x, cv.dom_wrong, '-', 'Color', cols(4,:), 'LineWidth', 0.7);
ylabel('|DoM|'); xlabel('Sample index');
lg = legend({'correct key 0x0A', 'best wrong key'}, 'Location', 'northeast', 'FontSize', 8.5); style_legend(lg, ink);
xlim([100 800]); style_axes(ink);
print(f, fullfile(FIG, 'fig5_cpa_dom.png'), '-dpng', '-r150');
close(f);

% Figure 6: one trace and the mean trace
f = newfig(8.8, 3.2);
hold on;
patch([340 690 690 340], [0.081 0.081 0.0955 0.0955], [0.82 0.93 0.82], ...
      'EdgeColor', 'none');
plot(x, cv.one_trace, '-', 'Color', [0.53 0.53 0.53], 'LineWidth', 0.55);
plot(x, cv.mean_trace, '-', 'Color', cols(1,:), 'LineWidth', 1.4);
xlim([100 800]); ylim([0.081 0.0955]);
xlabel('Sample index'); ylabel('Power [V]');
title('AES-128 power traces, first round (samples 100-800)', 'Color', ink);
lg = legend({'leakage window (S-box output)', 'single trace', 'mean of 108 000 traces'}, ...
       'Location', 'northeast', 'FontSize', 8.5); style_legend(lg, ink);
style_axes(ink);
print(f, fullfile(FIG, 'fig6_traces.png'), '-dpng', '-r150');
close(f);

fprintf('figures written to %s\n', FIG);
end

function f = newfig(w, h)
% Create an invisible figure of a given size in inches.
f = figure('Visible', 'off', 'Color', 'w', 'Units', 'inches', ...
           'Position', [0 0 w h], 'InvertHardcopy', 'off');
end

function style_axes(ink)
% Set the appearance of the plot axes.
set(gca, 'Color', 'w', 'XColor', ink, 'YColor', ink, ...
    'GridColor', [0.80 0.80 0.80], 'GridAlpha', 0.45, ...
    'MinorGridColor', [0.85 0.85 0.85], 'MinorGridAlpha', 0.35, ...
    'LineWidth', 0.8);
grid on; box on;
end

function style_legend(lg, ink)
% Set the appearance of the legend.
set(lg, 'Color', 'w', 'TextColor', ink, 'EdgeColor', [0.70 0.70 0.70]);
end

function s = fmt_int(x)
% Insert thousands separators.
d = sprintf('%d', round(x));
out = '';
while numel(d) > 3
    out = [',' d(end-2:end) out];
    d = d(1:end-3);
end
s = [d out];
end
