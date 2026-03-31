function fullfile_csv = CamusExportForGAMM(tbl_restrict, field_group, col_bin_data, ...
    hour_plot, dur_bin, dur_bin_new, str_context, camus_dir)
% CamusExportForGAMM - Export long-format CSV for GAMM analysis in R
%
% USAGE:
%   fullfile_csv = CamusExportForGAMM(tbl_restrict, field_group, col_bin_data, ...
%       hour_plot, dur_bin, dur_bin_new, str_context, camus_dir)
%
% This produces a "tall" table: one row per mouse × time bin × feature.
% R's mgcv::bam() expects this format.
%
% INPUTS:
%   tbl_restrict  - Filtered session table (same as for CamusAUCStats)
%   field_group   - Cell array of grouping fields, e.g. {'Genotype','SubAbbrev'}
%   col_bin_data  - Cell array of bin column names, e.g. {'bin_Velocity','bin_NestLikelihood'}
%   hour_plot     - [start_hr end_hr] time window to export
%   dur_bin       - Original bin duration (e.g. minutes(1))
%   dur_bin_new   - Rebin duration (e.g. minutes(30))
%   str_context   - String label for this analysis (used in filename)
%   camus_dir     - CamusDir() struct (saves to camus_dir.summary/GAMM/)
%
% OUTPUT:
%   fullfile_csv  - Full path to saved CSV file

%% ---- Setup ----
n_sessions = height(tbl_restrict);
n_features = numel(col_bin_data);
rebin_factor = max(1, round(dur_bin_new / dur_bin));

% Time axis helper
example_dts = tbl_restrict.bin_dts_frame{1};
if isduration(example_dts)
    get_hours = @(x) hours(x);
else
    get_hours = @(x) hours(x - x(1));
end

% Clean feature names
feat_names = cell(n_features, 1);
for i_f = 1:n_features
    feat_names{i_f} = strrep(col_bin_data{i_f}, 'bin_', '');
end

%% ---- Identify which metadata columns to export ----
% Always export these if present
meta_fields_always = {'MouseID', 'Sex', 'Age_moEst_', 'AgeBin', 'Cage', ...
    'Strain', 'DateSession', 'Dose_mg_kg_', 'DoseText'};
