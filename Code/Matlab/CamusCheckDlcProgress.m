dir_server_parent = '\\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects\Camus\DataCamus';

%% Check dir
dir_sub = dir(dir_server_parent);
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
    file_avi = dir(fullfile(dir_server_parent, dir_sub(i_sub).name, '*.avi'));
%     num_avi{i_sub} = numel(file_avi);
    tbl_sub.NumAvi(i_sub) = numel(file_avi);
    tbl_sub.FileAvi{i_sub} = {file_avi.name}';
    tbl_sub.ByteAvi{i_sub} = vertcat(file_avi.bytes);
    mask_dlc = false(numel(file_avi), 1);
    avi_num_frame = nan(numel(file_avi), 1);
    dlc_num_frame = nan(numel(file_avi), 1);
    t_file = TimeCounter(numel(file_avi), 1, 'File');
    dir_sub_name = dir_sub(i_sub).name;
    parfor i_file = 1:numel(file_avi)
        % Check for csv file for each avi file
        [~, filename] = fileparts(file_avi(i_file).name);
        file_dlc = dir(fullfile(dir_server_parent, dir_sub_name, [filename 'DLC_*.csv']));
        mask_dlc(i_file) = numel(file_dlc) > 0;

        % %% Check frames in each avi file: VERY SLOW!!!
        % obj = VideoReader(fullfile(file_avi(i_file).folder, file_avi(i_file).name));
        % avi_num_frame(i_file) = obj.NumFrames;
        % clear obj;

        %% Check frames in DLC: SLOW!!! ~24sec per file, likely hundreds in each folder. 
        % Main speed limitation likely network
        if numel(file_dlc) > 0
            filename_dlc = fullfile(file_dlc(end).folder, file_dlc(end).name);
            % https://www.mathworks.com/matlabcentral/answers/81137-pre-determining-the-number-of-lines-in-a-text-file
            fid = fopen(filename_dlc, 'rt');
            chunksize = 1e6; % read chuncks of 1MB at a time
            numRows = 0;
            while ~feof(fid)
               ch = fread(fid, chunksize, '*uchar');
               if isempty(ch)
                   break
               end
               numRows = numRows + sum(ch == newline());
            end
            fclose(fid);
            dlc_num_frame(i_file) = numRows - 3;
        end

        % t_file = t_file.UpdateStep; % Removed in order to use parfor
    end

    tbl_sub.AviNumFrame{i_sub} = avi_num_frame;
    tbl_sub.DlcNumFrame{i_sub} = dlc_num_frame;
    tbl_sub.MaskDlc{i_sub} = mask_dlc;
    tbl_sub.NumCsv(i_sub) = sum(mask_dlc);
    tbl_sub.SumByte(i_sub) = sum(tbl_sub.ByteAvi{i_sub});
    fprintf('(%3d/%3d) %s: %4d/%4d\n', i_sub, numel(dir_sub), dir_sub(i_sub).name, tbl_sub.NumCsv(i_sub), tbl_sub.NumAvi(i_sub));
    t_sub = t_sub.UpdateStep;
end

%% Save table
file_save = fullfile(dir_server_parent, sprintf('TblCamusCheckDlc-%s', DateTimestamp()));
save(file_save, "tbl_sub");
fprintf('Saved as %s\n', file_save);

%% Files done vs remaining
fprintf('%d/%d (%.3f)\n', sum(tbl_sub.NumCsv), sum(tbl_sub.NumAvi), sum(tbl_sub.NumCsv) / sum(tbl_sub.NumAvi));

%% Look at frame number discrepancies
% dlc_num_frame = nan(size(tbl_sub, 1), 1);
% for i_row = 1:size(tbl_sub, 1)
%     avi_num_frame = tbl_sub.AviNumFrame{i_row};
%     dlc_num_frame(i_row) = tbl_sub.DlcNumFrame{i_row};
%     idx_mismatch = find(avi_num_frame ~= dlc_num_frame);
%     for i_mismatch = 1:numel(idx_mismatch)
%         % fprintf('Avi=%d, Dlc=%d\n', avi_num_frame(idx_mismatch(i_mismatch)), dlc_num_frame(idx_mismatch(i_mismatch)));
%     end
% end
% dlc_num_frame = vertcat(tbl_sub.DlcNumFrame{:});
