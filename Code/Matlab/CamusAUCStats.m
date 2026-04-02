function [tbl_auc, tbl_stats] = CamusAUCStats(tbl_restrict, field_group, col_bin_data, hour_auc, dur_bin, dur_bin_new, str_context)
% CamusAUCStats - Compute AUC over a time window, stratify, and run stats
%
% AUC is computed directly on the original bin resolution (e.g. 1-min bins)
% for maximum accuracy. dur_bin_new is accepted for call-signature
% compatibility but is NOT used for the AUC integration.
%
% UPDATED VERSION:
%   - Preserves session-count N so it matches planned-analysis group sizes
%   - Uses finite-only AUC values for statistical tests
%   - Removes invalid samples before trapz, so small gaps do not kill AUC
%   - Exports both raw and corrected p-values with stars
%   - Adds figure-aware columns for filtering/pivoting CSV
%
% USAGE:
%   [tbl_auc, tbl_stats] = CamusAUCStats(tbl_restrict, field_group, col_bin_data, ...
%       hour_auc, dur_bin, dur_bin_new, str_context)

if nargin < 7 || isempty(str_context)
    str_context = '';
end

%% ---- Parse field roles ----
if isempty(field_group)
    error('field_group must have at least one grouping variable');
end
field_compare = field_group{end};
if numel(field_group) > 1
    field_strata = field_group(1:end-1);
else
    field_strata = {};
end

%% ---- Time axis helper ----
example_dts = tbl_restrict.bin_dts_frame{1};
if isduration(example_dts)
    get_hours = @(x) hours(x);
else
    get_hours = @(x) hours(x - x(1));
end

%% ---- Compute AUC per session per feature (on raw bins, no rebinning) ----
n_sessions = height(tbl_restrict);
n_features = numel(col_bin_data);

auc_mat = NaN(n_sessions, n_features);
auc_names = cell(n_features, 1);

% Diagnostics
n_bins_window_total   = zeros(n_sessions, n_features);
n_bins_window_valid   = zeros(n_sessions, n_features);
n_bins_window_invalid = zeros(n_sessions, n_features);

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

        % Guard against length mismatch
        n_common = min(numel(t_hr), numel(data_vec));
        if n_common < 2
            continue;
        end
        t_hr = t_hr(1:n_common);
        data_vec = data_vec(1:n_common);

        % Window mask on raw bins
        mask_w = t_hr >= hour_auc(1) & t_hr < hour_auc(2);
        t_w = t_hr(mask_w);
        d_w = data_vec(mask_w);

        n_bins_window_total(i_sess, i_feat) = numel(t_w);

        % Remove invalid samples only; keep remaining samples so trapz bridges gaps
        mask_valid = isfinite(t_w) & isfinite(d_w);
        n_bins_window_valid(i_sess, i_feat) = sum(mask_valid);
        n_bins_window_invalid(i_sess, i_feat) = sum(~mask_valid);

        t_w = t_w(mask_valid);
        d_w = d_w(mask_valid);

        if numel(t_w) >= 2
            auc_mat(i_sess, i_feat) = trapz(t_w, d_w);
        else
            auc_mat(i_sess, i_feat) = NaN;
        end
    end
end

%% ---- Report sessions with missing AUC ----
for i_feat = 1:n_features
    n_nan = sum(~isfinite(auc_mat(:, i_feat)));
    n_finite = sum(isfinite(auc_mat(:, i_feat)));

    fprintf('\nAUC diagnostic for %s: %d/%d finite AUC values in [%g,%g) hr\n', ...
        auc_names{i_feat}, n_finite, n_sessions, hour_auc(1), hour_auc(2));

    if n_nan > 0
        fprintf('  WARNING: %s has %d/%d sessions with no usable AUC:\n', ...
            auc_names{i_feat}, n_nan, n_sessions);

        nan_mask = ~isfinite(auc_mat(:, i_feat));
        for i_sess = find(nan_mask(:))'
            mouse_str = safe_table_string(tbl_restrict, i_sess, 'MouseID', sprintf('Session%d', i_sess));
            gen_str   = safe_table_string(tbl_restrict, i_sess, 'Genotype', '');
            sub_str   = safe_table_string(tbl_restrict, i_sess, field_compare, '');

            fprintf('    %s | %s | %s: total bins=%d, valid=%d, invalid=%d\n', ...
                mouse_str, gen_str, sub_str, ...
                n_bins_window_total(i_sess, i_feat), ...
                n_bins_window_valid(i_sess, i_feat), ...
                n_bins_window_invalid(i_sess, i_feat));
        end
    end
