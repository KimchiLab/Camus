function h_figs = CamusAUCPlot(tbl_restrict, field_group, col_bin_data, ...
    hour_auc, dur_bin, dur_bin_new, str_context, dir_save)
% CamusAUCPlot - All groups on one panel with stacked pairwise stats
%
% UPDATED VERSION:
%   - Keeps displayed n equal to total sessions in each group
%   - Uses finite-only AUC values for summary bars and pairwise stats
%   - Removes invalid samples before trapz so small gaps do not kill AUC
%
% AUC is computed on raw bin resolution (no rebinning) for accuracy.
% dur_bin_new is accepted for call-signature compatibility but not used.

if nargin < 8 || isempty(dir_save)
    dir_save = pwd;
end
if ~exist(dir_save, 'dir')
    mkdir(dir_save);
end

%% ---- Build combined group labels ----
n_sessions = height(tbl_restrict);

group_parts = cell(n_sessions, numel(field_group));
for i_f = 1:numel(field_group)
    group_parts(:, i_f) = cellstr_force(tbl_restrict.(field_group{i_f}));
end

if size(group_parts, 2) > 1
    combined_labels = group_parts(:,1);
    for i_f = 2:size(group_parts, 2)
        combined_labels = strcat(combined_labels, repmat({' '}, n_sessions, 1), group_parts(:,i_f));
    end
else
    combined_labels = group_parts(:, 1);
end

group_names = unique(combined_labels, 'stable');
n_groups = numel(group_names);

%% ---- Compute AUC on raw bins ----
example_dts = tbl_restrict.bin_dts_frame{1};
if isduration(example_dts)
    get_hours = @(x) hours(x);
else
    get_hours = @(x) hours(x - x(1));
end

n_features = numel(col_bin_data);
auc_mat = NaN(n_sessions, n_features);
auc_names = cell(n_features, 1);

for i_feat = 1:n_features
    col_name = col_bin_data{i_feat};
    auc_names{i_feat} = strrep(col_name, 'bin_', '');

    for i_sess = 1:n_sessions
        dts_raw = tbl_restrict.bin_dts_frame{i_sess};
        data_raw = tbl_restrict.(col_name){i_sess};

        if isempty(dts_raw) || isempty(data_raw)
            continue;
        end

        t_hr = get_hours(dts_raw(:));
        data_vec = data_raw(:);

        n_common = min(numel(t_hr), numel(data_vec));
        if n_common < 2
            continue;
        end
        t_hr = t_hr(1:n_common);
        data_vec = data_vec(1:n_common);

        mask_w = t_hr >= hour_auc(1) & t_hr < hour_auc(2);
        t_w = t_hr(mask_w);
        d_w = data_vec(mask_w);

        % Remove invalid samples only; keep remaining samples so trapz bridges gaps
        mask_valid = isfinite(t_w) & isfinite(d_w);
        t_w = t_w(mask_valid);
        d_w = d_w(mask_valid);

        if numel(t_w) >= 2
            auc_mat(i_sess, i_feat) = trapz(t_w, d_w);
        end
    end
end

%% ---- Colors ----
base_colors = [
    0.20 0.40 0.80
    0.85 0.25 0.25
    0.30 0.70 0.30
    0.80 0.50 0.20
    0.55 0.30 0.70
    0.70 0.70 0.20
    0.40 0.75 0.80
    0.90 0.45 0.55];

if n_groups > size(base_colors, 1)
    base_colors = lines(n_groups);
end
group_colors = base_colors(1:n_groups, :);

%% ---- Generate all pairwise comparisons ----
pairs = {};
for i = 1:n_groups
    for j = (i+1):n_groups
        pairs{end+1} = [i, j]; %#ok<AGROW>
    end
end
n_pairs = numel(pairs);

%% ---- Plot each feature ----
h_figs = gobjects(n_features, 1);
jitter_width = 0.3;

