%% PATHs: Go to script/code folder (vs temporarily add to path)
cd(fileparts(matlab.desktop.editor.getActiveFilename)); % Go to script directory/folder
camus_dir = CamusDir();
% Get Path of current script, which should be in a GitHub folder
filePath = matlab.desktop.editor.getActiveFilename;
[str_match, idx_start, idx_end] = regexpi(filePath, 'GitHub', 'match');
github_dir = filePath(1:idx_end);
% Add path across Windows or Mac formatting
addpath(fullfile(github_dir, 'KimchiLabUtil', 'Matlab', 'Plot')); % Plotting scripts

%% Set Parameters for which Sessions to Analyze
name_lightdark = {}; % For all leave empty
% name_lightdark = {'Dark', 'Light'};
% name_lightdark = {'Dark'};
% name_lightdark = {'Light'};

name_substance = {}; % For all leave empty
% name_substance = {'cfosSal', 'cfosLPS'};
% name_substance = {'Sal', 'Scop', 'LPS', 'None'};
% name_substance = {'None', 'Sal'};
% name_substance = {'Sal', 'Scop'};
% name_substance = {'None'};

name_mouse = {}; % For all mice leave empty
% name_mouse = {'K0040', 'K0042'};

name_sex = {}; % For all mice leave empty

name_genotype = {}; % For all mice leave empty
% name_genotype = {'WT'};

name_strain = {}; % For all mice leave empty
% name_strain = {'TauP301S (008169) x C57BL/6J'};
% name_strain = {'B6;C3-Tg(Prnp-MAPT*P301S)PS19Vle/J (008169) x C57BL/6J'};
% name_strain = {'5xFAD x C57BL/6J'};

% Age limits in months [min max]
age_limit_mo = []; % For all mice leave empty or from -inf to inf, otherwise specify as number of months, e.g. = 8
% age_limit_mo = [-inf inf]; % For all mice leave empty or from -inf to inf, otherwise specify as number of months, e.g. = 8
% age_limit_mo = [8 inf];

% Dose limits in mg/kg [min max]
dose_limit_mg_kg = [0 inf]; % For all leave empty, otherwise specify as doses of interest by min and max

% Time for analysis in units of hours surrounding sessions, currently assuming integers below
hour_limit = [-1 72];
% hour_limit = [-1 4];

% Define duration for binning
dur_bin = minutes(1); % Duration of bins for saving, can always be made longer later for plotting

% Load previously processed files if they exist?
flag_load_prior = true;
% flag_load_prior = false;

%% Based on above parameters, identify sessions and video files
[tbl_sub, tbl_session] = CamusIdentifySessions(camus_dir.spreadsheet, ...
    name_substance, name_lightdark, name_mouse, name_sex, ...
    name_genotype, age_limit_mo, dose_limit_mg_kg, name_strain);

% %% Just identify video files for targeted DeepLabCut processing
% tbl_sub = CamusIdentifyVideoFiles(tbl_sub, hour_limit(2), hour_limit(1), camus_dir.data_parent);
% %% output text file
% file_txt = '\\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects\Camus\DataCamus\camus_dlc_process.txt';
% fid = fopen(file_txt, 'w');
% for i_row = 1:size(tbl_sub, 1)
%     for i_file = 1:numel(tbl_sub.file_session{i_row})
%         vid_filename = fullfile(tbl_sub.dir_vid{i_row}, tbl_sub.file_session{i_row}{i_file});
%         fprintf(fid, '%s\n', vid_filename);
%     end
% end
% fclose(fid);

% %% Reverse tbl_sub?
% tbl_sub = tbl_sub(end:-1:1, :);

%% Summarize sessions counts
% col_unique = {'Sex', 'Strain', 'Genotype', 'Substance', 'Dose_mg_kg_', 'LightDark'};
col_unique = {'Strain', 'LightDark', 'Substance', 'Dose_mg_kg_', 'Genotype', 'Sex'};
tbl_group = groupcounts(tbl_sub, col_unique);
% tbl_group = sortrows(tbl_group, "GroupCount", 'descend');
tbl_group = sortrows(tbl_group, col_unique);
mask_count = true(height(tbl_group), 1);
% mask_count = tbl_group.GroupCount >=10;
cell_exclude = {'Poly', 'Surgery', 'Widefield', 'Salmonella', '?', 'cfos', 'EEG', 'BupER', 'None'};
mask_count = mask_count & ~contains(tbl_group.Substance, cell_exclude, 'IgnoreCase', true);
cell_exclude = {'Light'};
mask_count = mask_count & ~contains(tbl_group.LightDark, cell_exclude, 'IgnoreCase', true);
cell_exclude = {'F2'};
mask_count = mask_count & ~contains(tbl_group.Strain, cell_exclude, 'IgnoreCase', true);
num_exclude = 0.2;
mask_count = mask_count & tbl_group.Dose_mg_kg_ ~= num_exclude;
num_exclude = 0.01;
mask_count = mask_count & tbl_group.Dose_mg_kg_ ~= num_exclude;
tbl_group(mask_count, :)

%% Begin analysis of DLC data to extract usable features/data, e.g. velocity over frames/time
% dur_edges = hours(0):dur_bin:hours(hour_limit(2)); % start at session time, even if collected earlier (for now)

