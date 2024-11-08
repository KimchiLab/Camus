%% Add script directory/folder
addpath(fileparts(matlab.desktop.editor.getActiveFilename));
addpath(fileparts(mfilename('fullpath')));

%% Check dir
camus_dir = CamusDir();
dir_sub = dir(camus_dir.data_parent);
dir_sub = dir_sub([dir_sub.isdir]);
% dir_sub = dir_sub(~contains({dir_sub.name}, '.'));
dir_sub = dir_sub(~contains({dir_sub.name}, {'Test', 'Summary', '.'}));

%% Check files
% num_avi = cell(numel(dir_sub), 1);
% num_dlc = cell(numel(dir_sub), 1);
tbl_sub = table;
tbl_sub.SubName = {dir_sub.name}';
t_sub = TimeCounter(size(dir_sub, 1), 1, 'Subdir');
for i_sub = 1:numel(dir_sub)
    file_avi = dir(fullfile(camus_dir.data_parent, dir_sub(i_sub).name, '*.avi'));
%     num_avi{i_sub} = numel(file_avi);
    tbl_sub.NumAvi(i_sub) = numel(file_avi);
    tbl_sub.FileAvi{i_sub} = {file_avi.name}';
    tbl_sub.ByteAvi{i_sub} = vertcat(file_avi.bytes);
    mask_dlc_any = false(numel(file_avi), 1);
    mask_dlc_spec = false(numel(file_avi), 1);
    avi_num_frame = nan(numel(file_avi), 1);
    dlc_num_frame = nan(numel(file_avi), 1);
    t_file = TimeCounter(numel(file_avi), 1, 'File');
    dir_sub_name = dir_sub(i_sub).name;
    dir_parent = camus_dir.data_parent;
    dlc_spec = 'DLC_resnet50_CamusDec22shuffle7_950000';
    parfor i_file = 1:numel(file_avi)
    % for i_file = 1:numel(file_avi)
        % Check for csv file for each avi file
        [~, file_mat] = fileparts(file_avi(i_file).name);

        % For any DLC model:
        file_dlc = dir(fullfile(dir_parent, dir_sub_name, [file_mat 'DLC_*.csv']));
        mask_dlc_any(i_file) = numel(file_dlc) > 0;

        % For specific DLC model:
        file_dlc = dir(fullfile(dir_parent, dir_sub_name, [file_mat dlc_spec '.csv']));
        mask_dlc_spec(i_file) = numel(file_dlc) > 0;

        % %% Check frames in each avi file: VERY SLOW!!!
        % obj = VideoReader(fullfile(file_avi(i_file).folder, file_avi(i_file).name));
        % avi_num_frame(i_file) = obj.NumFrames;
        % clear obj;

        % %% Check frames in DLC: SLOW!!! ~24sec per file, likely hundreds in each folder. 
        % % Main speed limitation likely network
        % if numel(file_dlc) > 0
        %     filename_dlc = fullfile(file_dlc(end).folder, file_dlc(end).name);
        %     % https://www.mathworks.com/matlabcentral/answers/81137-pre-determining-the-number-of-lines-in-a-text-file
        %     fid = fopen(filename_dlc, 'rt');
        %     chunksize = 1e6; % read chuncks of 1MB at a time
        %     numRows = 0;
        %     while ~feof(fid)
        %        ch = fread(fid, chunksize, '*uchar');
        %        if isempty(ch)
        %            break
        %        end
        %        numRows = numRows + sum(ch == newline());
        %     end
        %     fclose(fid);
        %     dlc_num_frame(i_file) = numRows - 3;
        % end

        % t_file = t_file.UpdateStep; % Removed in order to use parfor
    end

    tbl_sub.AviNumFrame{i_sub} = avi_num_frame;
    tbl_sub.DlcNumFrame{i_sub} = dlc_num_frame;
    tbl_sub.MaskDlcSpec{i_sub} = mask_dlc_spec;
    tbl_sub.MaskDlcAny{i_sub} = mask_dlc_any;
    tbl_sub.NumCsvSpec(i_sub) = sum(mask_dlc_spec);
    tbl_sub.NumCsvAny(i_sub) = sum(mask_dlc_any);
    tbl_sub.SumByte(i_sub) = sum(tbl_sub.ByteAvi{i_sub});
    fprintf('(%3d/%3d) %s: %4d/%4d\n', i_sub, numel(dir_sub), dir_sub(i_sub).name, tbl_sub.NumCsvSpec(i_sub), tbl_sub.NumAvi(i_sub));
    t_sub = t_sub.UpdateStep;