for i_feat = 1:n_features
    auc_vals = auc_mat(:, i_feat);

    fig_w = max(450, 130*n_groups + 100);
    h_figs(i_feat) = figure('Position', [100, 50, fig_w, 550], ...
        'Color', 'w', 'Name', auc_names{i_feat});
    hold on;

    group_data_all = cell(n_groups, 1);
    group_data_finite = cell(n_groups, 1);

    group_ns_total = zeros(n_groups, 1);
    group_ns_finite = zeros(n_groups, 1);

    group_means = NaN(n_groups, 1);
    group_sems = NaN(n_groups, 1);

    for i_g = 1:n_groups
        mask_g = strcmp(combined_labels, group_names{i_g});

        vals_all = auc_vals(mask_g);
        vals_finite = vals_all(isfinite(vals_all));

        group_data_all{i_g} = vals_all;
        group_data_finite{i_g} = vals_finite;

        group_ns_total(i_g) = numel(vals_all);
        group_ns_finite(i_g) = numel(vals_finite);

        if group_ns_finite(i_g) > 0
            group_means(i_g) = mean(vals_finite);
            if group_ns_finite(i_g) > 1
                group_sems(i_g) = std(vals_finite) / sqrt(group_ns_finite(i_g));
            end
        end

        if ~isempty(vals_finite)
            x_jitter = i_g + (rand(numel(vals_finite), 1) - 0.5) * jitter_width;
            scatter(x_jitter, vals_finite, 45, group_colors(i_g, :), 'filled', ...
                'MarkerFaceAlpha', 0.45, 'MarkerEdgeColor', 'none');
        end
    end

    % Mean + SEM overlay
    for i_g = 1:n_groups
        if ~isnan(group_means(i_g))
            col_dark = group_colors(i_g,:) * 0.6;

            line([i_g-0.3, i_g+0.3], [group_means(i_g), group_means(i_g)], ...
                'Color', col_dark, 'LineWidth', 2.5);

            if ~isnan(group_sems(i_g))
                line([i_g, i_g], ...
                    [group_means(i_g)-group_sems(i_g), group_means(i_g)+group_sems(i_g)], ...
                    'Color', col_dark, 'LineWidth', 1.5);

                cap_w = 0.1;
                line([i_g-cap_w, i_g+cap_w], ...
                    repmat(group_means(i_g)+group_sems(i_g), 1, 2), ...
                    'Color', col_dark, 'LineWidth', 1.5);
                line([i_g-cap_w, i_g+cap_w], ...
                    repmat(group_means(i_g)-group_sems(i_g), 1, 2), ...
                    'Color', col_dark, 'LineWidth', 1.5);
            end
        end
    end

    %% ---- Pairwise significance brackets ----
    pair_p = NaN(n_pairs, 1);
    pair_star = cell(n_pairs, 1);
    pair_span = zeros(n_pairs, 1);

    for i_p = 1:n_pairs
        g1 = pairs{i_p}(1);
        g2 = pairs{i_p}(2);
        pair_span(i_p) = g2 - g1;

        if group_ns_finite(g1) >= 2 && group_ns_finite(g2) >= 2
            [pair_p(i_p), ~, ~] = ranksum(group_data_finite{g1}, group_data_finite{g2});
            pair_star{i_p} = p2star(pair_p(i_p));
        else
            pair_star{i_p} = 'n/a';
        end
    end

    [~, sort_idx] = sort(pair_span);

    all_vals = vertcat(group_data_finite{:});
    if isempty(all_vals)
        y_data_max = 1;
        y_data_min = 0;
    else
        y_data_max = max(all_vals);
        y_data_min = min(all_vals);
    end

    y_range = y_data_max - y_data_min;
    if y_range == 0
        y_range = 1;
    end

    bracket_gap = y_range * 0.08;
    bracket_start = y_data_max + y_range * 0.10;
    tick_h = y_range * 0.025;

    for i_rank = 1:n_pairs
        i_p = sort_idx(i_rank);
        g1 = pairs{i_p}(1);
        g2 = pairs{i_p}(2);

        if isnan(pair_p(i_p))
            continue;
        end

        y_bar = bracket_start + (i_rank - 1) * bracket_gap;

        line([g1, g1, g2, g2], [y_bar-tick_h, y_bar, y_bar, y_bar-tick_h], ...
            'Color', [0.3 0.3 0.3], 'LineWidth', 0.8);

        if pair_p(i_p) < 0.05
            txt_color = [0 0 0];
            txt_weight = 'bold';
        else
            txt_color = [0.5 0.5 0.5];
            txt_weight = 'normal';
        end

        text(mean([g1, g2]), y_bar + tick_h*0.5, ...
            sprintf('%s  p=%.3g', pair_star{i_p}, pair_p(i_p)), ...
            'HorizontalAlignment', 'center', 'FontSize', 8, ...
            'FontWeight', txt_weight, 'Color', txt_color);
    end

    %% ---- Formatting ----
    set(gca, 'XTick', 1:n_groups, 'XTickLabel', group_names, ...
        'XTickLabelRotation', 30, 'FontSize', 10, 'Box', 'off', ...
        'TickDir', 'out', 'LineWidth', 0.8);
    xlim([0.3, n_groups + 0.7]);

    y_top = bracket_start + n_pairs * bracket_gap + y_range * 0.05;
    y_bot = y_data_min - y_range * 0.12;
    ylim([y_bot, y_top]);

    ylabel(sprintf('AUC (%s)', auc_names{i_feat}), 'FontSize', 12);

    for i_g = 1:n_groups
        text(i_g, y_bot + y_range*0.02, sprintf('n=%d', group_ns_total(i_g)), ...
            'HorizontalAlignment', 'center', 'FontSize', 8, 'Color', [0.4 0.4 0.4]);
    end

    str_window = sprintf('%g-%ghr', hour_auc(1), hour_auc(2));
    title(sprintf('%s  AUC [%s]', auc_names{i_feat}, str_window), ...
        'FontSize', 13, 'FontWeight', 'bold', 'Interpreter', 'none');

    hold off;

    %% ---- Save ----