% flag_parallel = true; % distributes across cores, harder to debug if crash and will not save data for all things being processed at that time.
flag_parallel = false;

warning('off', 'MATLAB:table:RowsAddedNewVars');
if flag_parallel
    % parfor loop: process and distribute after, update progress via bar
    cell_table = cell(size(tbl_sub, 1), 1);
    % Initialize the progress bar for parfor loop
    queue = createParallelProgressBar(size(tbl_sub, 1));
    parfor i_row = 1:size(tbl_sub, 1)
        cell_table{i_row} = CamusSessionsFeatureBin(camus_dir, tbl_sub(i_row, :), hour_limit, dur_bin, flag_load_prior);
        send(queue, i_row); % Update progress bar after simulation is done
    end

    % Redistribute features from binned table to parent table columns
    t_row = TimeCounter(size(tbl_sub, 1), 1, sprintf('%s Row', mfilename));
    for i_row = 1:size(tbl_sub, 1)
        tbl_bin = cell_table{i_row};
        for i_col = 1:size(tbl_bin, 2)
            col_name = tbl_bin.Properties.VariableNames{i_col};
            temp_data = tbl_bin{:, i_col};
            % tbl_sub{i_row, col_name} = temp_data(:)'; % convert from col to row to match overall table structure: slower
            tbl_sub.(col_name){i_row} = temp_data(:)'; % convert from col to row to match overall table structure: ends up as a cell
       end

        % Update timer
        t_row = t_row.UpdateStep; % can not use with parfor
    end

else
    % Standard for loop
    t_row = TimeCounter(size(tbl_sub, 1), 1, sprintf('%s Row', mfilename));
    for i_row = 1:size(tbl_sub, 1)
        % for i_row = size(tbl_sub, 1):-1:1 % reverse
        % will crash if another computer is using a file at the same time, esp saving elsewhere while trying to load here
        % for i_row = randperm(size(tbl_sub, 1)) % Process in random order, better for distributing across cores/computers
        [tbl_bin, tbl_file] = CamusSessionsFeatureBin(camus_dir, tbl_sub(i_row, :), hour_limit, dur_bin, flag_load_prior);

        % Redistribute features from binned table to parent table columns
        for i_col = 1:size(tbl_bin, 2)
            col_name = tbl_bin.Properties.VariableNames{i_col};
            temp_data = tbl_bin{:, i_col};
            % tbl_sub{i_row, col_name} = temp_data(:)'; % convert from col to row to match overall table structure: slower
            tbl_sub.(col_name){i_row} = temp_data(:)'; % convert from col to row to match overall table structure: ends up as a cell
        end

        % Update timer
        t_row = t_row.UpdateStep;
    end

end
warning('on', 'MATLAB:table:RowsAddedNewVars');

%% Save combined binned data
fprintf('Data found for %d of %d selected sessions\n', numel(cellfun(@numel, tbl_sub.bin_dts_frame)), size(tbl_sub, 1));
file_save = sprintf('CamusSessionsDbBinFeatures-%s.mat', DateTimestamp());
tic;
fprintf('Saving as %s in %s...\n', file_save, camus_dir.summary);
save(fullfile(camus_dir.summary, file_save), 'tbl_sub', 'dur_bin', 'hour_limit', '-mat', '-v7.3');
fprintf('Done %.1f sec\n', toc);

%% Log each saved file to a database/spreadsheet
file_log = 'CamusSessionsDbBinFeaturesLog.csv';
fullfile_log = fullfile(camus_dir.summary, file_log);
if exist(fullfile_log, 'file')
    opts = detectImportOptions(fullfile_log);
    opts.VariableTypes = repmat({'char'}, 1, size(opts.VariableTypes, 2));
    tbl_log = readtable(fullfile_log, opts);
else
    tbl_log = table;
end
i_row = size(tbl_log, 1) + 1;
warning('off', 'MATLAB:table:RowsAddedExistingVars');
tbl_log.Filename{i_row} = file_save;
tbl_log.LightDark{i_row} = FormatCellString(name_lightdark);
tbl_log.Substance{i_row} = FormatCellString(name_substance);
tbl_log.Mice{i_row} = FormatCellString(name_mouse);
tbl_log.Sex{i_row} = FormatCellString(name_sex);
tbl_log.Genotype{i_row} = FormatCellString(name_genotype);
tbl_log.Strain{i_row} = FormatCellString(name_strain);
if numel(age_limit_mo)
    tbl_log.AgeMonthMin{i_row} = age_limit_mo(1);
    tbl_log.AgeMonthMax{i_row} = age_limit_mo(2);
end
if numel(dose_limit_mg_kg)
    tbl_log.DoseMin{i_row} = dose_limit_mg_kg(1);
    tbl_log.DoseMax{i_row} = dose_limit_mg_kg(2);
end
if numel(hour_limit)
    tbl_log.PeriInjHourMin{i_row} = hour_limit(1);
    tbl_log.PeriInjHourMax{i_row} = hour_limit(2);
end
tbl_log.DurBinMin{i_row} = minutes(dur_bin);
warning('on', 'MATLAB:table:RowsAddedExistingVars');

writetable(tbl_log, fullfile_log);
fprintf('Updated log %s in %s...\n', file_log, camus_dir.summary);
