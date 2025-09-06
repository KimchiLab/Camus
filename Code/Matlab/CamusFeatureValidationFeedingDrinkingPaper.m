%% PATHs: Go to script/code folder (vs temporarily add to path)
dir_script = cd(fileparts(matlab.desktop.editor.getActiveFilename)); % Go to script directory/folder
dir_github = fullfile(dir_script, '..', '..', '..');
addpath(fullfile(dir_github, 'KimchiLabUtil', 'Matlab', 'Plot'));
addpath(fullfile(dir_github, 'KimchiLabUtil', 'Matlab', 'Plot', 'cmap'));
camus_dir = CamusDir();

% %% Load appropriate merged database file
% file_log = 'CamusSessionsDbBinFeaturesLog.csv';
% fullfile_log = fullfile(camus_dir.summary, file_log);
% if exist(fullfile_log, 'file')
%     opts = detectImportOptions(fullfile_log);
%     opts.VariableTypes = repmat({'char'}, 1, size(opts.VariableTypes, 2));
%     tbl_log = readtable(fullfile_log, opts);
% end
% 
% % Choose which file to load
% % filename_load = tbl_log.Filename{end}; % Loads last merged file
% % filename_load = ''; % Specify file 
% % filename_load = 'CamusSessionsDbBinFeatures-20250102-115308.mat'; % None sessions all for Camus 
% % filename_load = 'CamusSessionsDbBinFeatures-20241217-091548.mat'; % All dark sessions to date
% % filename_load = 'CamusSessionsDbBinFeatures-20250217-081941.mat'; % Tau mice: but there are error's in this file in terms of assigned injection dates?!
% % filename_load = 'CamusSessionsDbBinFeatures-20250218-160837.mat'; % All nonsurgery mice up to this date: for tau analyses
% % filename_load = 'CamusSessionsDbBinFeatures-20250224-140424.mat'; % All nonsurgery mice up to this date: for LPS Dose response
% % filename_load = 'CamusSessionsDbBinFeatures-20250311-204707.mat'; % All nonsurgery mice up to this date: for initial widefield checks
% % filename_load = 'CamusSessionsDbBinFeatures-20250320-144420.mat'; % Tau PS19 till date
% % filename_load = 'CamusSessionsDbBinFeatures-20250415-122335.mat';
% % filename_load = 'CamusSessionsDbBinFeatures-20250424-152520.mat'; % Vincent cfos 5xFAD / WT x LPS/sal cohort
% % filename_load = 'CamusSessionsDbBinFeatures-20250508-151557.mat'; % all sessions to date with tau as F1 or F2
% % filename_load = 'CamusSessionsDbBinFeatures-20250522-160701.mat'; % all sessions to date with tau as F1 or F2
% filename_load = 'CamusSessionsDbBinFeatures-20250816-215018.mat'; % all sessions to date with tau as F1 or F2, but missing a few error sessions
% tic;
% fprintf('Loading %s from %s ...\n', filename_load, camus_dir.summary);
% load(fullfile(camus_dir.summary, filename_load));
% toc;

%% Restrict to subset of hand validation sessions
dir_validation = fullfile(camus_dir.analysis, 'ManualValidation');
file_validation = 'Feeding and drinking data verification camus.xlsx';
tbl_manual = readtable(fullfile(dir_validation, file_validation), 'Sheet', 'Data');

%% Sessions to Analyze
col = tbl_manual.Properties.VariableNames';
col = col(2:2:end);
filenames = cell(numel(col), 1);
dur_bin = seconds(5);
flag_load_prior = true;
hour_limit = [0 1];
tbl_sub = table;
for i_col = 1:numel(col)
    idx_underscore = findstr(col{i_col}, '_');
    filenames{i_col} = col{i_col}(1:idx_underscore(end)-1);
    str_subj = col{i_col}(1:idx_underscore(1)-1);
    str_date = col{i_col}(idx_underscore(1)+1:idx_underscore(2)-1);
    str_time = col{i_col}(idx_underscore(2)+1:idx_underscore(3)-1);
    tbl_sub.MouseID(i_col) = {str_subj};
    tbl_sub.Substance(i_col) = {'Manual'};
    tbl_sub.DateSession(i_col) = {str_date};
    tbl_sub.TimeSession(i_col) = {str_time};
    tbl_sub.dts_session(i_col) = datetime([str_date, str_time], 'InputFormat', 'yyyyMMddHHmmss');
    filemask = fullfile(camus_dir.data_parent, str_subj, sprintf('%s_%s-%s_Cam', str_subj, str_date, str_time));
    files = dir(sprintf('%s*.avi', filemask));
    cam = regexp(files.name, '_Cam([0-9]{2})', 'tokens');
    cam = cam{1}{1};
    tbl_sub.Cage(i_col) = str2double(cam);
end

%% Extract data
for i_row = 1:height(tbl_sub)
    [tbl_bin, tbl_file] = CamusSessionsFeatureBin(camus_dir, tbl_sub(i_row, :), hour_limit, dur_bin, flag_load_prior);
end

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

% %% Save combined binned data
% fprintf('Data found for %d of %d selected sessions\n', numel(cellfun(@numel, tbl_sub.bin_dts_frame)), size(tbl_sub, 1));
% file_save = sprintf('CamusSessionsDbBinFeatures-%s.mat', DateTimestamp());
% tic;
% fprintf('Saving as %s in %s...\n', file_save, camus_dir.summary);
% save(fullfile(camus_dir.summary, file_save), 'tbl_sub', 'dur_bin', 'hour_limit', '-mat', '-v7.3');
% fprintf('Done %.1f sec\n', toc);

%% Export data
data_feed = vertcat(tbl_sub.bin_Feeding{:})';
data_drink = vertcat(tbl_sub.bin_Drinking{:})';
tbl_data = table;
tbl_data.Time = (tbl_sub.bin_dts_frame{end} - tbl_sub.bin_dts_frame{end}(1))';
for i_col = 1:width(data_feed)
    tbl_data.(sprintf('%s_%s_%s_Feeding', tbl_sub.MouseID{i_col}, tbl_sub.DateSession{i_col}, tbl_sub.TimeSession{i_col})) = data_feed(:, i_col);
    tbl_data.(sprintf('%s_%s_%s_Drinking', tbl_sub.MouseID{i_col}, tbl_sub.DateSession{i_col}, tbl_sub.TimeSession{i_col})) = data_drink(:, i_col);
end

dir_validation = fullfile(camus_dir.analysis, 'ManualValidation');
file_data = 'Feeding and drinking data verification dlc.xlsx';
writetable(tbl_data, fullfile(dir_validation, file_data));
