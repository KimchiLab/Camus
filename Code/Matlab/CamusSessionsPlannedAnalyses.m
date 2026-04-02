%% PATHs: Go to script/code folder (vs temporarily add to path)
% Get Path of current script, which should be in a GitHub folder
filePath = matlab.desktop.editor.getActiveFilename;
[str_match, idx_start, idx_end] = regexpi(filePath, 'GitHub', 'match');
github_dir = filePath(1:idx_end);
% Add path across Windows or Mac formatting
addpath(fullfile(github_dir, 'Camus', 'Code', 'Matlab')); % Location of OpBoxPhysCamus Repo
addpath(fullfile(github_dir, 'OpBoxPhysCamus', 'Code', 'Analysis')); % Location of OpBoxPhysCamus Repo
addpath(fullfile(github_dir, 'KimchiLabUtil', 'Matlab', 'Plot')); % Plotting scripts
addpath(fullfile(github_dir, 'KimchiLabUtil', 'Matlab', 'Plot', 'cmap')); % Plotting scripts
% dir_script = cd(fileparts(matlab.desktop.editor.getActiveFilename)); % Go to script directory/folder
% dir_github = fullfile(dir_script, '..', '..', '..');
% addpath(fullfile(dir_github, 'KimchiLabUtil', 'Matlab', 'Plot'));
% addpath(fullfile(dir_github, 'KimchiLabUtil', 'Matlab', 'Plot', 'cmap'));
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
% filename_load = ''; % Specify file 
% filename_load = 'CamusSessionsDbBinFeatures-20250102-115308.mat'; % None sessions all for Camus 
% filename_load = 'CamusSessionsDbBinFeatures-20241217-091548.mat'; % All dark sessions to date
% filename_load = 'CamusSessionsDbBinFeatures-20250217-081941.mat'; % Tau mice: but there are error's in this file in terms of assigned injection dates?!
% filename_load = 'CamusSessionsDbBinFeatures-20250218-160837.mat'; % All nonsurgery mice up to this date: for tau analyses
% filename_load = 'CamusSessionsDbBinFeatures-20250224-140424.mat'; % All nonsurgery mice up to this date: for LPS Dose response
% filename_load = 'CamusSessionsDbBinFeatures-20250311-204707.mat'; % All nonsurgery mice up to this date: for initial widefield checks
% filename_load = 'CamusSessionsDbBinFeatures-20250320-144420.mat'; % Tau PS19 till date
% filename_load = 'CamusSessionsDbBinFeatures-20250415-122335.mat';
% filename_load = 'CamusSessionsDbBinFeatures-20250424-152520.mat'; % Vincent cfos 5xFAD / WT x LPS/sal cohort
% filename_load = 'CamusSessionsDbBinFeatures-20250508-151557.mat'; % all sessions to date with tau as F1 or F2
% filename_load = 'CamusSessionsDbBinFeatures-20250522-160701.mat'; % all sessions to date with tau as F1 or F2
% filename_load = 'CamusSessionsDbBinFeatures-20251010-034705.mat'; % all sessions to date with tau congenics, but missing a few error sessions
% filename_load = 'CamusSessionsDbBinFeatures-20251105-143416.mat'; % all sessions to date 
%  filename_load = 'CamusSessionsDbBinFeatures-20251224-000212.mat'; % all sessions to date (end 2025)
% filename_load = 'CamusSessionsDbBinFeatures-20250128-175730.mat'; % Awatramani Lab 
% filename_load = 'CamusSessionsDbBinFeatures-20260211-094908.mat'; % Kimchi Lab to this point (early 2026)
filename_load = 'CamusSessionsDbBinFeatures-20260401-191431.mat'; % Kimchi Lab to 2026/04/01, currently all planned

tic;
fprintf('Loading %s from %s ...\n', filename_load, camus_dir.summary);
load(fullfile(camus_dir.summary, filename_load));
toc;

