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
filename_load = 'CamusSessionsDbBinFeatures-20250218-160837.mat'; % Specify file

fprintf('Loading %s from %s ...\n', filename_load, camus_dir.summary);
load(fullfile(camus_dir.summary, filename_load));

%% Restrict table to valid data: remove empty/invalid rows
mask_invalid = cellfun(@numel, tbl_sub.bin_dts_frame) == 0;
if sum(mask_invalid)
    fprintf('%d sessions to be removed due to no frame timestamps\n', sum(mask_invalid));
    tbl_remove = tbl_sub(mask_invalid, :);
    tbl_sub(mask_invalid, :) = [];
    disp(sortrows(tbl_remove, {'DateSession', 'Cage', 'MouseID'}));
end

% Make sure mouse was found enough
thresh_mouse = 0.9;
num_nan = sum(isnan(vertcat(tbl_sub.bin_MouseCenter_x{:})), 2);
mean_nan = mean(isnan(vertcat(tbl_sub.bin_MouseCenter_x{:})), 2);
mask_invalid = mean_nan > thresh_mouse;
if sum(mask_invalid)
    fprintf('%d sessions to be removed due to mouse being absent >%.2f of the time\n', sum(mask_invalid), thresh_mouse);
    tbl_remove = tbl_sub(mask_invalid, :);
    tbl_sub(mask_invalid, :) = [];
    disp(sortrows(tbl_remove, {'DateSession', 'Cage', 'MouseID'}));
end

% Add Age categories
tbl_sub.AgeRound = round(tbl_sub.Age_moEst_);
[cat_count, cat_edge, cat_temp] = histcounts(tbl_sub.Age_moEst_, [0, 6, 9, 17]);
for i_cat = 1:numel(cat_count)
    tbl_sub.AgeBin(cat_temp == i_cat) = {sprintf('%d-%dmo', cat_edge(i_cat), cat_edge(i_cat+1))};
end

% Convert doses to text
% tbl_sub.DoseText = mat2cell(StringFromVariousDataTypes(tbl_sub.Dose_mg_kg_), ones(size(tbl_sub, 1), 1), 3);

% Make working copy of current version of original table
tbl_db = tbl_sub;

%% Load and Parse planned analyses
file_plan_xls = 'PlannedCamusAnalyses.xlsx';
tbl_plan = readtable(fullfile(camus_dir.analysis, file_plan_xls));
if sum(strcmpi(tbl_plan.Properties.VariableNames, 'FlagSkip'))
    tbl_plan = tbl_plan(tbl_plan.FlagSkip ~= 1, :);
end

% Define what columns should be analyzed/plotted
  % col_bin_data = {'bin_Velocity'};
% col_bin_data = {'bin_Feeding'};
% col_bin_data = {'bin_Drinking'};
% col_bin_data = {'bin_NestPresent'};
% col_bin_data = {'bin_NestletPresentMasked'};
col_bin_data = {'bin_NestLikelihood'}

% col_bin_data = {'bin_Velocity', 'bin_TouchNestlet', 'bin_TouchNest'};
% col_bin_data = {'bin_TouchNestlet', 'bin_TouchNest', 'bin_NestletPresent', 'bin_NestPresent'};
% col_bin_data = {'bin_Velocity', 'bin_NestPresent'};

%% Define bin duration of interest
% Reformat bins if needed
% dur_bin_new = dur_bin;
% dur_bin_new = minutes(1); % To rebin
% dur_bin_new = minutes(10); % To rebin
 dur_bin_new = minutes(30); % To rebin
% dur_bin_new = hours(1); % To rebin
% dur_bin_new = hours(2); % To rebin
% dur_bin_new = hours(4); % To rebin
% dur_bin_new = hours(6); % To rebin

%% Abbreviate fields if needed
% Temporarily abbreviate/shorten text field
tbl_db.SubstanceAbbrev = tbl_db.Substance;
str_shorten = {'LPS', 'Scop', 'Sal'};
for i_short = 1:numel(str_shorten)
    mask_string = startsWith(tbl_db.Substance, str_shorten{i_short});
    tbl_db.SubstanceAbbrev(mask_string) = repmat(str_shorten(i_short), sum(mask_string), 1);
end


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
    if numel(str_analyze)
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
    else
        field_group = {};
    end

    % Plot/Analyze restricted sessions
    str_title = sprintf('Restrict:%s; Group:%s', tbl_plan.RestrictCriteria{i_plan}, tbl_plan.AnalyzeField{i_plan});
    [h_fig, data, x_coords] = CamusSessionsPlotResults(tbl_restrict, field_group, hour_limit, dur_bin, dur_bin_new, str_title, col_bin_data);
    % close(h_fig); % so as not to get too many figures when going through so many planned analyses


end
fprintf('\n');

%% Linear Mixed Effects Model
tbl_lme = table;
i_row = 0;
warning('off', 'MATLAB:table:RowsAddedExistingVars');
for i_mouse = 1:size(data, 1)
    for i_bin = 1:size(data, 2)
        i_row = i_row + 1;
        tbl_lme.Value(i_row) = data(i_mouse, i_bin);
        tbl_lme.Sex{i_row} = tbl_restrict.Sex{i_mouse};
        tbl_lme.MouseID{i_row} = tbl_restrict.MouseID{i_mouse};
        tbl_lme.MouseID{i_row} = tbl_restrict.MouseID{i_mouse};
        tbl_lme.Genotype{i_row} = tbl_restrict.Genotype{i_mouse};
        tbl_lme.Substance{i_row} = tbl_restrict.Substance{i_mouse};
        tbl_lme.Duration(i_row) = x_coords(i_bin);
        tbl_lme.AgeBin{i_row} = tbl_restrict.AgeBin{i_mouse};
        tbl_lme.Day(i_row) = ceil(days(x_coords(i_bin)));
    end
end
tbl_lme.DurMod = mod(tbl_lme.Duration, hours(24));
tbl_lme.LightDark = repmat({'Light'}, size(tbl_lme, 1), 1);
tbl_lme.LightDark(tbl_lme.DurMod < hours(11)) = {'Dark'};
tbl_lme.LightDark(tbl_lme.DurMod >= hours(23)) = {'Dark'};
warning('on', 'MATLAB:table:RowsAddedExistingVars');
 
% Create a categorical variable for Day 1 
tbl_lme.IsDay1 = categorical(tbl_lme.Day == 1, [true, false], {'Day1', 'OtherDays'});

% mdl = fitlme(tbl_lme, 'Value ~ Sex + LightDark + Day + Sex:LightDark:Day + (1|MouseID)')
 % mdl = fitlme(tbl_lme, 'Value ~ Substance + LightDark + Day + (1|MouseID)')
% mdl_sex_interaction = fitlme(tbl_lme, 'Value ~ Sex * (LightDark + Day) + (1|MouseID)');
mdl_interactions = fitlme(tbl_lme, ...
   'Value ~ Genotype * Substance * Day + (1|MouseID)');
% Fit the model with a specific interaction term for Day 1
% %mdl_interactions = fitlme(tbl_lme, ...
    % 'Value ~ Genotype * Substance * IsDay1 + (1|MouseID)');

%% Export to R
writetable(tbl_lme, fullfile(camus_dir.analysis, 'TableLmeForR-SalLPS-TauPS19-6-9mo-NestLikelihood'));
