function [tbl_auc, tbl_stats] = CamusAUCStats(tbl_restrict, field_group, col_bin_data, hour_auc, dur_bin, dur_bin_new, str_context)
% CamusAUCStats - Compute AUC over a time window, stratify, and run stats
%
% USAGE:
%   tbl_auc = CamusAUCStats(tbl_restrict, field_group, col_bin_data, hour_auc, dur_bin, dur_bin_new, str_context)
%
% INPUTS:
%   tbl_restrict  - Table of sessions (already filtered by PlannedAnalyses criteria)
%   field_group   - Cell array of grouping field(s), e.g. {'Genotype','SubAbbrev'}
%                   LAST field  = comparison variable (e.g. SubAbbrev -> Sal vs LPS)
%                   EARLIER fields = stratification (e.g. Genotype -> run stats within each)
%                   Single field = no stratification, just compare groups directly
%   col_bin_data  - Cell array of bin column names, e.g. {'bin_Velocity', 'bin_NestLikelihood'}
%   hour_auc      - [start_hr end_hr] for AUC window, e.g. [0 6] or [0 24]
%   dur_bin       - Duration of original bins (from saved .mat), e.g. minutes(1)
%   dur_bin_new   - Duration to rebin to before AUC, e.g. minutes(30)
%   str_context   - (Optional) string printed as header context
%
% LOGIC for field_group = {'Genotype', 'SubAbbrev'}:
%   For each unique Genotype (e.g. WT, PS19):
%     Compare SubAbbrev groups (e.g. Sal vs LPS) with rank-sum or KW
%   Then: 2-way ANOVA interaction test (Genotype x SubAbbrev) if 2+ strata
%
% STATS:
%   2 groups:  Wilcoxon rank-sum + rank-biserial r + t-test (ref)
%   3+ groups: Kruskal-Wallis + post-hoc pairwise (Bonferroni)
%   Interaction: 2-way ANOVA (unbalanced) on AUC
%
% OUTPUTS:
%   tbl_auc   - Table: one row per session, AUC values per feature + grouping + MouseID
%   tbl_stats - Table: one row per statistical test performed, with columns:
%               Context, Feature, Stratum, TestType, Group1, Group2,
%               N1, N2, Mean1, SEM1, Mean2, SEM2,
%               pValue, pCorrected, EffectSize, EffectSizeName,
%               H_or_F, StarStr, WindowStart, WindowEnd

if nargin < 7 || isempty(str_context)
    str_context = '';
end

%% ---- Parse field roles ----
if isempty(field_group)
    error('field_group must have at least one grouping variable');
end
field_compare = field_group{end};       % e.g. SubAbbrev
if numel(field_group) > 1
    field_strata = field_group(1:end-1); % e.g. {'Genotype'}
else
    field_strata = {};
end

%% ---- Time axis ----
example_dts = tbl_restrict.bin_dts_frame{1};
if isduration(example_dts)
    get_hours = @(x) hours(x);
else
    get_hours = @(x) hours(x - x(1));
end
rebin_factor = max(1, round(dur_bin_new / dur_bin));

%% ---- Compute AUC per session per feature ----
n_sessions = height(tbl_restrict);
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

        % Rebin
        if rebin_factor > 1
            n_trim = floor(numel(data_vec) / rebin_factor) * rebin_factor;
            data_rebin = nanmean(reshape(data_vec(1:n_trim), rebin_factor, []), 1)';
            t_rebin = mean(reshape(t_hr(1:n_trim), rebin_factor, []), 1)';
        else
            data_rebin = data_vec;
            t_rebin = t_hr;
        end

        % AUC window
        mask_w = t_rebin >= hour_auc(1) & t_rebin < hour_auc(2);
        t_w = t_rebin(mask_w);
        d_w = data_rebin(mask_w);
        valid = ~isnan(d_w);
        if sum(valid) >= 2
            auc_mat(i_sess, i_feat) = trapz(t_w(valid), d_w(valid));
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
        strata_labels_all = strcat(strata_parts(:,1), repmat({' | '}, n_sessions, 1), strata_parts(:,2));
        for i_s = 3:size(strata_parts, 2)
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
stats_rows = {};  % Will collect rows as cell arrays, convert to table at end

%% ---- Print header ----
fprintf('\n');
fprintf('================================================================================\n');
fprintf('AUC STATS: %s\n', str_context);
fprintf('Window: [%g, %g) hr | Rebin: %s -> %s | N = %d sessions\n', ...
    hour_auc(1), hour_auc(2), string(dur_bin), string(dur_bin_new), n_sessions);