%% Restrict table to valid data: remove empty/invalid rows
mask_invalid = cellfun(@numel, tbl_sub.bin_dts_frame) == 0;
idx_notes = find(strcmpi('Notes', tbl_sub.Properties.VariableNames));
if sum(mask_invalid)
    fprintf('%d sessions to be removed due to no frame timestamps\n', sum(mask_invalid));
    tbl_remove = tbl_sub(mask_invalid, :);
    tbl_sub(mask_invalid, :) = [];
    disp(sortrows(tbl_remove(:, 1:idx_notes), {'DateSession', 'Cage', 'MouseID'}));
end

% Make sure mouse was found enough
thresh_mouse = 0.9;
% thresh_mouse = 1;
num_nan = sum(isnan(vertcat(tbl_sub.bin_MouseCenter_x{:})), 2);
mean_nan = mean(isnan(vertcat(tbl_sub.bin_MouseCenter_x{:})), 2);
mask_invalid = mean_nan > thresh_mouse;
if sum(mask_invalid)
    fprintf('%d sessions to be removed due to mouse being absent >%.2f of the time\n', sum(mask_invalid), thresh_mouse);
    tbl_remove = tbl_sub(mask_invalid, :);
    tbl_sub(mask_invalid, :) = [];
    disp(sortrows(tbl_remove(:, 1:idx_notes), {'DateSession', 'Cage', 'MouseID'}));
end

% Add Age categories
tbl_sub.AgeRound = round(tbl_sub.Age_moEst_);
[cat_count, cat_edge, cat_temp] = histcounts(tbl_sub.Age_moEst_, [0, 6, 12, 18, 24]);
% [cat_count, cat_edge, cat_temp] = histcounts(tbl_sub.Age_moEst_, [0, 6, 9, 18]);
% [cat_count, cat_edge, cat_temp] = histcounts(tbl_sub.Age_moEst_, [3, 6, 9, 15]);
% [cat_count, cat_edge, cat_temp] = histcounts(tbl_sub.Age_moEst_, [2, 7, 12]);
tbl_sub.AgeBin = repmat("", size(tbl_sub, 1), 1);
for i_cat = 1:numel(cat_count)
    tbl_sub.AgeBin(cat_temp == i_cat) = {sprintf('%2d-%2dmo', cat_edge(i_cat), cat_edge(i_cat+1))};
end

% Convert doses to text
tbl_sub.DoseText = mat2cell(StringFromVariousDataTypes(tbl_sub.Dose_mg_kg_), ones(size(tbl_sub, 1), 1), size(StringFromVariousDataTypes(tbl_sub.Dose_mg_kg_), 2));

% Make working copy of current version of original table
tbl_db = tbl_sub;

%% Remove some sessions/sustances we don't analyze currently
cell_target = {'?', 'Surgery', 'EEG', 'BupER'};
for i_target = 1:numel(cell_target)
    str_target = cell_target{i_target};
    mask_invalid = contains(tbl_db.Substance, str_target, 'IgnoreCase', true);
    if sum(mask_invalid)
        fprintf('%d sessions to be removed due to %s in Substance\n', sum(mask_invalid), str_target);
        tbl_remove = tbl_db(mask_invalid, :);
        tbl_db(mask_invalid, :) = [];
        disp(sortrows(tbl_remove(:, 1:idx_notes), {'DateSession', 'Cage', 'MouseID'}));
    end
end