str_feat_clean = regexprep(auc_names{i_feat}, '[^a-zA-Z0-9]+', '_');
str_feat_clean = regexprep(str_feat_clean, '^_|_$', '');

str_window_clean = regexprep(str_window, '[^a-zA-Z0-9]+', '_');
str_window_clean = regexprep(str_window_clean, '^_|_$', '');

str_ctx_clean = regexprep(str_context, '[^a-zA-Z0-9]+', '_');
str_ctx_clean = regexprep(str_ctx_clean, '_{2,}', '_');
str_ctx_clean = regexprep(str_ctx_clean, '^_|_$', '');

fname_base = sprintf('%s__AUC_%s__%s', str_ctx_clean, str_window_clean, str_feat_clean);

max_base_len = 220;
if numel(fname_base) > max_base_len
    fname_base = fname_base(1:max_base_len);
    fname_base = regexprep(fname_base, '_+$', '');
end

fig_path = fullfile(dir_save, [fname_base, '.fig']);
png_path = fullfile(dir_save, [fname_base, '.png']);

saveas(h_figs(i_feat), fig_path);
if exist('exportgraphics', 'file')
    exportgraphics(h_figs(i_feat), png_path, 'Resolution', 300);
else
    print(h_figs(i_feat), png_path, '-dpng', '-r300');
end

fprintf('  Saved:\n    %s\n    %s\n', fig_path, png_path);
end

end

%% ======== Helpers ========
function str = p2star(p)
if isnan(p)
    str = 'n/a';
elseif p < 0.001
    str = '***';
elseif p < 0.01
    str = '**';
elseif p < 0.05
    str = '*';
else
    str = 'n.s.';
end
end

function c = cellstr_force(x)
if iscell(x)
    c = cellfun(@(v) char(string(v)), x, 'UniformOutput', false);
elseif isstring(x)
    c = cellstr(x);
elseif isnumeric(x)
    c = arrayfun(@(v) num2str(v), x, 'UniformOutput', false);
elseif iscategorical(x)
    c = cellstr(x);
else
    c = cellstr(string(x));
end
end