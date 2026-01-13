function [tbl_file, tbl_dlc] = CamusSessionsPreprocessDlc(camus_dir, tbl_sub, hour_limit, flag_load_prior)

%%% Need to limit to only requesting 1 file at a time?
if size(tbl_sub, 1) ~= 1
    fprintf('!!! Error: %s currently only supports 1 Camus merge session at a time\n', mfilename);
    tbl_file = table;
    tbl_dlc = table;
    return;
end

%% Load DLC data for each row/session
% This code just merges DLC data without calculating any features
% t_row = TimeCounter(size(tbl_sub, 1), 1, 'Row');
for i_row = 1:size(tbl_sub, 1)
    str_substance = tbl_sub.Substance{i_row};
    str_substance = matlab.lang.makeValidName(str_substance); % remove invalid char
    file_merge_dlc = sprintf('CamusMergeDlc-%s-%s-%s-From%d-To%d.mat', tbl_sub.MouseID{i_row}, str_substance, datetime(tbl_sub.DateSession(i_row), 'Format', 'yyyyMMdd'), hour_limit(1), hour_limit(2));

    if flag_load_prior
        % Check if file already processed/saved?
        fullfile_dlc = fullfile(camus_dir.summary, file_merge_dlc);
        if exist(fullfile_dlc, 'file')
            try
                load(fullfile_dlc, 'tbl_dlc', 'tbl_file');
                if numel(tbl_file.dts_frame{:}) == size(tbl_dlc, 1) && ~isempty(tbl_dlc)
                    return;
                elseif numel(tbl_file.dts_frame{:}) ~= size(tbl_dlc, 1)
                    fprintf('!!! Mismatch merge # timestamps (%d) and # dlc frames (%d), will resave %s\n', numel(tbl_file.dts_frame{:}), size(tbl_dlc, 1), file_merge_dlc);
                elseif isempty(tbl_dlc)
                    fprintf('No feature data in %s\n', file_merge_dlc);
                end
            catch
                fprintf('Could not load %s, possibly due to incomplete save, reprocessing\n', fullfile_dlc);
            end
        end
    end

    % File not already processed, continue to process/merge
    % Load Camus frame timestamp info from csv files
    tbl_file = CamusIdentifyVideoFiles(tbl_sub(i_row, :), hour_limit(2), hour_limit(1), camus_dir.data_parent, camus_dir.spreadsheet);
    tbl_file = CamusIdentifyFrameTimestamps(tbl_file); % This can probably be done within the code below?
    tbl_dlc = table;

    dir_data_sub = fullfile(camus_dir.data_parent, tbl_file.MouseID{:});
    cell_file_avi = tbl_file.file_session{:};
    num_file_avi = numel(cell_file_avi);
    if num_file_avi == 0
        fprintf('!!! Error: No avi files found in order to merge/save %s\n', file_merge_dlc);
        return;
    end

    % Make sure there are DLC files for each avi file prior to trying to load any
    found_dlc_for_avi = false(num_file_avi, 1);
    for i_file = 1:num_file_avi  % No major speedup with parfor, neither on first loop nor second, and on third cache-ing? dominates
        source_filename = fullfile(dir_data_sub, cell_file_avi{i_file});
        [file_dir, file_name] = fileparts(source_filename);
        file_dlc_csv = dir(sprintf('%sDLC*.csv', fullfile(file_dir, file_name)));
        % What to do if more than 1 type of DLC analysis: choose most recent, this occurs when DLC models have been updated, with a new name, and rerun
        if numel(file_dlc_csv)
            found_dlc_for_avi(i_file) = true;
        end
    end
    % If any DLC files missing, return early with empty table
    if sum(found_dlc_for_avi == false) > 0
        idx_missing = find(found_dlc_for_avi == false);
        fprintf('!!! %d DLC files missing for %s\n', numel(idx_missing), file_merge_dlc);
        for i_missing = 1:numel(idx_missing)
            fprintf('%2d of %2d avi files missing matched DLC: %s\n', i_missing, numel(idx_missing), cell_file_avi{idx_missing(i_missing)});
        end
        return;
    end

    cell_table = cell(num_file_avi, 1);
    % fprintf('%s: %3d/%3d: Mouse %s (%d files)\n', mfilename, i_row, size(tbl_file, 1), tbl_file.MouseID{:}, num_file_avi);
    t_file = TimeCounter(numel(tbl_file.file_csv{:}), 1, sprintf('%s', mfilename));
    for i_file = 1:num_file_avi  % No major speedup with parfor, neither on first loop nor second, and on third cache-ing? dominates
        source_filename = fullfile(dir_data_sub, cell_file_avi{i_file});
        [file_dir, file_name] = fileparts(source_filename);
        file_dlc_csv = dir(sprintf('%sDLC*.csv', fullfile(file_dir, file_name)));
        % What to do if more than 1 type of DLC analysis: choose most recent, this occurs when DLC models have been updated, with a new name, and rerun
        if numel(file_dlc_csv) > 1
            [~, idx] = sort([file_dlc_csv.datenum], 'descend');
            fprintf('Found %d files for %s, using newest %s\n', numel(file_dlc_csv), file_name, file_dlc_csv(idx(1)).name);
            file_dlc_csv = file_dlc_csv(idx(1));
        elseif numel(file_dlc_csv) < 1
            fprintf('Found %d DLC files for %s, skipping\n', numel(file_dlc_csv), file_name);
            continue;
        end
        cell_table{i_file} = DlcLoadCsv(fullfile(file_dir, file_dlc_csv.name));
        % Keep track of which file each row came from
        num_frame_dlc = size(cell_table{i_file}, 1);
        cell_table{i_file}.File = repmat(i_file, num_frame_dlc, 1);
        cell_table{i_file} = cell_table{i_file}(:, ['File', cell_table{i_file}.Properties.VariableNames(~strcmp(cell_table{i_file}.Properties.VariableNames, 'File'))]);
        % Resolve any mismatches here
        mask_frame_file_csv = tbl_file.idx_vid_for_frame{:} == i_file;
        num_frame_csv = sum(mask_frame_file_csv);
        if num_frame_csv ~= num_frame_dlc
            fprintf('!!! Frame Mismatch: %s (Row %d, File %d): %d Camus, %d DLC\n', tbl_file.file_session{:}{i_file}, i_row, i_file, num_frame_csv, num_frame_dlc);
            % Resolve by dropping extra timestamps?
            % DLC sometimes can not read some movie files -> recoding files helps -> but still misses some frames?
            % If could figure out which ones, then drop just them
            % Otherwise would have to do so with some uncertainty
            if num_frame_csv > num_frame_dlc
                fprintf('!!! DLC missed frames, removing adjusted frame info for now.\n');
                if num_frame_dlc == 0
                    fprintf('No DLC frames, likely file not closed correctly, try resaving (e.g. with VLC), and then reanalyzing with DLC.\n');
                end
                num_diff = abs(num_frame_csv - num_frame_dlc);
                idx_frame_file = find(mask_frame_file_csv);
                idx_remove = round(linspace(1, num_frame_csv, num_diff+1));
                idx_remove = idx_remove(2:end);
                col_adjust = {'dts_frame', 'idx_frame_in_vid', 'idx_vid_for_frame'};
                for i_adjust = 1:numel(col_adjust)
                    tbl_file.(col_adjust{i_adjust}){i_row}(idx_frame_file(idx_remove)) = [];
                end
            else
                fprintf('!!! DLC has extra frames?! Removing extra frames for now\n');
                num_diff = abs(num_frame_csv - num_frame_dlc);
                idx_remove = round(linspace(1, num_frame_dlc, num_diff+1));
                idx_remove = idx_remove(2:end);
                cell_table{i_file}(idx_remove, :) = [];
            end
        end
        t_file = t_file.UpdateStep;
    end

    % Save complete session to extract features in next function
    % check appropriate/uniform number of columns: Sometimes there are extra columns loaded by Matlab for unclear reasons.
    cell_size = cellfun(@size, cell_table, 'UniformOutput', false);
    mat_size = vertcat(cell_size{:});
    num_col = mat_size(:, 2);
    if numel(unique(num_col)) > 1
        mode_num_col = mode(num_col);
        idx_outlier = find(num_col ~= mode_num_col);
        for i_outlier = 1:numel(idx_outlier)
            % Remove "ExtraVar columns"
            mask_extra = startsWith(cell_table{idx_outlier(i_outlier)}.Properties.VariableNames, 'ExtraVar');
            cell_table{idx_outlier(i_outlier)} = cell_table{idx_outlier(i_outlier)}(:, ~mask_extra);
        end
    end
    tbl_dlc = vertcat(cell_table{:}); % Need to manually delete them for now? Out of memory with 64GB when doing multiple sessions simultaneously (>=36). Max would be 128 on current analysis machine: 4 x DDR DIMM sockets supporting up to 128 GB (32 GB single DIMM capacity) of system memory
    clear cell_table;
    if numel(tbl_dlc)
        % Check quickly if enough  frames were found
        num_frame_dlc = size(tbl_dlc, 1);
        num_frame_dts = numel(tbl_file.dts_frame{i_row});
        if num_frame_dlc ~= num_frame_dts
            fprintf('!!! Frame Mismatch after %s: %d Camus, %d DLC: %s\n!!! Perhaps DLC incomplete?\n', mfilename, num_frame_dts, num_frame_dlc, file_merge_dlc);
        end
        % Check if the close to expected numbers of frames were found
        fps_expect = 30;
        num_frame_expect = seconds(hours(diff(hour_limit))) * fps_expect;
        thresh_expect = 0.1; % arbitrary 5% leeway
        if abs(num_frame_dlc - num_frame_expect) / num_frame_expect > thresh_expect
            fprintf('!!! Frames likely missing during %s: %d Expect, %d Camus, %d DLC: %s\n!!! Perhaps date wrong or DLC incomplete?\n', mfilename, num_frame_expect, num_frame_dts, num_frame_dlc, file_merge_dlc);
        end
        dir_save = fullfile(camus_dir.data_parent, 'Summary');
        fprintf('Saving as %s in %s...\n', file_merge_dlc, dir_save);
        if ~exist(dir_save, 'dir')
            mkdir(dir_save);
        end
        save(fullfile(dir_save, file_merge_dlc), 'tbl_file', 'tbl_dlc', 'hour_limit', '-mat', '-v7.3');
    end
    %     t_row = t_row.UpdateStep;
end
