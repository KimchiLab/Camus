%% PATHs: Go to script/code folder (vs temporarily add to path)
cd(fileparts(matlab.desktop.editor.getActiveFilename)); % Go to script directory/folder
camus_dir = CamusDir();

%% Set Parameters for which Sessions to Analyze
% name_lightdark = {}; % For all leave empty
% name_lightdark = {'Dark', 'Light'};
% name_lightdark = {'Dark'};
% name_lightdark = {'Light'};

% name_substance = {}; % For all leave empty
% name_substance = {'Sal', 'Scop', 'LPS', 'None'};
% name_substance = {'None'};
 name_substance = {'Sal'};

% name_mouse = {}; % For all mice leave empty
% name_mouse = {'K0145'};
name_mouse = {}; % For all mice leave empty
% name_mouse = {'3456'};


name_sex = {}; % For all mice leave empty

name_genotype = {}; % For all mice leave empty
% name_genotype = {'WT'};

% Age limits in months [min max]
age_limit_mo = []; % For all mice leave empty or from -inf to inf, otherwise specify as number of months, e.g. = 8
% age_limit_mo = [-inf inf]; % For all mice leave empty or from -inf to inf, otherwise specify as number of months, e.g. = 8
% age_limit_mo = [8 inf];

% Dose limits in mg/kg [min max]
dose_limit_mg_kg = [-inf inf]; % For all mice leave empty, otherwise specify as doses of interest by mix and max

% Time for analysis in units of hours surrounding injections, currently assuming integers below
hour_pre = -1;
% hour_post = 1;
% hour_post = 24;
hour_post = 72; 

%% Based on above parameters, identify injections and video files
[tbl_sub, tbl_inj] = CamusIdentifyInjections(camus_dir.spreadsheet, name_substance, name_lightdark, name_mouse, name_sex, name_genotype, age_limit_mo, dose_limit_mg_kg);

%% Load Camus frame timestamp info from csv files
tbl_sub = CamusIdentifyVideoFiles(tbl_sub, hour_post, hour_pre, camus_dir.data_parent);
tbl_sub = CamusIdentifyFrameTimestamps(tbl_sub); % This can probably be done within the code below?

