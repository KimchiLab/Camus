%% Clear all
clear all
clc


%% Load DeepLabCut data
dir_dlc = '\\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects\Camus\SampleVideo';
files_compare = {
%     '3450_20231005-162642_Cam00'
%     '3450_20231009-102438_Cam00'
%     'K0061_20240603-022522_Cam01'
%     'K0061_20240603-132902_Cam01'
    'K0145_20240522-084133_Cam08'
%     'K0350_20240711-145056_Cam04' % taken out half way
    'K0351_20240709-213411_Cam05'
    };
tbl_data = cell(numel(files_compare), 1);
tic;
for i_file = 1:numel(files_compare)
    % Load csv file
    files_csv = dir(fullfile(dir_dlc, [files_compare{i_file} '*.csv']));
    filename_csv = files_csv(end).name;
    full_file_csv = fullfile(dir_dlc, filename_csv);
    tbl_data{i_file} = DlcLoadCsv(full_file_csv);
end
toc;


%% Plot data
col_check = find(endsWith(tbl_data{1}.Properties.VariableNames, 'likelihood'));

for i_col = 1:numel(col_check)
    fprintf('%20s\t', tbl_data{1}.Properties.VariableNames{col_check(i_col)}(1:end-11));
    for i_data = 1:numel(tbl_data)
        fprintf('%.2f [%.2f-%.2f]\t' ...
            , median(tbl_data{i_data}{:, col_check(i_col)}) ...
            , prctile(tbl_data{i_data}{:, col_check(i_col)}, 25) ...
            , prctile(tbl_data{i_data}{:, col_check(i_col)}, 75));
    end
    fprintf('\n');
end
fprintf('\n');