end

%% ---- Build output table ----
tbl_auc = table;
tbl_auc.MouseID = tbl_restrict.MouseID;

for f = {'Sex', 'Age_moEst_', 'AgeBin'}
    if any(strcmpi(tbl_restrict.Properties.VariableNames, f{1}))
        tbl_auc.(f{1}) = tbl_restrict.(f{1});
    end
end

for i_f = 1:numel(field_group)
    tbl_auc.(field_group{i_f}) = tbl_restrict.(field_group{i_f});
end

for i_feat = 1:n_features
    tbl_auc.(sprintf('AUC_%s', auc_names{i_feat})) = auc_mat(:, i_feat);
    tbl_auc.(sprintf('NBinsTotal_%s', auc_names{i_feat})) = n_bins_window_total(:, i_feat);
    tbl_auc.(sprintf('NBinsValid_%s', auc_names{i_feat})) = n_bins_window_valid(:, i_feat);
    tbl_auc.(sprintf('NBinsInvalid_%s', auc_names{i_feat})) = n_bins_window_invalid(:, i_feat);
end

%% ---- Get comparison labels ----
groups_compare = cellstr_force(tbl_restrict.(field_compare));
compare_labels = unique(groups_compare, 'stable');
n_compare = numel(compare_labels);

%% ---- Build strata ----
if ~isempty(field_strata)
    strata_parts = cell(n_sessions, numel(field_strata));
    for i_s = 1:numel(field_strata)
        strata_parts(:, i_s) = cellstr_force(tbl_restrict.(field_strata{i_s}));
    end

    if size(strata_parts, 2) > 1
        strata_labels_all = strata_parts(:,1);
        for i_s = 2:size(strata_parts, 2)
            strata_labels_all = strcat(strata_labels_all, repmat({' | '}, n_sessions, 1), strata_parts(:,i_s));
        end
    else
        strata_labels_all = strata_parts(:, 1);
    end

    strata_unique = unique(strata_labels_all, 'stable');
else
    strata_labels_all = repmat({'ALL'}, n_sessions, 1);
    strata_unique = {'ALL'};
end

%% ---- Initialize stats accumulator ----
stats_rows = {};

%% ---- Print header ----
fprintf('\n');
fprintf('================================================================================\n');
fprintf('AUC STATS: %s\n', str_context);
fprintf('Window: [%g, %g) hr | Bin resolution: %s (raw, no rebinning) | N = %d sessions\n', ...
    hour_auc(1), hour_auc(2), string(dur_bin), n_sessions);

if ~isempty(field_strata)
    fprintf('Stratify by: %s | Compare: %s (%s)\n', ...
        strjoin(field_strata, ', '), field_compare, strjoin(compare_labels, ' vs '));
else
    fprintf('Compare: %s (%s)\n', field_compare, strjoin(compare_labels, ' vs '));
end

fprintf('Features: %s\n', strjoin(auc_names, ', '));
fprintf('================================================================================\n');

