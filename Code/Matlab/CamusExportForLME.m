function tbl_out = CamusExportForLME(tbl_restrict, field_group, dur_bin, col_bin_data, str_filename)
% CamusExportForLME  Export full session data as long-format CSV for R LME
%
% USAGE (in planned analyses loop, after CamusSessionsPlotResults):
%   tbl_out = CamusExportForLME(tbl_restrict, field_group, dur_bin, col_bin_data, str_filename);
%
% INPUTS:
%   tbl_restrict  - restricted session table (already filtered)
%   field_group   - cell array of grouping fields e.g. {'Genotype','SubAbbrev'}
%   dur_bin       - original bin duration from loaded Db file (duration scalar)
%   col_bin_data  - cell array of bin_ columns e.g. {'bin_Velocity','bin_NestLikelihood'}
%   str_filename  - base string for the output filename
%
% OUTPUT:
%   tbl_out  - long-format table saved as CSV
%   Columns: MouseID, Sex, Genotype, SubAbbrev, [extra field_group cols],
%            AgeBin, Dose_mg_kg_, DoseText, Feature, Time_hr, Value

% Metadata columns to carry through
meta_always = {'MouseID', 'Sex', 'Genotype', 'SubAbbrev', 'AgeBin', 'Dose_mg_kg_', 'DoseText'};
meta_extra  = field_group(~ismember(field_group, meta_always));
meta_cols   = [meta_always, meta_extra];
meta_cols   = meta_cols(ismember(meta_cols, tbl_restrict.Properties.VariableNames));

% Pre-allocate output rows
rows      = {};
col_names = [meta_cols, {'Feature', 'Time_hr', 'Value'}];

for i_sess = 1:size(tbl_restrict, 1)

    sess     = tbl_restrict(i_sess, :);
    bin_dts  = sess.bin_dts_frame{1};
    if isempty(bin_dts), continue; end

    % Time in hours from session start, at bin centre
   time_hr = hours((0:numel(bin_dts)-1)' * dur_bin);

    % Extract metadata for this session once
    meta_vals = cell(1, numel(meta_cols));
    for i_m = 1:numel(meta_cols)
        v = sess.(meta_cols{i_m});
        if iscell(v), meta_vals{i_m} = v{1};
        else,         meta_vals{i_m} = v;
        end
    end

    for i_feat = 1:numel(col_bin_data)
        col = col_bin_data{i_feat};
        if ~ismember(col, sess.Properties.VariableNames), continue; end

        vals = sess.(col){1};
        if isempty(vals) || numel(vals) ~= numel(time_hr), continue; end

        feat_name = regexprep(col, '^bin_', '');

        % One row per bin
        n = numel(time_hr);
        block = [repmat(meta_vals, n, 1), ...
                 repmat({feat_name}, n, 1), ...
                 num2cell(time_hr), ...
                 num2cell(vals(:))];
        rows = [rows; block]; %#ok<AGROW>
    end
end

if isempty(rows)
    warning('CamusExportForLME: no data rows produced.');
    tbl_out = table;
    return;
end

tbl_out = cell2table(rows, 'VariableNames', col_names);

% Force numeric types
for nc = {'Dose_mg_kg_', 'Time_hr', 'Value'}
    if iscell(tbl_out.(nc{1}))
        tbl_out.(nc{1}) = cell2mat(tbl_out.(nc{1}));
    end
end

% Save CSV
safe_name = regexprep(str_filename, '[\\/:*?"<>|; ]+', '_');
csv_path  = fullfile(pwd, sprintf('LME_%s.csv', safe_name));
writetable(tbl_out, csv_path);
fprintf('CamusExportForLME: %d rows -> %s\n', height(tbl_out), csv_path);
end