%% Clear all
clear all
clc

%% Load DeepLabCut data
% dir_dlc_dataset = 'C:\DLC\Camus-S-2023-12-14\labeled-data\';
% dir_dlc_dataset = 'C:\DLC\Camus-S-2023-12-22\labeled-data\';
dir_dlc_dataset = '\\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects\DLC\Camus-S-2023-12-22\labeled-data\';
dir_sub = dir(dir_dlc_dataset);
dir_sub = dir_sub(~startsWith({dir_sub.name}, '.'));
old_scorer = 'C';
new_scorer = 'S';
file_csv_old = ['CollectedData_' old_scorer '.csv'];
file_csv_new = ['CollectedData_' new_scorer '.csv'];
t_sub = TimeCounter(numel(dir_sub));
for i_sub = 1:numel(dir_sub)
    delete(fullfile(dir_dlc_dataset, dir_sub(i_sub).name, '*.h5'));

    % Load csv file
    full_file_csv_old = fullfile(dir_dlc_dataset, dir_sub(i_sub).name, file_csv_old);
    if exist(full_file_csv_old, 'file')
        opts = detectImportOptions(full_file_csv_old);
        opts.VariableNamingRule = 'preserve';
        opts.VariableTypes = repmat({'char'}, 1, numel(opts.VariableTypes));
        opts.DataLines = [1 Inf];
        tbl = readcell(full_file_csv_old, opts);
    
        for i_row = 1:size(tbl, 1)
            for i_col = 1:size(tbl, 2)
                if ismissing(tbl{i_row, i_col})
                    tbl{i_row, i_col} = '';
                end
            end
        end
        row_individuals = startsWith(tbl(:, 1), 'individuals');
        mask_mouse2 = startsWith(tbl(row_individuals, :), 'mouse2');
        tbl(:, mask_mouse2) = [];
        tbl(row_individuals, :) = [];
        % Change scorer name
        tbl(1, strcmp(tbl(1, :), old_scorer)) = {new_scorer};
    
        full_file_csv_new = fullfile(dir_dlc_dataset, dir_sub(i_sub).name, file_csv_new);
        writecell(tbl, full_file_csv_new);
        delete(full_file_csv_old);
    end
    t_sub = t_sub.UpdateStep();
end