%% ---- Stats per feature, stratified ----
for i_feat = 1:n_features
    fprintf('\n=== %s ===\n', auc_names{i_feat});
    auc_vals = auc_mat(:, i_feat);

    for i_strat = 1:numel(strata_unique)
        strat_name = strata_unique{i_strat};
        mask_strat = strcmp(strata_labels_all, strat_name);

        if ~strcmp(strat_name, 'ALL')
            fprintf('\n  -- Stratum: %s --\n', strat_name);
        end

        group_data_all = cell(n_compare, 1);
        group_data_finite = cell(n_compare, 1);

        group_n_total = zeros(n_compare, 1);
        group_n_finite = zeros(n_compare, 1);

        group_mean = NaN(n_compare, 1);
        group_sem = NaN(n_compare, 1);

        for i_g = 1:n_compare
            mask_g = mask_strat & strcmp(groups_compare, compare_labels{i_g});

            vals_all = auc_vals(mask_g);
            vals_finite = vals_all(isfinite(vals_all));

            group_data_all{i_g} = vals_all;
            group_data_finite{i_g} = vals_finite;

            group_n_total(i_g) = numel(vals_all);
            group_n_finite(i_g) = numel(vals_finite);

            if group_n_finite(i_g) > 0
                group_mean(i_g) = mean(vals_finite);
                if group_n_finite(i_g) > 1
                    group_sem(i_g) = std(vals_finite) / sqrt(group_n_finite(i_g));
                end
            end

            fprintf('    %-25s  N=%3d  Finite=%3d  Mean=%10.4f  SEM=%8.4f\n', ...
                compare_labels{i_g}, group_n_total(i_g), group_n_finite(i_g), ...
                group_mean(i_g), group_sem(i_g));
        end

        % ---- Run appropriate test ----
        if n_compare == 2
            if min(group_n_finite) < 2
                fprintf('    ** Skipped: one or both groups have <2 finite AUC observations\n');

                stats_rows{end+1} = make_row(str_context, auc_names{i_feat}, strat_name, ...
                    'Skipped', compare_labels{1}, compare_labels{2}, ...
                    group_n_total(1), group_n_total(2), ...
                    group_n_finite(1), group_n_finite(2), ...
                    group_mean(1), group_sem(1), group_mean(2), group_sem(2), ...
                    NaN, NaN, NaN, NaN, '', NaN, 'n/a', 'n/a', ...
                    hour_auc(1), hour_auc(2)); %#ok<AGROW>
            else
                [p_rs, ~, stats_rs] = ranksum(group_data_finite{1}, group_data_finite{2});

                n1 = group_n_finite(1);
                n2 = group_n_finite(2);

                if isfield(stats_rs, 'ranksum') && n1 > 0 && n2 > 0
                    U = stats_rs.ranksum - n1*(n1+1)/2;
                    r_rb = 1 - (2*U)/(n1*n2);
                else
                    r_rb = NaN;
                end

                [~, p_tt] = ttest2(group_data_finite{1}, group_data_finite{2});

                fprintf('    Rank-sum: p=%.4f %s | t-test: p=%.4f %s | r=%.3f\n', ...
                    p_rs, p2star(p_rs), p_tt, p2star(p_tt), r_rb);

                % RankSum row: primary figure test for 2-group plots
                stats_rows{end+1} = make_row(str_context, auc_names{i_feat}, strat_name, ...
                    'RankSum', compare_labels{1}, compare_labels{2}, ...
                    group_n_total(1), group_n_total(2), ...
                    group_n_finite(1), group_n_finite(2), ...
                    group_mean(1), group_sem(1), group_mean(2), group_sem(2), ...
                    p_rs, NaN, p_rs, NaN, 'rank_biserial_r', r_rb, p2star(p_rs), 'n/a', ...
                    hour_auc(1), hour_auc(2)); %#ok<AGROW>

                % ttest2 row
                stats_rows{end+1} = make_row(str_context, auc_names{i_feat}, strat_name, ...
                    'ttest2', compare_labels{1}, compare_labels{2}, ...
                    group_n_total(1), group_n_total(2), ...
                    group_n_finite(1), group_n_finite(2), ...
                    group_mean(1), group_sem(1), group_mean(2), group_sem(2), ...
                    p_tt, NaN, p_tt, NaN, '', NaN, p2star(p_tt), 'n/a', ...
                    hour_auc(1), hour_auc(2)); %#ok<AGROW>
            end

        elseif n_compare >= 3
            all_d = [];
            all_g = [];

            for i_g = 1:n_compare
                vals = group_data_finite{i_g};
                if ~isempty(vals)
                    all_d = [all_d; vals]; %#ok<AGROW>
                    all_g = [all_g; repmat(i_g, numel(vals), 1)]; %#ok<AGROW>
                end
            end

            if numel(all_d) > n_compare
                [p_kw, tbl_kw, ~] = kruskalwallis(all_d, all_g, 'off');
                H = tbl_kw{2,5};
                eta2 = (H - n_compare + 1) / max(1, (numel(all_d) - n_compare));

                fprintf('    Kruskal-Wallis: p=%.4f %s | H=%.2f | eta2=%.3f\n', ...
                    p_kw, p2star(p_kw), H, eta2);

                stats_rows{end+1} = make_row(str_context, auc_names{i_feat}, strat_name, ...
                    'KruskalWallis', strjoin(compare_labels, ' vs '), '', ...
                    sum(group_n_total), NaN, sum(group_n_finite), NaN, NaN, NaN, NaN, NaN, ...
                    p_kw, NaN, p_kw, NaN, 'eta2', eta2, p2star(p_kw), 'n/a', ...
                    hour_auc(1), hour_auc(2)); %#ok<AGROW>

                n_pairs = n_compare*(n_compare-1)/2;
                for i_a = 1:n_compare
                    for i_b = (i_a+1):n_compare
                        if group_n_finite(i_a) >= 2 && group_n_finite(i_b) >= 2
                            [p_pair,~,~] = ranksum(group_data_finite{i_a}, group_data_finite{i_b});
                            p_corr = min(1, p_pair * n_pairs);

                            fprintf('      %s vs %s: p_raw=%.4f %s | p_corr=%.4f %s\n', ...
                                compare_labels{i_a}, compare_labels{i_b}, ...
                                p_pair, p2star(p_pair), p_corr, p2star(p_corr));

                            stats_rows{end+1} = make_row(str_context, auc_names{i_feat}, strat_name, ...
                                'KW_PostHoc', compare_labels{i_a}, compare_labels{i_b}, ...
                                group_n_total(i_a), group_n_total(i_b), ...
                                group_n_finite(i_a), group_n_finite(i_b), ...
                                group_mean(i_a), group_sem(i_a), group_mean(i_b), group_sem(i_b), ...
                                p_pair, p_corr, p_pair, p_corr, '', NaN, p2star(p_pair), p2star(p_corr), ...
                                hour_auc(1), hour_auc(2)); %#ok<AGROW>
                        end
                    end
                end
            else
                fprintf('    ** Skipped: insufficient finite data for Kruskal-Wallis\n');
            end
        else
            fprintf('    Only 1 group — no comparison.\n');
        end
    end

    % ---- Interaction test ----
    if numel(strata_unique) > 1 && n_compare >= 2
        fprintf('\n  -- Interaction: %s x %s (2-way ANOVA) --\n', ...
            strjoin(field_strata, ','), field_compare);
        try
            y = auc_vals;
            g_strat = strata_labels_all;
            g_comp = groups_compare;

            mask_valid = isfinite(y) & ~cellfun(@isempty, g_strat) & ~cellfun(@isempty, g_comp);
            y = y(mask_valid);
            g_strat = g_strat(mask_valid);
            g_comp = g_comp(mask_valid);

            if numel(y) > 4 && numel(unique(g_strat)) > 1 && numel(unique(g_comp)) > 1
                [~, tbl_anova] = anovan(y, {g_strat, g_comp}, ...
                    'model', 'interaction', ...
                    'varnames', {strjoin(field_strata,'_'), field_compare}, ...
                    'display', 'off');

                p_strat = tbl_anova{2, 7};
                p_comp  = tbl_anova{3, 7};
                p_inter = tbl_anova{4, 7};

                F_strat = tbl_anova{2, 6};
                F_comp  = tbl_anova{3, 6};
                F_inter = tbl_anova{4, 6};

                fprintf('    %-20s  p=%.4f %s\n', strjoin(field_strata,'_'), p_strat, p2star(p_strat));
                fprintf('    %-20s  p=%.4f %s\n', field_compare, p_comp, p2star(p_comp));
                fprintf('    Interaction         p=%.4f %s\n', p_inter, p2star(p_inter));

                strat_label = strjoin(field_strata, '_');

                stats_rows{end+1} = make_row(str_context, auc_names{i_feat}, 'ANOVA_MainEffect', ...
                    'ANOVA2_Strata', strat_label, '', ...
                    NaN, NaN, NaN, NaN, NaN, NaN, NaN, NaN, ...
                    p_strat, NaN, p_strat, NaN, '', F_strat, p2star(p_strat), 'n/a', ...
                    hour_auc(1), hour_auc(2)); %#ok<AGROW>

                stats_rows{end+1} = make_row(str_context, auc_names{i_feat}, 'ANOVA_MainEffect', ...
                    'ANOVA2_Compare', field_compare, '', ...
                    NaN, NaN, NaN, NaN, NaN, NaN, NaN, NaN, ...
                    p_comp, NaN, p_comp, NaN, '', F_comp, p2star(p_comp), 'n/a', ...
                    hour_auc(1), hour_auc(2)); %#ok<AGROW>

                stats_rows{end+1} = make_row(str_context, auc_names{i_feat}, 'ANOVA_Interaction', ...
                    'ANOVA2_Interaction', [strat_label ' x ' field_compare], '', ...
                    NaN, NaN, NaN, NaN, NaN, NaN, NaN, NaN, ...
                    p_inter, NaN, p_inter, NaN, '', F_inter, p2star(p_inter), 'n/a', ...
                    hour_auc(1), hour_auc(2)); %#ok<AGROW>
            else
                fprintf('    ANOVA skipped: insufficient finite/grouped data\n');
            end
        catch ME
            fprintf('    ANOVA failed: %s\n', ME.message);
        end
    end
