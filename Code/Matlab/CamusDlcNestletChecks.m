% CamusDlcNestletChecks
dir_tbl = 'C:\Users\Eyal\OneDrive - Northwestern University\Animal Research\Camus Paper';
file_tbl = 'NestletLabelChecks.xlsx';
tbl_result = readtable(fullfile(dir_tbl, file_tbl), 'Sheet', 'Results');

%% Load up prior labeled data
dir_dlc_labeled_data = '\\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects\DLC\Camus-C-2023-08-30\labeled-data';
filename_collected_data = 'CollectedData_C.csv';
[movie_names, ~, hash_movie] = unique(tbl_result.Movie);
for i_movie = 1:max(hash_movie)
    idx_movie = find(hash_movie == i_movie);
    name_movie = movie_names{i_movie};
    file_collected_data = fullfile(dir_dlc_labeled_data, name_movie, filename_collected_data);
    opt = detectImportOptions(file_collected_data);
    opt.VariableNamesLine = 3;
    tbl_collected = readtable(file_collected_data, opt);
    for i_image = 1:numel(idx_movie)
        flag_nestlet = ~isnan(tbl_collected.NestletSquareCenter(strcmpi(tbl_collected.Var3, tbl_result.Image{idx_movie(i_image)})));
        tbl_result.LabelerNestPresent_1_0_(idx_movie(i_image)) = flag_nestlet;
    end
end

%% Load up Camus dlc data
dir_camus = '\\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects\Camus\DataCamus';
for i_movie = 1:max(hash_movie)
    idx_movie = find(hash_movie == i_movie);
    name_movie = movie_names{i_movie};
    subj_name = name_movie(1:strfind(name_movie, '_')-1);
    files_csv = dir(fullfile(dir_camus, subj_name, sprintf('%sDLC_*.csv', name_movie)));
    tbl_dlc = DlcLoadCsv(fullfile(files_csv(end).folder, fullfile(files_csv(end).name)));
    for i_image = 1:numel(idx_movie)
        cell_token = regexp(tbl_result.Image{idx_movie(i_image)}, 'img(\d*).png', 'tokens');
        num_image = str2double(cell_token{1});
        p_nestlet = tbl_dlc.NestletSquareCenter_likelihood(num_image);
        tbl_result.DLCNestLikelihood(idx_movie(i_image)) = p_nestlet;
    end
end