%% Define what columns should be analyzed/plotted
% col_bin_data = {'bin_Velocity'};
% col_bin_data = {'bin_Velocity', 'bin_TouchNestlet', 'bin_TouchNest'};
% col_bin_data = {'bin_Velocity','bin_TouchNestlet', 'bin_TouchNest', 'bin_NestletPresent', 'bin_NestPresent', 'bin_NestArea', 'bin_Feeding', 'bin_Drinking'};
% {'dts_frame', 'MouseCenter_x', 'MouseCenter_y', 'Velocity', ...
%     'Rearing', 'Feeding', 'Drinking', ...
%     'NestletPresent', 'NestletLikelihood', 'Nestlet_x ', 'Nestlet_y', 'NestletVelocity', 'TouchNestlet', ...
%     'NestPresent', 'NestPresentNumPoint', 'NestLikelihood', 'NestVelocity', 'TouchNest', ...
%     'NestCircle_x', 'NestCircle_y', 'NestCircleDiam', 'NestCircleArea', ...
%     'NestEllipseMaxDiam', 'NestEllipseArea', ...
%     'Thigmotaxis'}
% col_bin_data = tbl_bin.Properties.VariableNames;
% col_bin_data(strcmpi(col_bin_data, 'bin_dts_frame')) = [];
% col_bin_data = {'bin_NestCircleArea'};
col_bin_data = {
    % 'bin_MouseCenter_x'
    % 'bin_MouseCenter_y'
    'bin_Velocity'
    % 'bin_Feeding'            
    % 'bin_Drinking'           
    % 'bin_NestletPresent'   
    % 'bin_NestletLikelihood'
    'bin_NestletPresentMasked'
    % 'bin_NestletVelocityMasked'
    % 'bin_TouchNestletMasked'       
    % 'bin_NestPresent'        
    'bin_NestLikelihood'     
    % 'bin_TouchNest'          
    % 'bin_DistHeadToNestlet'
    % 'bin_DistHeadToNestletMasked'
    % 'bin_DistHeadToNest'
    % 'bin_DistBodyToNest'
};

%% Define bin duration of interest
% Reformat bins if needed: Only applies if nothing specified in PlannedAnalysis spreadsheet
% dur_bin_new = dur_bin;
% dur_bin_new = minutes(1); % To rebin
% dur_bin_new = minutes(10); % To rebin
dur_bin_new = minutes(30); % To rebin
% dur_bin_new = hours(1); % To rebin
% dur_bin_new = hours(2); % To rebin
% dur_bin_new = hours(4); % To rebin
% dur_bin_new = hours(6); % To rebin

%% Abbreviate fields if needed
tbl_db.SubAbbrev = tbl_db.Substance;

% Temporarily abbreviate/shorten text field
str_remove = {'cfos'};
for i_remove = 1:numel(str_remove)
    tbl_db.SubAbbrev = replace(tbl_db.SubAbbrev, str_remove{i_remove}, '');
end

% Temporarily abbreviate/shorten text field
str_shorten = {'LPS', 'Scop', 'Sal', 'Poly I:C', 'cfosLPS', 'cfosSal'};
for i_short = 1:numel(str_shorten)
    mask_string = startsWith(tbl_db.SubAbbrev, str_shorten{i_short}, 'IgnoreCase', true);
    tbl_db.SubAbbrev(mask_string) = repmat(str_shorten(i_short), sum(mask_string), 1);
end

% %% Create global tall table for possible Linear Mixed Effects Model in R
% tbl_lme = table;
% i_row = 0;
% warning('off', 'MATLAB:table:RowsAddedExistingVars');
% for i_mouse = 1:size(data, 1)
%     for i_bin = 1:size(data, 2)
%         i_row = i_row + 1;
%         tbl_lme.Value(i_row) = data(i_mouse, i_bin);
%         tbl_lme.Sex{i_row} = tbl_restrict.Sex{i_mouse};
%         tbl_lme.MouseID{i_row} = tbl_restrict.MouseID{i_mouse};
%         tbl_lme.MouseID{i_row} = tbl_restrict.MouseID{i_mouse};
%         % tbl_lme.Genotype{i_row} = tbl_restrict.Genotype{i_mouse};
%         % tbl_lme.Substance{i_row} = tbl_restrict.Substance{i_mouse};
%         tbl_lme.Duration(i_row) = x_coords(i_bin);
%         tbl_lme.Day(i_row) = ceil(days(x_coords(i_bin)));
%     end
% end
% tbl_lme.DurMod = mod(tbl_lme.Duration, hours(24));
% tbl_lme.LightDark = repmat({'Light'}, size(tbl_lme, 1), 1);
% tbl_lme.LightDark(tbl_lme.DurMod < hours(11)) = {'Dark'};
% tbl_lme.LightDark(tbl_lme.DurMod >= hours(23)) = {'Dark'};
% warning('on', 'MATLAB:table:RowsAddedExistingVars');

