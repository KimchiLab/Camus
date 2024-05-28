%% PATHs: Go to script/code folder (vs temporarily add to path)
cd(fileparts(matlab.desktop.editor.getActiveFilename)); % Go to script directory/folder
camus_dir = CamusDir();

%% Load appropriate merged database file
file_log = 'CamusSessionsDbBinFeaturesLog.csv';
fullfile_log = fullfile(camus_dir.summary, file_log);
if exist(fullfile_log, 'file')
    opts = detectImportOptions(fullfile_log);
    opts.VariableTypes = repmat({'char'}, 1, size(opts.VariableTypes, 2));
    tbl_log = readtable(fullfile_log, opts);
end

% Choose which file to load
% filename_load = tbl_log.Filename{end}; % Loads last merged file
filename_load = 'CamusSessionsDbBinFeatures-20240528-105223.mat'; % Specify file

fprintf('Loading %s from %s ...\n', filename_load, camus_dir.summary);
load(fullfile(camus_dir.summary, filename_load));

% Restrict table to valid data: remove empty/invalid rows
mask_valid = cellfun(@numel, tbl_sub.bin_dts_frame) > 0;
tbl_sub = tbl_sub(mask_valid, :);

% Add Age categories
tbl_sub.AgeRound = round(tbl_sub.Age_moEst_);
[cat_count, cat_edge, cat_temp] = histcounts(tbl_sub.Age_moEst_, [0, 5, 8, 24]);
for i_cat = 1:numel(cat_count)
    tbl_sub.AgeBin(cat_temp == i_cat) = {sprintf('%d-%dmo', cat_edge(i_cat), cat_edge(i_cat+1))};
end

% Convert doses to text
tbl_sub.DoseText = mat2cell(StringFromVariousDataTypes(tbl_sub.Dose_mg_kg_), ones(size(tbl_sub, 1), 1), 3);

% Save copy of original table
tbl_db = tbl_sub;

%% Load and Parse planned analyses
file_plan_xls = 'PlannedCamusAnalyses.xlsx';
tbl_plan = readtable(fullfile(camus_dir.analysis, file_plan_xls));
if sum(strcmpi(tbl_plan.Properties.VariableNames, 'FlagSkip'))
    tbl_plan = tbl_plan(tbl_plan.FlagSkip ~= 1, :);
end

% Define what columns should be analyzed/plotted
col_bin_data = {'bin_Velocity'};

%% Define bin duration of interest
% Reformat bins if needed
% dur_bin_new = dur_bin;
% dur_bin_new = minutes(1); % To rebin
dur_bin_new = minutes(10); % To rebin
% dur_bin_new = minutes(30); % To rebin
% dur_bin_new = hours(1); % To rebin
% dur_bin_new = hours(2); % To rebin
% dur_bin_new = hours(4); % To rebin
% dur_bin_new = hours(6); % To rebin


%% Go through each planned analysis
for i_plan = 1:size(tbl_plan, 1)
    % Restrict sessions
    str_restrict_criteria = tbl_plan.RestrictCriteria{i_plan};
    idx_equal = find(str_restrict_criteria == '=');
    idx_semicolon = find(str_restrict_criteria == ';');
    if numel(idx_semicolon) < numel(idx_equal)
        idx_semicolon(end+1) = numel(str_restrict_criteria) + 1;
    end
    idx_semicolon = [0, idx_semicolon];

    mask = true(size(tbl_db, 1), 1);
    fprintf('\nPlan %d/%d\n', i_plan, size(tbl_plan, 1));
    fprintf('Pre-restrict: %d sessions\n', sum(mask));
    for i_crit = 1:numel(idx_equal)
        restrict_field = str_restrict_criteria(idx_semicolon(i_crit)+1 : idx_equal(i_crit)-1);
        str_value = str_restrict_criteria(idx_equal(i_crit)+1 : idx_semicolon(i_crit+1)-1);
        idx_comma = find(str_value == ',');
        if numel(idx_comma)==0 || idx_comma(end) < numel(str_value)
            idx_comma(end+1) = numel(str_value)+1;
        end
        idx_comma = [0, idx_comma];
        % OR logic within all possible field values
        mask_field_restrict = false(size(tbl_db, 1), 1);
        for i_value = 1:numel(idx_comma)-1
            restrict_value = str_value(idx_comma(i_value)+1:idx_comma(i_value+1)-1);
            if isnumeric(tbl_db.(restrict_field))
                mask_temp_value = tbl_db.(restrict_field) == str2double(restrict_value);
            else
                mask_temp_value = startsWith(tbl_db.(restrict_field), restrict_value);
            end
            fprintf('Restrict Field=%s, Value(s)=%s: %d sessions\n', restrict_field, restrict_value, sum(mask_temp_value));
            mask_field_restrict = mask_field_restrict | mask_temp_value;
        end
        % AND logic between fields
        mask = mask & mask_field_restrict;
    end
    fprintf('Post-restrict: %d sessions\n', sum(mask));
    tbl_restrict = tbl_db(mask, :);

    % Parse fields to analyze
    str_analyze = tbl_plan.AnalyzeField{i_plan};
    idx_comma = find(str_analyze == ',');
    if numel(idx_comma)==0 || idx_comma(end) < numel(str_analyze)
        idx_comma(end+1) = numel(str_analyze)+1;
    end
    idx_comma = [0, idx_comma];
    field_group = cell(numel(idx_comma)-1, 1);
    for i_field = 1:numel(idx_comma)-1
        field_group{i_field} = str_analyze(idx_comma(i_field)+1:idx_comma(i_field+1)-1);
    end
    fprintf('Field Analyze: %s\n', field_group{:});

    % Plot/Analyze restricted sessions
    str_title = sprintf('Restrict:%s; Group:%s', tbl_plan.RestrictCriteria{i_plan}, tbl_plan.AnalyzeField{i_plan});
    h_fig = CamusSessionsPlotResults(tbl_restrict, field_group, hour_limit, dur_bin, dur_bin_new, str_title, col_bin_data);
    close(h_fig); % so as not to get too many figures when going through so many planned analyses
end
fprintf('\n');

