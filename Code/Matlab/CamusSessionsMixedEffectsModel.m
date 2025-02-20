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

%% Define bin duration of interest
% Reformat bins if needed
% dur_bin_new = dur_bin;
% dur_bin_new = minutes(1); % To rebin
% dur_bin_new = minutes(10); % To rebin
% dur_bin_new = minutes(30); % To rebin
dur_bin_new = hours(1); % To rebin
% dur_bin_new = hours(2); % To rebin
% dur_bin_new = hours(4); % To rebin
% dur_bin_new = hours(6); % To rebin

%% Extract & Rebin data
% Define what columns should be analyzed/plotted
col_bin_data = {'bin_Velocity'};
col_dts_frame = {'bin_dts_frame'};

% Extract data into matrix form
temp_data = vertcat(tbl_db.(col_bin_data{1}){:});
temp_dts = vertcat(tbl_db.(col_dts_frame{1}){:});

% Define new bins
dur_bin_old = dur_bin;
dur_center_old = hours(0) + dur_bin_old/2:dur_bin_old:hours(hour_limit(2));
% Convert to new edge
dur_edge_new = hours(0):dur_bin_new:hours(hour_limit(2));
% dts_edge_new = mean_dts_start + dur_edge_new;
% loc_new = discretize(dur_center_old, dts_edge_new);
loc_new = discretize(dur_center_old, dur_edge_new);
if numel(unique(loc_new(~isnan(loc_new)))) < numel(dur_edge_new)-1
    missing_bins = setdiff(1:numel(dur_edge_new)-1, unique(loc_new(~isnan(loc_new))));
    temp_add = numel(missing_bins);
    loc_new(end + (1:temp_add)) = missing_bins;
end

% Reassign temp_data to new data matrix
data = nan(size(temp_data, 1), max(loc_new));
dts = NaT(size(temp_data, 1), max(loc_new));
for i_data = 1:size(temp_data, 1)
    data(i_data, :) = splitapply(@(x)mean(x,'omitnan'), temp_data(i_data, :), findgroups(loc_new)); % splitapply can only return an array at most?
    dts(i_data, :) = splitapply(@(x)mean(x,'omitnan'), temp_dts(i_data, :), findgroups(loc_new)); % splitapply can only return an array at most?
end


%% Make Tall/Long Table for Linear Mixed Effects Analyses
tbl_tall = table;
i_row_new = 0;
col_copy = {'MouseID', 'Age_moEst_', 'Sex', 'Genotype', 'Substance', 'Dose_mg_kg_', 'LightDark'};
warning('off', 'MATLAB:table:RowsAddedExistingVars')
for i_row = 1:size(data, 1)
    for i_col = 1:size(data, 2)
        i_row_new = i_row_new + 1;
        tbl_tall(i_row_new, col_copy) = tbl_db(i_row, col_copy);
        tbl_tall.(col_bin_data{1})(i_row_new) = data(i_row, i_col);
        tbl_tall.DurMin(i_row_new) = minutes(dur_edge_new(i_col+1));
        if 9 <= hour(dts(i_row, i_col)) && hour(dts(i_row, i_col)) < 21
            tbl_tall.CircPhase(i_row_new) = {'Dark'};
        else
            tbl_tall.CircPhase(i_row_new) = {'Light'};
        end
    end
end
warning('on', 'MATLAB:table:RowsAddedExistingVars')
tbl_tall.MouseID = categorical(tbl_tall.MouseID);
tbl_tall.Sex = categorical(tbl_tall.Sex);
tbl_tall.Genotype = categorical(tbl_tall.Genotype);
tbl_tall.CircPhase = categorical(tbl_tall.CircPhase);
tbl_tall.Substance = categorical(tbl_tall.Substance);
tbl_tall.LightDark = categorical(tbl_tall.LightDark);

% Remove missing data
% whos tbl_tall
tbl_tall(ismissing(tbl_tall.(col_bin_data{1})), :) = [];
% whos tbl_tall

% Save for R analysis
file_save = sprintf('CamusInjLmem-%s.csv', DateTimestamp());
writetable(tbl_tall, fullfile(camus_dir.analysis, file_save));
fprintf('Saved as %s in %s\n', file_save, camus_dir.analysis);


%% Linear Mixed Effects Model
% tbl_lme = tbl_tall;
mask = true(size(tbl_tall, 1), 1);
% mask = mask & strcmpi(tbl_tall.Substance, 'None');
% mask = mask & startsWith(tbl_tall.Substance, 'LPS');
% mask = mask & tbl_tall.Substance == 'Saline' | tbl_tall.Substance == 'Scopolamine';
% mask = mask & strcmpi(tbl_tall.Substance, 'Saline') | strcmpi(tbl_tall.Substance, 'Scopolamine');
% mask = mask & tbl_tall.LightDark == 'Dark';

tbl_lme = tbl_tall(mask, :);   
% mdl = fitlme(tbl_lme, 'bin_Velocity ~ Sex * Genotype * Age_moEst_ + Substance + DurMin * CircPhase + (1|MouseID)');
% mdl = fitlme(tbl_lme, 'bin_Velocity ~ Sex + Genotype * Substance + DurMin * CircPhase + (1|MouseID)');
mdl = fitlme(tbl_lme, 'bin_Velocity ~ Substance + (1|MouseID)');
% mdl = fitlme(tbl_lme, 'bin_Velocity ~ Substance');
mdl
