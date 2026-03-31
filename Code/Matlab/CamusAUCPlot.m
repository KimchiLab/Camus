    function h_figs = CamusAUCPlot(tbl_restrict, field_group, col_bin_data, ...
    hour_auc, dur_bin, dur_bin_new, str_context, dir_save)
% CamusAUCPlotCombined - All groups on one panel with stacked pairwise stats
%
% Unlike CamusAUCPlot (which splits strata into subplots), this function
% creates an interaction group from all field_group fields and plots every
% group on a single x-axis. All pairwise comparisons are shown as stacked
% brackets above the data.
%
% USAGE:
%   h_figs = CamusAUCPlotCombined(tbl_restrict, field_group, col_bin_data, ...
%       hour_auc, dur_bin, dur_bin_new, str_context, dir_save)

if nargin < 8 || isempty(dir_save)
    dir_save = pwd;
end
if ~exist(dir_save, 'dir')
    mkdir(dir_save);
end

%% ---- Build combined group labels ----
n_sessions = height(tbl_restrict);

% Create interaction label from all grouping fields
group_parts = cell(n_sessions, numel(field_group));
for i_f = 1:numel(field_group)
    group_parts(:, i_f) = cellstr_force(tbl_restrict.(field_group{i_f}));
end
if size(group_parts, 2) > 1
    combined_labels = strcat(group_parts(:,1), repmat({' '}, n_sessions, 1), group_parts(:,2));
    for i_f = 3:size(group_parts, 2)
        combined_labels = strcat(combined_labels, repmat({' '}, n_sessions, 1), group_parts(:,i_f));
    end
else
    combined_labels = group_parts(:, 1);
end

group_names = unique(combined_labels, 'stable');
n_groups = numel(group_names);

%% ---- Time axis and AUC computation ----
example_dts = tbl_restrict.bin_dts_frame{1};
if isduration(example_dts)
    get_hours = @(x) hours(x);
else
    get_hours = @(x) hours(x - x(1));
end
rebin_factor = max(1, round(dur_bin_new / dur_bin));

n_features = numel(col_bin_data);
auc_mat = NaN(n_sessions, n_features);
auc_names = cell(n_features, 1);

for i_feat = 1:n_features
    col_name = col_bin_data{i_feat};
    auc_names{i_feat} = strrep(col_name, 'bin_', '');
    
    for i_sess = 1:n_sessions
        dts_raw = tbl_restrict.bin_dts_frame{i_sess};
        data_raw = tbl_restrict.(col_name){i_sess};
        if isempty(dts_raw) || isempty(data_raw); continue; end
        
        t_hr = get_hours(dts_raw(:));
        data_vec = data_raw(:);
        
        if rebin_factor > 1
            n_trim = floor(numel(data_vec) / rebin_factor) * rebin_factor;
            data_rebin = nanmean(reshape(data_vec(1:n_trim), rebin_factor, []), 1)';
            t_rebin = mean(reshape(t_hr(1:n_trim), rebin_factor, []), 1)';
        else
            data_rebin = data_vec;
            t_rebin = t_hr;
        end
        
        mask_w = t_rebin >= hour_auc(1) & t_rebin < hour_auc(2);
        t_w = t_rebin(mask_w);
        d_w = data_rebin(mask_w);
        valid = ~isnan(d_w);
        if sum(valid) >= 2
            auc_mat(i_sess, i_feat) = trapz(t_w(valid), d_w(valid));
        end
    end
end

