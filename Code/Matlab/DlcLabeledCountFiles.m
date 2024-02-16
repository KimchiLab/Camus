%% Clear all
clear all
clc

%% Load DeepLabCut data
project = 'Camus-C-2023-08-30';
dir_dlc = fullfile('C:', 'DLC');
dir_dlc_project = fullfile(dir_dlc, project);
dir_dlc_label = fullfile(dir_dlc_project, 'labeled-data');

dir_sub = dir(dir_dlc_label);
dir_sub = dir_sub([dir_sub.isdir]);
dir_sub = dir_sub(~startsWith({dir_sub.name}, '.'));

%% Go through sub dir
num_extract = zeros(size(dir_sub, 1), 1);
num_labeled = zeros(size(dir_sub, 1), 1);
for i_sub = 1:numel(dir_sub)
    dir_sub_name = fullfile(dir_dlc_label, dir_sub(i_sub).name);
    num_extract(i_sub) = numel(dir(fullfile(dir_sub_name, '*.png')));
    dir_csv = dir(fullfile(dir_sub_name, 'CollectedData_*.csv'));
    if numel(dir_csv) > 1
        fprintf('Error: more than 1 csv file in %s\n', dir_csv);
    elseif numel(dir_csv) == 1
        file_csv = dir_csv.name;
        tbl_collected = readtable(fullfile(dir_sub_name, file_csv));
        num_labeled(i_sub) = size(tbl_collected, 1);
    end
end

min_frames = 10;

fprintf('Not fully extracted:\n')
% fprintf('%s %d\n', dir_sub(num_extract < min_frames).name, num_extract(num_extract < min_frames));
fprintf('%s\n', dir_sub(num_extract < min_frames).name);
fprintf('\n');

fprintf('Not fully labeled:\n')
% fprintf('%s %d\n', dir_sub(num_labeled < min_frames).name, num_labeled(num_labeled < min_frames));
fprintf('%s\n', dir_sub(num_labeled < min_frames).name);
fprintf('\n');
