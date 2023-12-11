%% Clear all
clear all
clc

%% Load DeepLabCut data
dir_dlc_dataset = 'C:\DLC\Camus-C-2023-08-30\training-datasets\iteration-0\UnaugmentedDataSet_CamusAug30';
file_csv = 'CollectedData_C.csv';
opts = detectImportOptions(fullfile(dir_dlc_dataset, file_csv));
opts.VariableNamesLine = 3;
opts.VariableTypes(4:end) = repmat({'double'}, 1, numel(opts.VariableTypes(4:end)));
tbl_dlc = readtable(fullfile(dir_dlc_dataset, file_csv), opts);

opts.VariableNamesLine = 2;
opts.VariableTypes(4:end) = repmat({'double'}, 1, numel(opts.VariableTypes(4:end)));
tbl_dlc_head = readtable(fullfile(dir_dlc_dataset, file_csv), opts);

%% ID body parts
idx_col_parts = 4:2:size(tbl_dlc, 2);
name_parts = tbl_dlc.Properties.VariableNames(idx_col_parts);
sum_parts = sum(~isnan(tbl_dlc{:, name_parts}), 1);

% for i_part = 1:numel(name_parts)
%     fprintf('%s\t%d\n', name_parts{i_part}, sum_parts(i_part));
% end
% fprintf('\n');

%% Combine mouse 1 and mouse 2 parts
idx_mouse1 = find(startsWith(tbl_dlc_head.Properties.VariableNames(idx_col_parts), 'mouse1'));
idx_mouse2 = find(startsWith(tbl_dlc_head.Properties.VariableNames(idx_col_parts), 'mouse2'));
idx_single = find(startsWith(tbl_dlc_head.Properties.VariableNames(idx_col_parts), 'single'));

for i_part = 1:numel(idx_mouse1)
    fprintf('%20s\t%4d\t(Mouse1=%4d + Mouse2=%4d)\n', name_parts{idx_mouse1(i_part)} ...
        , sum_parts(idx_mouse1(i_part)) + sum_parts(idx_mouse2(i_part)) ...
        , sum_parts(idx_mouse1(i_part)), sum_parts(idx_mouse2(i_part)));
end
fprintf('\n');

for i_part = 1:numel(idx_single)
    fprintf('%20s\t%4d\n', name_parts{idx_single(i_part)}, sum_parts(idx_single(i_part)));
end
fprintf('\n');
