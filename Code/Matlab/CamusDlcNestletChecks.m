% CamusDlcNestletChecks
% dir_tbl = 'C:\Users\Eyal\OneDrive - Northwestern University\Animal Research\Camus Paper';
dir_tbl = 'C:\Users\ekimc\OneDrive - Northwestern University\Animal Research\Camus Paper';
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

    col_nest = tbl_dlc.Properties.VariableNames(startsWith(tbl_dlc.Properties.VariableNames, 'Nest'));
    col_nest = col_nest(endsWith(col_nest, '_likelihood'));

    for i_image = 1:numel(idx_movie)
        cell_token = regexp(tbl_result.Image{idx_movie(i_image)}, 'img(\d*).png', 'tokens');
        num_image = str2double(cell_token{1});
        tbl_result(idx_movie(i_image), col_nest) = tbl_dlc(num_image, col_nest);
    end
end

%% Quick screen of images for labeling?
dir_dlc_labeled_data = '\\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects\DLC\Camus-C-2023-08-30\labeled-data';
sub_dir = dir(dir_dlc_labeled_data);
sub_dir = sub_dir([sub_dir.isdir]);
sub_dir = sub_dir(~endsWith({sub_dir.name}, '_labeled'));
sub_dir = sub_dir(~startsWith({sub_dir.name}, '.'));

clf;
for i_sub = 1:numel(sub_dir)
    file_png = dir(fullfile(dir_dlc_labeled_data, sub_dir(i_sub).name, '*.png'));
    for i_pic = 1:numel(file_png)
        img = imread(fullfile(file_png(i_pic).folder, file_png(i_pic).name));
        image(img);
        set(gca, 'XTick', [], 'YTick', [], 'Box', 'off');
        score_input = 0;
        while score_input < 1 && score_input > 5
            score_input = input('Nest Score (1-5, Deacon)? ');
        end
        i_row = size(tbl_result, 1) + 1;
        tbl_result.Movie{i_row} = sub_dir(i_sub).name;
        tbl_result.Image{i_row} = file_png(i_pic).name;
        tbl_result.NestScore_1_5_(i_row) = score_input;
    end
end
