% CamusDlcNestChecks
dir_tbl = '\\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects\Camus\Nesting Camus';
file_tbl = 'CamusDlcNestChecks.xlsx';
tbl_result = readtable(fullfile(dir_tbl, file_tbl), 'Sheet', 'Results');
file_example = 'NestScoreExamplesDeacon.png';
img_example = imread(fullfile(dir_tbl, file_example));

%% Quick screen of images for labeling?
dir_dlc_labeled_data = '\\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects\DLC\Camus-C-2023-08-30\labeled-data';
sub_dir = dir(dir_dlc_labeled_data);
sub_dir = sub_dir([sub_dir.isdir]);
sub_dir = sub_dir(~endsWith({sub_dir.name}, '_labeled'));
sub_dir = sub_dir(~startsWith({sub_dir.name}, '.'));
sub_dir = sub_dir(randperm(numel(sub_dir)));

name_scorer = '';
while isempty(name_scorer)
    name_scorer = input('Whos is scoring? ', 's');
end
% Check if scorer has labeled images before
check_scorer = sum(strcmpi(tbl_result.Scorer, name_scorer)) > 0;
if check_scorer
    fprintf('Welcome back %s!\n', name_scorer);
else
    fprintf('Welcome %s, this looks like your first time scoring!\n', name_scorer);
end

text_nest = {
    '1. Nestlet not noticeably touched (>90% intact).'
    '2. Nestlet partially torn (50–90% intact).'
    '3. Nestlet mostly shredded (<50% intact) but often no identifiable nest site (<90% is within a quarter of the cage floor area); i.e., the cotton is not gathered into a nest but is spread around the cage. The material may sometimes be in a broadly defined nest area, but the critical definition here is that >50% has been shredded.'
    '4. An identifiable but flat nest: >90% of the Nestlet is torn (<10% intact) and the material is gathered into a nest within a quarter of the cage floor area, but the nest is flat, with walls higher than mouse body height (of a mouse curled up on its side) for <50% of its circumference.'
    '5. A (near) perfect nest: >90% of the Nestlet is torn and the nest is a crater, with walls higher than mouse body height for >50% of its circumference.'};

warning('off', 'MATLAB:table:RowsAddedExistingVars');
h = figure;
set(h, 'WindowStyle', 'Docked');
num_row = 4;
% ax_example = subplot(num_row,1,1);
margin = 0.8;
ax_example = axes('Position', [0 margin 1 1-margin]);
image(img_example);
set(gca, 'XTick', [], 'YTick', [], 'Box', 'off');
axis equal tight;
ax_img = axes('Position', [0 0 1 margin]);

for i_sub = 1:numel(sub_dir)
    file_png = dir(fullfile(dir_dlc_labeled_data, sub_dir(i_sub).name, '*.png'));
    fprintf('\nMovie %3d of %3d: %s\n', i_sub, numel(sub_dir), sub_dir(i_sub).name);
    for i_pic = 1:numel(file_png)
        fprintf('Image %3d of %3d', i_pic, numel(file_png));
        % Check if this file has been labeled by this scorer
        mask_movie_img_scorer = strcmpi(tbl_result.Movie, sub_dir(i_sub).name) ...
            & strcmpi(tbl_result.Image, file_png(i_pic).name) ...
            & strcmpi(tbl_result.Scorer, name_scorer);
        if sum(sum(mask_movie_img_scorer))
            fprintf(' Already scored\n');
            continue;
        else
            fprintf('\n');
            img = imread(fullfile(file_png(i_pic).folder, file_png(i_pic).name));
            image(img);
            set(gca, 'XTick', [], 'YTick', [], 'Box', 'off');
            axis equal tight;
            fprintf('%s\n', text_nest{:});
            score_input = NaN;
            while isnan(score_input) || (score_input < 1 && score_input > 5)
                score_input = input('Nest Score (1-5, Deacon; 0 if unscorable for any reason, Ctrl-C to stop)? ');
            end
            i_row = size(tbl_result, 1) + 1;
            tbl_result.Movie{i_row} = sub_dir(i_sub).name;
            tbl_result.Image{i_row} = file_png(i_pic).name;
            tbl_result.NestScore(i_row) = score_input;
            tbl_result.Scorer{i_row} = name_scorer;
            tbl_result.DateTimeScored(i_row) = datetime();
        end
    end
    % At end of each movie write table to save a little time and try to minimize collisions?
    % But read and write to make sure no overwriting
    % Reload table in case other changes have been made to it during this time
    tbl_temp = readtable(fullfile(dir_tbl, file_tbl), 'Sheet', 'Results');
    tbl_diff = setdiff(tbl_temp, tbl_result);
    % Add any unique rows from tbl_temp to tbl_result, then save
    writetable([tbl_result; tbl_diff], fullfile(dir_tbl, file_tbl));
