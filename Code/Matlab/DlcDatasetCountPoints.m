%% Clear all
clear all
clc

%% Load DeepLabCut data from a collected dataset, not from raw individual files right now
project = 'Camus-S-2023-12-22';
dir_dlc_dataset = fullfile('C:\DLC', project, 'training-datasets\iteration-0\UnaugmentedDataSet_CamusDec22');
dir_csv = dir(fullfile(dir_dlc_dataset, 'CollectedData_*.csv'));
file_csv = dir_csv(end).name;
opts = detectImportOptions(fullfile(dir_dlc_dataset, file_csv));
opts.VariableNamesLine = 3;
opts.VariableTypes(4:end) = repmat({'double'}, 1, numel(opts.VariableTypes(4:end)));
tbl_dlc = readtable(fullfile(dir_dlc_dataset, file_csv), opts);

opts.VariableNamesLine = 2;
opts.VariableTypes(4:end) = repmat({'double'}, 1, numel(opts.VariableTypes(4:end)));
tbl_dlc_head = readtable(fullfile(dir_dlc_dataset, file_csv), opts);

%% Load DeepLabCut data from individual sub files direct labeling
dir_dlc = fullfile('C:', 'DLC');
dir_dlc_project = fullfile(dir_dlc, project);
dir_dlc_label = fullfile(dir_dlc_project, 'labeled-data');

dir_sub = dir(dir_dlc_label);
dir_sub = dir_sub([dir_sub.isdir]);
dir_sub = dir_sub(~startsWith({dir_sub.name}, '.'));

% %% Go through sub dir
tbl_dlc = cell(numel(dir_sub), 1);
tbl_dlc_head = cell(size(tbl_dlc));
for i_sub = 1:numel(dir_sub)
    dir_sub_name = fullfile(dir_dlc_label, dir_sub(i_sub).name);
    dir_csv = dir(fullfile(dir_sub_name, 'CollectedData_*.csv'));
    if numel(dir_csv) > 1
        fprintf('Error: more than 1 csv file in %s\n', dir_csv);
    elseif numel(dir_csv) == 1
        file_csv = dir_csv.name;

        opts = detectImportOptions(fullfile(dir_sub_name, file_csv));
        opts.VariableNamesLine = 3;
        opts.VariableTypes(4:end) = repmat({'double'}, 1, numel(opts.VariableTypes(4:end)));
        tbl_dlc{i_sub} = readtable(fullfile(dir_sub_name, file_csv), opts);
        
        opts.VariableNamesLine = 2;
        opts.VariableTypes(4:end) = repmat({'double'}, 1, numel(opts.VariableTypes(4:end)));
        tbl_dlc_head{i_sub} = readtable(fullfile(dir_sub_name, file_csv), opts);
    end
end

tbl_dlc = vertcat(tbl_dlc{:});
tbl_dlc_head = vertcat(tbl_dlc_head{:}); 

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