%% ---- Colors ----
base_colors = [
    0.20 0.40 0.80    % Blue
    0.85 0.25 0.25    % Red
    0.30 0.70 0.30    % Green
    0.80 0.50 0.20    % Orange
    0.55 0.30 0.70    % Purple
    0.70 0.70 0.20    % Olive
    0.40 0.75 0.80    % Teal
    0.90 0.45 0.55    % Pink
    ];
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
    fig_h = 550;
    h_figs(i_feat) = figure('Position', [100, 50, fig_w, fig_h], ...
        'Color', 'w', 'Name', auc_names{i_feat});
    hold on;
    
    group_data_cell = cell(n_groups, 1);
    group_means = NaN(n_groups, 1);
    group_sems = NaN(n_groups, 1);
    group_ns = zeros(n_groups, 1);
    
    for i_g = 1:n_groups
        mask_g = strcmp(combined_labels, group_names{i_g});
        vals = auc_vals(mask_g);
        vals_valid = vals(~isnan(vals));
        group_data_cell{i_g} = vals_valid;
        group_ns(i_g) = numel(vals_valid);
        group_means(i_g) = mean(vals_valid, 'omitnan');
        group_sems(i_g) = std(vals_valid, 'omitnan') / sqrt(max(1, numel(vals_valid)));
        
        % Individual data points
        if ~isempty(vals_valid)
            x_jitter = i_g + (rand(numel(vals_valid), 1) - 0.5) * jitter_width;
            scatter(x_jitter, vals_valid, 45, group_colors(i_g, :), 'filled', ...
                'MarkerFaceAlpha', 0.45, 'MarkerEdgeColor', 'none');
        end
    end
    
    % Mean + SEM overlay
    for i_g = 1:n_groups
        if ~isnan(group_means(i_g))
            col_dark = group_colors(i_g,:) * 0.6;
            % Mean line
            line([i_g-0.3, i_g+0.3], [group_means(i_g), group_means(i_g)], ...
                'Color', col_dark, 'LineWidth', 2.5);
            % SEM bar
            line([i_g, i_g], ...
                [group_means(i_g)-group_sems(i_g), group_means(i_g)+group_sems(i_g)], ...
                'Color', col_dark, 'LineWidth', 1.5);
            % SEM caps
            cap_w = 0.1;
            line([i_g-cap_w, i_g+cap_w], ...
                repmat(group_means(i_g)+group_sems(i_g), 1, 2), ...
                'Color', col_dark, 'LineWidth', 1.5);
            line([i_g-cap_w, i_g+cap_w], ...
                repmat(group_means(i_g)-group_sems(i_g), 1, 2), ...
                'Color', col_dark, 'LineWidth', 1.5);
        end
    end
    
    % ---- N labels at bottom ----
    % (placed after ylim is set, see below)
    
    % ---- Pairwise significance brackets ----
    % Compute all p-values first, then stack brackets from shortest span to longest
    pair_p = NaN(n_pairs, 1);
    pair_star = cell(n_pairs, 1);
    pair_span = zeros(n_pairs, 1);  % Distance between group positions
    
    for i_p = 1:n_pairs
        g1 = pairs{i_p}(1);
        g2 = pairs{i_p}(2);
        pair_span(i_p) = g2 - g1;
        
        if group_ns(g1) >= 2 && group_ns(g2) >= 2
            [pair_p(i_p), ~, ~] = ranksum(group_data_cell{g1}, group_data_cell{g2});
            pair_star{i_p} = p2star(pair_p(i_p));
        else
            pair_star{i_p} = 'n/a';
        end
    end
    
    % Sort brackets: shortest span first (adjacent groups first, then wider)
    [~, sort_idx] = sort(pair_span);
    
    % Determine y-axis range for bracket placement
    all_vals = vertcat(group_data_cell{:});
    if isempty(all_vals) || all(isnan(all_vals))
        y_data_max = 1;
        y_data_min = 0;
    else
        y_data_max = max(all_vals);
        y_data_min = min(all_vals);
    end
    y_range = y_data_max - y_data_min;
    if y_range == 0; y_range = 1; end
    
    % Bracket spacing
    bracket_gap = y_range * 0.08;     % Vertical gap between stacked brackets
    bracket_start = y_data_max + y_range * 0.10;  % First bracket position
    tick_h = y_range * 0.025;         % Small vertical ticks at bracket ends
    
    % Draw brackets in sorted order
    for i_rank = 1:n_pairs
        i_p = sort_idx(i_rank);
        g1 = pairs{i_p}(1);
        g2 = pairs{i_p}(2);
        
        if isnan(pair_p(i_p)); continue; end
        
        y_bar = bracket_start + (i_rank - 1) * bracket_gap;
        
        % Bracket lines
        line([g1, g1, g2, g2], [y_bar-tick_h, y_bar, y_bar, y_bar-tick_h], ...
            'Color', [0.3 0.3 0.3], 'LineWidth', 0.8);
        
        % Significance text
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
    
    % ---- Axis formatting ----
    % Make short labels for x-axis (replace spaces with newlines for readability)
    x_labels = group_names;
    for i_g = 1:n_groups
        x_labels{i_g} = strrep(x_labels{i_g}, ' ', '\n');
    end
    
    set(gca, 'XTick', 1:n_groups, 'XTickLabel', group_names, ...
        'XTickLabelRotation', 30, 'FontSize', 10, 'Box', 'off', ...
        'TickDir', 'out', 'LineWidth', 0.8);
    xlim([0.3, n_groups + 0.7]);
    
    % Y-axis: leave room for brackets above and n-labels below
    y_top = bracket_start + n_pairs * bracket_gap + y_range * 0.05;
    y_bot = y_data_min - y_range * 0.12;
    ylim([y_bot, y_top]);
    
    ylabel(sprintf('AUC (%s)', auc_names{i_feat}), 'FontSize', 12);
    
    % N labels at bottom
    for i_g = 1:n_groups
        text(i_g, y_bot + y_range*0.02, sprintf('n=%d', group_ns(i_g)), ...
            'HorizontalAlignment', 'center', 'FontSize', 8, 'Color', [0.4 0.4 0.4]);
    end
    
    % Title
    str_window = sprintf('%g-%ghr', hour_auc(1), hour_auc(2));
    title(sprintf('%s  AUC [%s]', auc_names{i_feat}, str_window), ...
        'FontSize', 13, 'FontWeight', 'bold', 'Interpreter', 'none');
    
    hold off;
    
    % ---- Save ----
    str_feat_clean = regexprep(auc_names{i_feat}, '[^a-zA-Z0-9]', '');
    str_ctx_clean = regexprep(str_context, '[^a-zA-Z0-9]', '_');
    str_ctx_clean = regexprep(str_ctx_clean, '_{2,}', '_');
    if numel(str_ctx_clean) > 60; str_ctx_clean = str_ctx_clean(1:60); end
    
    fname_base = sprintf('AUCcomb_%s_%s_%s', str_feat_clean, str_window, str_ctx_clean);
    
    saveas(h_figs(i_feat), fullfile(dir_save, [fname_base, '.fig']));
    png_path = fullfile(dir_save, [fname_base, '.png']);
    if exist('exportgraphics', 'file')
        exportgraphics(h_figs(i_feat), png_path, 'Resolution', 300);
    else
        print(h_figs(i_feat), png_path, '-dpng', '-r300');
    end
    fprintf('  Saved: %s.png\n', fname_base);
    
end

end

%% ======== Helpers ========

function str = p2star(p)
    if p < 0.001,     str = '***';
    elseif p < 0.01,  str = '**';
    elseif p < 0.05,  str = '*';
    else,              str = 'n.s.';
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