%% Load and Parse planned analyses
% file_plan_xls = 'PlannedCamusAnalyses.xlsx';
file_plan_xls = 'PlannedCamusAnalyses_EK.xlsx';
tbl_plan = readtable(fullfile(camus_dir.analysis, file_plan_xls));
if sum(strcmpi(tbl_plan.Properties.VariableNames, 'FlagSkip'))
    tbl_plan = tbl_plan(tbl_plan.FlagSkip ~= 1, :);
end

tbl_all_stats = table;  % Accumulates AUC stats across all planned analyses
 
% %% Go through each planned analysis
for i_plan = 1:size(tbl_plan, 1)
    % Restrict sessions
    str_restrict_criteria = tbl_plan.RestrictCriteria{i_plan};
    idx_equal = find(str_restrict_criteria == '=');
    idx_lessthan = find(str_restrict_criteria == '<');
    idx_greaterthan = find(str_restrict_criteria == '>');
    idx_compare = sort([idx_equal, idx_lessthan, idx_greaterthan]);
    idx_semicolon = find(str_restrict_criteria == ';');
    if numel(idx_semicolon) < numel(idx_compare)
        idx_semicolon(end+1) = numel(str_restrict_criteria) + 1;
    end
    idx_semicolon = [0, idx_semicolon];

    tbl_restrict = tbl_db;
    fprintf('\nPlan %d/%d\n', i_plan, size(tbl_plan, 1));
    mask = true(height(tbl_restrict), 1);
    fprintf('Pre-restrict: %d sessions\n', sum(mask));

    % Use different Age Bin limits? Do this before possible AgeBin restrictions
    if ~ismissing(tbl_plan.AgeEdges(i_plan))
        if any(tbl_plan.AgeEdges{i_plan} == ';')
            str_bin = tbl_plan.AgeEdges{i_plan};
            idx_edge = find(str_bin == ',');
            idx_split = find(str_bin == ';');
            str_bin_replace = str_bin;
            str_bin_replace(str_bin_replace == ';') = ',';
            bin_edges = str2num(str_bin_replace);
            bin_drop = find(ismember(sort([idx_edge, idx_split]), idx_split));
        else
            bin_edges = str2num(tbl_plan.AgeEdges{i_plan});
        end
        [cat_count, cat_edge, cat_temp] = histcounts(tbl_restrict.Age_moEst_, bin_edges);
        if any(tbl_plan.AgeEdges{i_plan} == ';')
            cat_temp(ismember(cat_temp, bin_drop)) = 0;
        end
        tbl_restrict.AgeBin = repmat("", size(tbl_restrict, 1), 1);
        for i_cat = 1:numel(cat_count)
            tbl_restrict.AgeBin(cat_temp == i_cat) = {sprintf('%2d-%2dmo', cat_edge(i_cat), round(cat_edge(i_cat+1)))};
        end
        mask_agebin_restrict = cellfun(@numel, tbl_restrict.AgeBin) > 0;
        tbl_restrict = tbl_restrict(mask_agebin_restrict, :);
        fprintf('Post-AgeBin restrict: %d sessions\n', sum(mask_agebin_restrict));
    end
    mask = true(height(tbl_restrict), 1);

    for i_crit = 1:numel(idx_compare)
        restrict_field = str_restrict_criteria(idx_semicolon(i_crit)+1 : idx_compare(i_crit)-1);
        if contains(str_restrict_criteria(idx_compare(i_crit)), '<')
            % restrict_field = restrict_field(1:end-1);
            compare = '<';
        elseif contains(str_restrict_criteria(idx_compare(i_crit)), '>')
            % restrict_field = restrict_field(1:end-1);
            compare = '>';
        else
            compare = '=';
        end
        str_value = str_restrict_criteria(idx_compare(i_crit)+1 : idx_semicolon(i_crit+1)-1);
        idx_comma = find(str_value == ',');
        if numel(idx_comma)==0 || idx_comma(end) < numel(str_value)
            idx_comma(end+1) = numel(str_value)+1;
        end
        idx_comma = [0, idx_comma];
        % OR logic within all possible field values
        mask_field_restrict = false(height(tbl_restrict), 1);

        % Check if <= or >=
        for i_value = 1:numel(idx_comma)-1
            restrict_value = str_value(idx_comma(i_value)+1:idx_comma(i_value+1)-1);
            if isnumeric(tbl_restrict.(restrict_field))
                switch(compare)
                    case('<')
                        mask_temp_value = tbl_restrict.(restrict_field) <= str2double(restrict_value);
                    case('>')
                        mask_temp_value = tbl_restrict.(restrict_field) >= str2double(restrict_value);
                    case('=')
                        mask_temp_value = tbl_restrict.(restrict_field) == str2double(restrict_value);
                end
            else
                mask_temp_value = startsWith(tbl_restrict.(restrict_field), restrict_value);
            end
            fprintf('Restrict Field=%s, Value(s)%c=%s: %d sessions\n', restrict_field, compare, restrict_value, sum(mask_temp_value));
            mask_field_restrict = mask_field_restrict | mask_temp_value;
        end

        % AND logic between fields
        mask = mask & mask_field_restrict;
        % fprintf('Temp mask: %d sessions\n', sum(mask));
    end
    fprintf('Post-restrict: %d sessions\n', sum(mask));
    tbl_restrict = tbl_restrict(mask, :);
    if numel(tbl_restrict) == 0
        fprintf('Skipping to next analysis due to lack of sessions\n');
        continue;
    end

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

    % Identify field for sorting if any
    field_sort = tbl_plan.SortField{i_plan};
    fprintf('Field Sort: %s\n', field_sort);

    % Parse any Time limits on analysis
    if ~ismissing(tbl_plan.HourLimit(i_plan))
        if (iscell(tbl_plan.HourLimit) && sum(ismissing(tbl_plan.HourLimit{i_plan}))==0) || ...
            (isnumeric(tbl_plan.HourLimit) && ~ismissing(tbl_plan.HourLimit(i_plan)))
            temp_limit = regexp(tbl_plan.HourLimit{i_plan}, '([-\d]*),([-\d]*)', 'tokens');
            hour_plot = [str2double(temp_limit{1}{1}), str2double(temp_limit{1}{2})];
        end
    else
        hour_plot = hour_limit; % From loaded Db file
    end
    if ~ismissing(tbl_plan.DurBinNewMin(i_plan))
        if (iscell(tbl_plan.DurBinNewMin) && ~ismissing(tbl_plan.DurBinNewMin{i_plan})) || ...
            (isnumeric(tbl_plan.DurBinNewMin) && ~ismissing(tbl_plan.DurBinNewMin(i_plan)))
            dur_bin_new = minutes(tbl_plan.DurBinNewMin(i_plan)); % To rebin
        end
    end

    % Plot/Analyze restricted sessions
    str_title = sprintf('Restrict:%s; Group:%s; Time:%02dto%02dhr', tbl_plan.RestrictCriteria{i_plan}, tbl_plan.AnalyzeField{i_plan}, hour_plot(1), hour_plot(2));
    if ~ismissing(tbl_plan.Colors(i_plan))
        colors = split(tbl_plan.Colors{i_plan}, ';');
    else
        colors = [];
    end
    % FigDocked;
    h_fig = CamusSessionsPlotResults(tbl_restrict, field_group, hour_plot, dur_bin, dur_bin_new, str_title, col_bin_data, colors, [], [], field_sort);
    % h_fig = CamusSessionsPlotResultsSlide(tbl_restrict, field_group, hour_plot, dur_bin, dur_bin_new, str_title, col_bin_data, colors);
    % h_fig = CamusSessionsPlotResultsPoster(tbl_restrict, field_group, hour_plot, dur_bin, dur_bin_new, str_title, col_bin_data, colors, field_sort);
    % h_fig = CamusSessionsPlotResultsPoster2(tbl_restrict, field_group, hour_plot, dur_bin, dur_bin_new, str_title, col_bin_data, colors, field_sort);
    % close(h_fig); % so as not to get too many figures when going through so many planned analyses
  
    % ---- AUC Stats Block ----
    flag_auc = true;
    % flag_auc = false;
    if flag_auc && height(tbl_restrict) > 0 && numel(field_group) > 0
 
        % Define time windows of interest (can add/remove as needed)
        hour_auc_windows = {[1 6], [2 20], [0 72], [63 72]};
 
        for i_win = 1:numel(hour_auc_windows)
            hour_auc = hour_auc_windows{i_win};
            hour_auc_clamped = [max(hour_auc(1), hour_plot(1)), min(hour_auc(2), hour_plot(2))];
            if hour_auc_clamped(2) <= hour_auc_clamped(1); continue; end
 
            % Now capture the second output (tbl_stats)
            [tbl_auc, tbl_stats] = CamusAUCStats(tbl_restrict, field_group, col_bin_data, ...
                hour_auc_clamped, dur_bin, dur_bin_new, str_title);
 
            % Append to running accumulator
            if ~isempty(tbl_stats) && height(tbl_stats) > 0
                % Add plan index so you can trace back
                tbl_stats.PlanIndex = repmat(i_plan, height(tbl_stats), 1);
                tbl_all_stats = [tbl_all_stats; tbl_stats]; %#ok<AGROW>
            end
        end
    end
    % ---- End AUC Stats Block ----
	
    % ---- AUC Plot Block ----
    flag_auc_plot = true;
    % flag_auc_plot = false;
    if flag_auc_plot && flag_auc && height(tbl_restrict) > 0 && numel(field_group) > 0
        
        % Save directory for Eyal's AUC figures
        dir_auc_fig = fullfile(camus_dir.analysis, 'Fig', 'CamusAUCAnalysis');
        
        for i_win = 1:numel(hour_auc_windows)
            hour_auc = hour_auc_windows{i_win};
            hour_auc_clamped = [max(hour_auc(1), hour_plot(1)), min(hour_auc(2), hour_plot(2))];
            if hour_auc_clamped(2) <= hour_auc_clamped(1); continue; end
            
            h_auc_figs = CamusAUCPlot(tbl_restrict, field_group, col_bin_data, ...
                hour_auc_clamped, dur_bin, dur_bin_new, str_title, dir_auc_fig);
            
            % Optional: close figures to avoid accumulation
            % close(h_auc_figs);
        end
    end
    % ---- End AUC Stats Block ----

    % % ---- GAMM Export Block (add after AUC Stats Block) ----
    % flag_gamm_export = true;
    % % flag_gamm_export = false;
    % if flag_gamm_export && height(tbl_restrict) > 0 && numel(field_group) > 0
    %     gamm_csv = CamusExportForGAMM(tbl_restrict, field_group, col_bin_data, ...
    %         hour_plot, dur_bin, dur_bin_new, str_title, camus_dir);
    %     % Store path for reference
    %     if ~exist('gamm_files', 'var')
    %         gamm_files = {};
    %     end
    %     gamm_files{end+1} = gamm_csv; %#ok<SAGROW>
    % end
    % ---- End GAMM Export Block ----

    close(h_fig);
    1;
end
fprintf('Done\n');

%% Save accumulated AUC stats to CSV
if height(tbl_all_stats) > 0
    % Put PlanIndex as first column for readability
    tbl_all_stats = movevars(tbl_all_stats, 'PlanIndex', 'Before', 1);
 
    csv_filename = sprintf('CamusAUCStats-%s.csv', datestr(now, 'yyyymmdd-HHMMSS'));
    csv_fullpath = fullfile(camus_dir.summary, csv_filename);
    writetable(tbl_all_stats, csv_fullpath);
    fprintf('Saved %d stat rows to:\n  %s\n', height(tbl_all_stats), csv_fullpath);
else
    fprintf('No AUC stats were generated.\n');
end