end

%% Files done vs remaining
fprintf('%d/%d (%.3f)\n', sum(tbl_sub.NumCsvAny), sum(tbl_sub.NumAvi), sum(tbl_sub.NumCsvAny) / sum(tbl_sub.NumAvi));
fprintf('%d/%d (%.3f)\n', sum(tbl_sub.NumCsvSpec), sum(tbl_sub.NumAvi), sum(tbl_sub.NumCsvSpec) / sum(tbl_sub.NumAvi));

tbl_sub.NumToProcessSpec = tbl_sub.NumAvi - tbl_sub.NumCsvSpec;

mask_missing_spec = tbl_sub.NumCsvSpec < tbl_sub.NumAvi;
tbl_sub(mask_missing_spec, {'SubName', 'NumAvi', 'NumCsvSpec', 'NumToProcessSpec'})


%% Save table
file_save = fullfile(camus_dir.data_parent, sprintf('TblCamusCheckDlc-%s', DateTimestamp()));
save(file_save, "tbl_sub");
fprintf('Saved as %s\n', file_save);


%% Reload data if needed
% file_mat = 'TblCamusCheckDlc-20240528-124133.mat';
file_mat = file_save;
load(fullfile(camus_dir.data_parent, file_mat));

%% Look at frame number discrepancies
num_frame_expect = [
    30 * 60 * 60; % 1 hour at 30fps
    30 * 60 * 60 * 2 + 1; % 2 hr + 1 extra frame, early recordings
    ];

tbl_check = table;
i_row_check = 0;
warning('off', 'MATLAB:table:RowsAddedExistingVars')
for i_row = 1:size(tbl_sub, 1)
    avi_num_frame = tbl_sub.AviNumFrame{i_row};
    avi_num_byte = tbl_sub.ByteAvi{i_row};
    dlc_num_frame = tbl_sub.DlcNumFrame{i_row};
    idx_mismatch = find(~ismember(dlc_num_frame, num_frame_expect) & tbl_sub.MaskDlc{i_row});
    for i_mismatch = 1:numel(idx_mismatch)
        % fprintf('FrameDlc=%12d, ByteAvi=%12d\n', dlc_num_frame(idx_mismatch(i_mismatch)), avi_num_byte(idx_mismatch(i_mismatch)));
        i_row_check = i_row_check+1;
        tbl_check{i_row_check, 'DlcFrame'} = dlc_num_frame(idx_mismatch(i_mismatch));
        tbl_check{i_row_check, 'AviByte'} = avi_num_byte(idx_mismatch(i_mismatch));
        tbl_check{i_row_check, 'FileAvi'} = tbl_sub.FileAvi{i_row}(idx_mismatch(i_mismatch));
        tbl_check{i_row_check, 'MaskDlc'} = tbl_sub.MaskDlc{i_row}(idx_mismatch(i_mismatch));
        tbl_check{i_row_check, 'SubName'} = tbl_sub.SubName(i_row);
    end
end
dlc_num_frame = vertcat(tbl_sub.DlcNumFrame{:});
warning('on', 'MATLAB:table:RowsAddedExistingVars')

file_save = sprintf('TblCamusCheckDlcMismatch-%s', DateTimestamp());
writetable(tbl_check, fullfile(camus_dir.data_parent, file_save));
fprintf('Saved as %s in %s\n', file_save, camus_dir.data_parent);

%% Go through files
t_row = TimeCounter(size(tbl_check, 1));
for i_row = 1:size(tbl_check, 1)
    [~, file_mask] = fileparts(tbl_check.FileAvi{i_row});
    file_mask = fullfile(camus_dir.data_parent, tbl_check.SubName{i_row}, [file_mask 'DLC_resnet*.*']);
    dir_temp = dir(file_mask);
    % fprintf('delete %s\n', file_mask);
    if numel(dir_temp)
        % Delete DLC data for flagged files? % delete(file_mask); %%% CAREFUL--DO NOT DO THIS!!! better to rename or move/archive
    end
    t_row = t_row.UpdateStep();
end