%% Load DLC data for each row/injection
% This code just merges DLC data without calculating any features
t_row = TimeCounter(size(tbl_sub, 1), 1, 'Row');
for i_row = 1:size(tbl_sub, 1)
    % Check if file already processed/saved?
    str_substance = tbl_sub.Substance{i_row};
    str_substance = matlab.lang.makeValidName(str_substance); % remove invalid char
    file_save = sprintf('CamusDlcMerge_%s_%s_%s_From%d_To%d.mat', tbl_sub.MouseID{i_row}, str_substance, datetime(tbl_sub.DateInj(i_row), 'Format', 'yyyyMMdd'), hour_pre, hour_post);

    dir_data_sub = fullfile(camus_dir.data_parent, tbl_sub.MouseID{i_row});
    cell_file_avi = tbl_sub.file_inj{i_row};
    num_file_avi = numel(cell_file_avi);
    cell_table = cell(num_file_avi, 1);
    fprintf('\n%3d/%3d: Mouse %s (%d files)\n', i_row, size(tbl_sub, 1), tbl_sub.MouseID{i_row}, num_file_avi);
    t_file = TimeCounter(numel(tbl_sub.file_csv{i_row}), 1, 'File');
    for i_file = 1:num_file_avi  % No major speedup with parfor, neither on first loop nor second, and on third cache-ing? dominates
        source_filename = fullfile(dir_data_sub, cell_file_avi{i_file});
        [file_dir, file_name, file_ext] = fileparts(source_filename);
        file_dlc_csv = dir(sprintf('%sDLC*.csv', fullfile(file_dir, file_name)));
        % What to do if more than 1 type of DLC analysis: choose most recent, this occurs when DLC models have been updated, with a new name, and rerun
        if numel(file_dlc_csv) > 1
            [~, idx] = sort([file_dlc_csv.datenum], 'descend');
            fprintf('Found %d files for %s, using newest %s\n', numel(file_dlc_csv), file_name, file_dlc_csv(idx(1)).name);
            file_dlc_csv = file_dlc_csv(idx(1));
        elseif numel(file_dlc_csv) < 1
            fprintf('Found %d files for %s, skipping\n', numel(file_dlc_csv), file_name);
            continue;
        end
        cell_table{i_file} = DlcLoadCsv(fullfile(file_dir, file_dlc_csv.name));
        % Keep track of which file each row came from
        num_frame_dlc = size(cell_table{i_file}, 1);
        cell_table{i_file}.File = repmat(i_file, num_frame_dlc, 1);
        cell_table{i_file} = cell_table{i_file}(:, ['File', cell_table{i_file}.Properties.VariableNames(~strcmp(cell_table{i_file}.Properties.VariableNames, 'File'))]);
        % Resolve any mismatches here
        mask_frame_file_csv = tbl_sub.idx_vid_for_frame{i_row} == i_file;
        num_frame_csv = sum(mask_frame_file_csv);
        if num_frame_csv ~= num_frame_dlc
            fprintf('!!! Frame Mismatch: %s (Row %d, File %d): %d Camus, %d DLC\n', tbl_sub.file_inj{i_row}{i_file}, i_row, i_file, num_frame_csv, num_frame_dlc);
            % Resolve by dropping extra timestamps?
            % DLC sometimes can not read some movie files -> recoding files helps -> but still misses some frames?
            % If could figure out which ones, then drop just them
            % Otherwise would have to do so with some uncertainty
            if num_frame_csv > num_frame_dlc
                num_diff = abs(num_frame_csv - num_frame_dlc);
                fprintf('DLC missed frames. Reanalyze with DLC, perhaps after recoding movie file, but removing frames for now\n');
                idx_frame_file = find(mask_frame_file_csv);
                idx_remove = round(linspace(1, num_frame_csv, num_diff+1));
                idx_remove = idx_remove(2:end);
                col_adjust = {'dts_frame', 'idx_frame_in_vid', 'idx_vid_for_frame'};
                for i_adjust = 1:numel(col_adjust)
                    tbl_sub.(col_adjust{i_adjust}){i_row}(idx_frame_file(idx_remove)) = [];
                end
            else
                num_diff = abs(num_frame_csv - num_frame_dlc);
                fprintf('DLC has extra frames?! Removing extra frames for now\n');
                idx_remove = round(linspace(1, num_frame_dlc, num_diff+1));
                idx_remove = idx_remove(2:end);
                cell_table{i_file}(idx_remove, :) = [];
            end
        end
        t_file = t_file.UpdateStep;
    end
    
    % Save individual sessions, process one by one to extract features in next function
    tbl_dlc = vertcat(cell_table{:}); % Out of memory with 64GB when doing multiple sessions simultaneously (>=36). Max would be 128 on current analysis machine: 4 x DDR DIMM sockets supporting up to 128 GB (32 GB single DIMM capacity) of system memory 
    clear cell_table;
    if numel(tbl_dlc)
        file_save = sprintf('CamusDlcMerge_%s_%s_%s_From%d_To%d.mat', tbl_sub.MouseID{i_row}, str_substance, datetime(tbl_sub.DateInj(i_row), 'Format', 'yyyyMMdd'), hour_pre, hour_post);
        dir_save = fullfile(camus_dir.data_parent, 'Summary');
        fprintf('Saving as %s in %s...\n', file_save, dir_save);
        tbl_file = tbl_sub(i_row, :);
        save(fullfile(dir_save, file_save), 'tbl_file', 'hour_pre', 'hour_post', 'tbl_dlc', '-mat', '-v7.3');
        clear tbl_dlc tbl_file;
    end
    t_row = t_row.UpdateStep;
end