% Also export the grouping fields
meta_fields = unique([meta_fields_always, field_group(:)'], 'stable');
% Filter to only fields that exist in the table
meta_fields = meta_fields(cellfun(@(f) any(strcmpi(tbl_restrict.Properties.VariableNames, f)), meta_fields));

%% ---- Build long table ----
% Pre-allocate with cell arrays, convert to table at end
% Estimate max rows: n_sessions * max_bins * n_features
max_bins_est = 300; % generous estimate
max_rows = n_sessions * max_bins_est * n_features;

% Preallocate storage
col_session_idx = zeros(max_rows, 1);
col_time_hr = zeros(max_rows, 1);
col_time_of_day_hr = zeros(max_rows, 1);  % Circadian position (mod 24 of time since session start;
                                          % works correctly if all sessions start at same time
                                          % relative to light cycle)
col_feature = cell(max_rows, 1);
col_value = zeros(max_rows, 1);
meta_vals = cell(numel(meta_fields), 1);
for i_m = 1:numel(meta_fields)
    meta_vals{i_m} = cell(max_rows, 1);
end

row = 0;

for i_sess = 1:n_sessions
    dts_raw = tbl_restrict.bin_dts_frame{i_sess};
    if isempty(dts_raw); continue; end

    t_hr_raw = get_hours(dts_raw(:));

    % Get metadata for this session (once per session)
    meta_this = cell(numel(meta_fields), 1);
    for i_m = 1:numel(meta_fields)
        val = tbl_restrict.(meta_fields{i_m})(i_sess);
        if iscell(val)
            meta_this{i_m} = char(string(val{1}));
        elseif isstring(val)
            meta_this{i_m} = char(val);
        elseif isnumeric(val)
            meta_this{i_m} = num2str(val);
        elseif iscategorical(val)
            meta_this{i_m} = char(val);
        else
            meta_this{i_m} = char(string(val));
        end
    end

    for i_feat = 1:n_features
        data_raw = tbl_restrict.(col_bin_data{i_feat}){i_sess};
        if isempty(data_raw); continue; end

        data_vec = data_raw(:);
        t_hr = t_hr_raw;

        % Rebin
        if rebin_factor > 1
            n_trim = floor(numel(data_vec) / rebin_factor) * rebin_factor;
            data_rebin = nanmean(reshape(data_vec(1:n_trim), rebin_factor, []), 1)';
            t_rebin = mean(reshape(t_hr(1:n_trim), rebin_factor, []), 1)';
        else
            data_rebin = data_vec;
            t_rebin = t_hr;
        end

        % Time window mask
        mask_w = t_rebin >= hour_plot(1) & t_rebin < hour_plot(2);
        t_w = t_rebin(mask_w);
        d_w = data_rebin(mask_w);

        n_bins = numel(t_w);
        if n_bins == 0; continue; end

        % Grow buffers if needed
        if row + n_bins > max_rows
            grow_by = max(max_rows, n_bins);  % At least double
            max_rows = max_rows + grow_by;
            col_session_idx(end+1:max_rows) = 0;
            col_time_hr(end+1:max_rows) = 0;
            col_time_of_day_hr(end+1:max_rows) = 0;
            col_feature(end+1:max_rows) = {''};
            col_value(end+1:max_rows) = 0;
            for i_m_grow = 1:numel(meta_fields)
                meta_vals{i_m_grow}(end+1:max_rows) = {''};
            end
        end

        idx = row + (1:n_bins);
        col_session_idx(idx) = i_sess;
        col_time_hr(idx) = t_w;
        col_time_of_day_hr(idx) = mod(t_w, 24);  % Circadian position
        col_feature(idx) = repmat(feat_names(i_feat), n_bins, 1);
        col_value(idx) = d_w;

        for i_m = 1:numel(meta_fields)
            meta_vals{i_m}(idx) = repmat({meta_this{i_m}}, n_bins, 1);
        end

        row = row + n_bins;
    end

    if mod(i_sess, 50) == 0
        fprintf('  Export progress: %d/%d sessions\n', i_sess, n_sessions);
    end
end

% Trim to actual size
col_session_idx = col_session_idx(1:row);
col_time_hr = col_time_hr(1:row);
col_time_of_day_hr = col_time_of_day_hr(1:row);
col_feature = col_feature(1:row);
col_value = col_value(1:row);
for i_m = 1:numel(meta_fields)
    meta_vals{i_m} = meta_vals{i_m}(1:row);
end

%% ---- Assemble table ----
tbl_long = table;
tbl_long.SessionIdx = col_session_idx;
for i_m = 1:numel(meta_fields)
    % Clean field name for R compatibility
    field_clean = strrep(meta_fields{i_m}, '(', '');
    field_clean = strrep(field_clean, ')', '');
    field_clean = strrep(field_clean, ' ', '_');
    tbl_long.(field_clean) = meta_vals{i_m};
end
tbl_long.Time_hr = col_time_hr;
tbl_long.TimeOfDay_hr = col_time_of_day_hr;
tbl_long.Feature = col_feature;
tbl_long.Value = col_value;

%% ---- Save ----
% Create GAMM subfolder if needed
dir_gamm = fullfile(camus_dir.summary, 'GAMM');
if ~exist(dir_gamm, 'dir')
    mkdir(dir_gamm);
end

% Clean context string for filename
str_clean = regexprep(str_context, '[^a-zA-Z0-9]', '_');
str_clean = regexprep(str_clean, '_{2,}', '_');  % Collapse multiple underscores
if numel(str_clean) > 80
    str_clean = str_clean(1:80);
end

csv_filename = sprintf('GAMM_%s_%s.csv', str_clean, datestr(now, 'yyyymmdd-HHMMSS'));
fullfile_csv = fullfile(dir_gamm, csv_filename);

fprintf('Writing %d rows to %s ...\n', row, fullfile_csv);
writetable(tbl_long, fullfile_csv);
fprintf('Done. File size: %.1f MB\n', dir(fullfile_csv).bytes / 1e6);

end