end
warning('on', 'MATLAB:table:RowsAddedExistingVars');

%% Interrater reliability
tbl_result = readtable(fullfile(dir_tbl, file_tbl), 'Sheet', 'Results');
[~, idx_unique] = unique(tbl_result(:, {'Movie', 'Image', 'Scorer'}));
% [name_scorer, ~, hash_scorer] = unique(tbl_result.Scorer);
tbl_unique = tbl_result(idx_unique, :);
tbl_unique.DateTimeScored = [];
tbl_wide = unstack(tbl_unique, {'NestScore'}, {'Scorer'});

i_plot = 0;
for i_scorer = 1:numel(name_scorer)
    for j_scorer = i_scorer+1:numel(name_scorer)
        i_plot = i_plot+1;
        subplot(1, 3, i_plot);
        confusionchart(tbl_wide.(name_scorer{i_scorer}), tbl_wide.(name_scorer{j_scorer}))
        xlabel(name_scorer{i_scorer});
        ylabel(name_scorer{j_scorer});
    end
end

% %% Load up prior labeled data
% dir_dlc_labeled_data = '\\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects\DLC\Camus-C-2023-08-30\labeled-data';
% filename_collected_data = 'CollectedData_C.csv';
% [movie_names, ~, hash_movie] = unique(tbl_result.Movie);
% for i_movie = 1:max(hash_movie)
%     idx_movie = find(hash_movie == i_movie);
%     name_movie = movie_names{i_movie};
%     file_collected_data = fullfile(dir_dlc_labeled_data, name_movie, filename_collected_data);
%     opt = detectImportOptions(file_collected_data);
%     opt.VariableNamesLine = 3;
%     tbl_collected = readtable(file_collected_data, opt);
%     for i_image = 1:numel(idx_movie)
%         flag_nestlet = ~isnan(tbl_collected.NestletSquareCenter(strcmpi(tbl_collected.Var3, tbl_result.Image{idx_movie(i_image)})));
%         tbl_result.LabelerNestPresent_1_0_(idx_movie(i_image)) = flag_nestlet;
%     end
% end

% %% Load up Camus dlc data
% dir_camus = '\\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects\Camus\DataCamus';
% for i_movie = 1:max(hash_movie)
%     idx_movie = find(hash_movie == i_movie);
%     name_movie = movie_names{i_movie};
%     subj_name = name_movie(1:strfind(name_movie, '_')-1);
%     files_csv = dir(fullfile(dir_camus, subj_name, sprintf('%sDLC_*.csv', name_movie)));
%     tbl_dlc = DlcLoadCsv(fullfile(files_csv(end).folder, fullfile(files_csv(end).name)));
%
%     col_nest = tbl_dlc.Properties.VariableNames(startsWith(tbl_dlc.Properties.VariableNames, 'Nest'));
%     col_nest = col_nest(endsWith(col_nest, '_likelihood'));
%
%     for i_image = 1:numel(idx_movie)
%         cell_token = regexp(tbl_result.Image{idx_movie(i_image)}, 'img(\d*).png', 'tokens');
%         num_image = str2double(cell_token{1});
%         tbl_result(idx_movie(i_image), col_nest) = tbl_dlc(num_image, col_nest);
%     end
% end