end

fprintf('\n================================================================================\n\n');

%% ---- Assemble stats table ----
if isempty(stats_rows)
    tbl_stats = table;
else
    tbl_stats = vertcat(stats_rows{:});
end

end

function row = make_row(context, feature, stratum, test_type, group1, group2, ...
    n1_total, n2_total, n1_finite, n2_finite, mean1, sem1, mean2, sem2, ...
    p_raw, p_corr, p_figure_raw, p_figure_corr, effect_name, stat_val, ...
    raw_star, corr_star, win_start, win_end)

% Force text fields to string scalars
context     = string(context);
feature     = string(feature);
stratum     = string(stratum);
test_type   = string(test_type);
group1      = string(group1);
group2      = string(group2);
effect_name = string(effect_name);
raw_star    = string(raw_star);
corr_star   = string(corr_star);

compare_label = group1 + " vs " + group2;
primary_figure_test = "RankSum";
is_primary_figure_test = strcmpi(test_type, primary_figure_test) || strcmpi(test_type, "KW_PostHoc");

is_significant_raw = ~isnan(p_raw) && p_raw < 0.05;
is_significant_corr = ~isnan(p_corr) && p_corr < 0.05;

str_window = sprintf('%g-%ghr', win_start, win_end);

str_feat_clean = regexprep(char(feature), '[^a-zA-Z0-9]+', '_');
str_feat_clean = regexprep(str_feat_clean, '^_|_$', '');