if ~isempty(field_strata)
    fprintf('Stratify by: %s | Compare: %s (%s)\n', strjoin(field_strata, ', '), ...
        field_compare, strjoin(compare_labels, ' vs '));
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

        % Collect per-comparison-group data within this stratum
        group_data = cell(n_compare, 1);
        group_n = zeros(n_compare, 1);
        group_mean = NaN(n_compare, 1);
        group_sem = NaN(n_compare, 1);
        for i_g = 1:n_compare
            mask_g = mask_strat & strcmp(groups_compare, compare_labels{i_g});
            group_data{i_g} = auc_vals(mask_g);
            n_val = sum(~isnan(group_data{i_g}));
            group_n(i_g) = n_val;
            group_mean(i_g) = nanmean(group_data{i_g});
            group_sem(i_g) = nanstd(group_data{i_g}) / sqrt(max(1, n_val));
            fprintf('    %-25s  N=%3d (valid=%3d)  Mean=%10.4f  SEM=%8.4f\n', ...
                compare_labels{i_g}, numel(group_data{i_g}), n_val, group_mean(i_g), group_sem(i_g));
        end

        % Run appropriate test
        n_valid_per_group = cellfun(@(x) sum(~isnan(x)), group_data);
        if n_compare == 2
            if min(n_valid_per_group) < 2
                fprintf('    ** Skipped: one or both groups have <2 valid observations (%s)\n', ...
                    strjoin(arrayfun(@(n) sprintf('%d', n), n_valid_per_group, 'UniformOutput', false), ', '));
                stats_rows{end+1} = make_row(str_context, auc_names{i_feat}, strat_name, ...
                    'Skipped', compare_labels{1}, compare_labels{2}, ...
                    group_n(1), group_n(2), group_mean(1), group_sem(1), group_mean(2), group_sem(2), ...
                    NaN, NaN, NaN, '', NaN, 'n/a', hour_auc(1), hour_auc(2)); %#ok<AGROW>
            else
                [p_rs, ~, stats_rs] = ranksum(group_data{1}, group_data{2});
                n1 = n_valid_per_group(1);
                n2 = n_valid_per_group(2);
                if isfield(stats_rs, 'ranksum') && n1 > 0 && n2 > 0
                    U = stats_rs.ranksum - n1*(n1+1)/2;
                    r_rb = 1 - (2*U)/(n1*n2);
                else
                    r_rb = NaN;
                end
                [~, p_tt] = ttest2(group_data{1}, group_data{2});
                fprintf('    Rank-sum: p=%.4f %s | r=%.3f | t-test: p=%.4f\n', ...
                    p_rs, p2star(p_rs), r_rb, p_tt);

                % Store rank-sum row
                stats_rows{end+1} = make_row(str_context, auc_names{i_feat}, strat_name, ...
                    'RankSum', compare_labels{1}, compare_labels{2}, ...
                    group_n(1), group_n(2), group_mean(1), group_sem(1), group_mean(2), group_sem(2), ...
                    p_rs, NaN, r_rb, 'rank_biserial_r', NaN, p2star(p_rs), hour_auc(1), hour_auc(2)); %#ok<AGROW>
                % Store t-test row
                stats_rows{end+1} = make_row(str_context, auc_names{i_feat}, strat_name, ...
                    'ttest2', compare_labels{1}, compare_labels{2}, ...
                    group_n(1), group_n(2), group_mean(1), group_sem(1), group_mean(2), group_sem(2), ...
                    p_tt, NaN, NaN, '', NaN, p2star(p_tt), hour_auc(1), hour_auc(2)); %#ok<AGROW>
            end

        elseif n_compare >= 3
            all_d = vertcat(group_data{:});
            all_g = [];
            for i_g = 1:n_compare
                all_g = [all_g; repmat(i_g, numel(group_data{i_g}), 1)]; %#ok<AGROW>
            end
            v = ~isnan(all_d);
            if sum(v) > n_compare
                [p_kw, tbl_kw, ~] = kruskalwallis(all_d(v), all_g(v), 'off');
                H = tbl_kw{2,5};
                eta2 = (H - n_compare + 1) / (sum(v) - n_compare);
                fprintf('    Kruskal-Wallis: p=%.4f %s | H=%.2f | eta2=%.3f\n', p_kw, p2star(p_kw), H, eta2);

                % Store KW omnibus row
                stats_rows{end+1} = make_row(str_context, auc_names{i_feat}, strat_name, ...
                    'KruskalWallis', strjoin(compare_labels, ' vs '), '', ...
                    sum(n_valid_per_group), NaN, NaN, NaN, NaN, NaN, ...
                    p_kw, NaN, eta2, 'eta2', H, p2star(p_kw), hour_auc(1), hour_auc(2)); %#ok<AGROW>

                % Post-hoc pairwise
                n_pairs = n_compare*(n_compare-1)/2;
                for i_a = 1:n_compare
                    for i_b = (i_a+1):n_compare
                        if n_valid_per_group(i_a) >= 2 && n_valid_per_group(i_b) >= 2
                            [p_pair,~,~] = ranksum(group_data{i_a}, group_data{i_b});
                            p_corr = min(1, p_pair * n_pairs);
                            fprintf('      %s vs %s: p_raw=%.4f p_corr=%.4f %s\n', ...
                                compare_labels{i_a}, compare_labels{i_b}, p_pair, p_corr, p2star(p_corr));

                            stats_rows{end+1} = make_row(str_context, auc_names{i_feat}, strat_name, ...
                                'KW_PostHoc', compare_labels{i_a}, compare_labels{i_b}, ...
                                n_valid_per_group(i_a), n_valid_per_group(i_b), ...
                                group_mean(i_a), group_sem(i_a), group_mean(i_b), group_sem(i_b), ...
                                p_pair, p_corr, NaN, '', NaN, p2star(p_corr), hour_auc(1), hour_auc(2)); %#ok<AGROW>
                        else
                            fprintf('      %s vs %s: skipped (<2 valid obs)\n', ...
                                compare_labels{i_a}, compare_labels{i_b});
                        end
                    end
                end
            else
                fprintf('    Too few valid observations for KW test.\n');
            end
        else
            fprintf('    Only 1 group in this stratum — no comparison.\n');
        end
    end

    % ---- Interaction test across strata (if >1 stratum and 2+ compare groups) ----
    if numel(strata_unique) > 1 && n_compare >= 2
        fprintf('\n  -- Interaction: %s x %s (2-way ANOVA) --\n', ...
            strjoin(field_strata, ','), field_compare);
        try
            y = auc_vals;
            g_strat = strata_labels_all;
            g_comp = groups_compare;
            v = ~isnan(y);
            if sum(v) > 4
                [~, tbl_anova] = anovan(y(v), {g_strat(v), g_comp(v)}, ...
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
                    NaN, NaN, NaN, NaN, NaN, NaN, ...
                    p_strat, NaN, NaN, '', F_strat, p2star(p_strat), hour_auc(1), hour_auc(2)); %#ok<AGROW>
                stats_rows{end+1} = make_row(str_context, auc_names{i_feat}, 'ANOVA_MainEffect', ...
                    'ANOVA2_Compare', field_compare, '', ...
                    NaN, NaN, NaN, NaN, NaN, NaN, ...
                    p_comp, NaN, NaN, '', F_comp, p2star(p_comp), hour_auc(1), hour_auc(2)); %#ok<AGROW>
                stats_rows{end+1} = make_row(str_context, auc_names{i_feat}, 'ANOVA_Interaction', ...
                    'ANOVA2_Interaction', [strat_label ' x ' field_compare], '', ...
                    NaN, NaN, NaN, NaN, NaN, NaN, ...
                    p_inter, NaN, NaN, '', F_inter, p2star(p_inter), hour_auc(1), hour_auc(2)); %#ok<AGROW>
            else
                fprintf('    Too few observations for 2-way ANOVA.\n');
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

%% ======== Row builder ========
function row = make_row(context, feature, stratum, test_type, group1, group2, ...
    n1, n2, mean1, sem1, mean2, sem2, p_val, p_corr, effect_size, effect_name, stat_val, star_str, win_start, win_end)

    row = table( ...
        {context}, {feature}, {stratum}, {test_type}, ...
        {group1}, {group2}, ...
        n1, n2, mean1, sem1, mean2, sem2, ...
        p_val, p_corr, effect_size, {effect_name}, stat_val, {star_str}, ...
        win_start, win_end, ...
        'VariableNames', { ...
        'Context', 'Feature', 'Stratum', 'TestType', ...
        'Group1', 'Group2', ...
        'N1', 'N2', 'Mean1', 'SEM1', 'Mean2', 'SEM2', ...
        'pValue', 'pCorrected', 'EffectSize', 'EffectSizeName', 'StatValue', 'Stars', ...
        'WindowStartHr', 'WindowEndHr'});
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