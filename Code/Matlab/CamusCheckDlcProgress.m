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
    for i_file = 1:numel(file_avi)
        % Check csv for each file
        [~, filename] = fileparts(file_avi(i_file).name);
        file_dlc = dir(fullfile(dir_server_parent, dir_sub(i_sub).name, [filename 'DLC_*.csv']));
        mask_dlc(i_file) = numel(file_dlc) > 0;
    end
%     num_csv{i_sub} = sum(mask_dlc);
    tbl_sub.MaskDlc{i_sub} = mask_dlc;
    tbl_sub.NumCsv(i_sub) = sum(mask_dlc);
    tbl_sub.SumByte(i_sub) = sum(tbl_sub.ByteAvi{i_sub});
    fprintf('(%3d/%3d) %s: %4d/%4d\n', i_sub, numel(dir_sub), dir_sub(i_sub).name, tbl_sub.NumCsv(i_sub), tbl_sub.NumAvi(i_sub));
%     t_sub = t_sub.UpdateStep;
end


%% Files done vs remaining
sum(tbl_sub.NumCsv) / sum(tbl_sub.NumAvi)