str_window_clean = regexprep(str_window, '[^a-zA-Z0-9]+', '_');
str_window_clean = regexprep(str_window_clean, '^_|_$', '');

str_ctx_clean = regexprep(char(context), '[^a-zA-Z0-9]+', '_');
str_ctx_clean = regexprep(str_ctx_clean, '_{2,}', '_');
str_ctx_clean = regexprep(str_ctx_clean, '^_|_$', '');

figure_stem = string(sprintf('%s__AUC_%s__%s', str_ctx_clean, str_window_clean, str_feat_clean));
figure_png = figure_stem + ".png";
figure_fig = figure_stem + ".fig";

row = table( ...
    context, feature, stratum, test_type, ...
    group1, group2, compare_label, ...
    n1_total, n2_total, n1_finite, n2_finite, ...
    mean1, sem1, mean2, sem2, ...
    p_raw, p_corr, raw_star, corr_star, ...
    p_figure_raw, p_figure_corr, ...
    effect_name, stat_val, ...
    win_start, win_end, ...
    primary_figure_test, is_primary_figure_test, ...
    is_significant_raw, is_significant_corr, ...
    figure_stem, figure_png, figure_fig, ...
    'VariableNames', { ...
    'Context', 'Feature', 'Stratum', 'TestType', ...
    'Group1', 'Group2', 'CompareLabel', ...
    'N1_Total', 'N2_Total', 'N1_Finite', 'N2_Finite', ...
    'Mean1', 'SEM1', 'Mean2', 'SEM2', ...
    'pValueRaw', 'pValueCorrected', 'StarsRaw', 'StarsCorrected', ...
    'FigurePValueRaw', 'FigurePValueCorrected', ...
    'EffectSizeName', 'StatValue', ...
    'WindowStartHr', 'WindowEndHr', ...
    'PrimaryFigureTest', 'IsPrimaryFigureTest', ...
    'IsSignificantRaw', 'IsSignificantCorrected', ...
    'FigureStem', 'FigurePNG', 'FigureFIG'});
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

function out = safe_table_string(tbl, i_row, var_name, default_val)
if nargin < 4
    default_val = '';
end

if ~any(strcmp(tbl.Properties.VariableNames, var_name))
    out = default_val;
    return;
end

val = tbl.(var_name)(i_row);

if iscell(val)
    out = char(string(val{1}));
elseif isstring(val)
    out = char(val(1));
elseif iscategorical(val)
    out = char(string(val(1)));
elseif isnumeric(val)
    out = char(string(val(1)));
else
    out = char(string(val));
end
end