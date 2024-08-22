% CamusDlcNestChecks
%% Add script directory/folder
addpath(fileparts(matlab.desktop.editor.getActiveFilename));
addpath(fileparts(mfilename('fullpath')));

%% Define dir/folders
dir_tbl = '\\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects\Camus\Nesting Camus';
file_example = 'NestScoreExamplesDeacon.png';
img_example = imread(fullfile(dir_tbl, file_example));

dir_dlc_labeled_data = '\\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects\DLC\Camus-C-2023-08-30\labeled-data';

% Load and combine all files with prior labeling
dir_file_tbl = dir(fullfile(dir_tbl, 'CamusDlcNestChecks*.xlsx'));
tbl_result = table();
for i_file = 1:numel(dir_file_tbl)
    file_tbl = dir_file_tbl(i_file).name;
    fullfile_tbl = fullfile(dir_tbl, file_tbl);
    if exist(fullfile_tbl, 'file')
        tbl_temp = readtable(fullfile_tbl);
        tbl_result = [tbl_result; tbl_temp];
    end
end
% fullfile_tbl will end up as the last file, which is appropriate

% Eliminate older duplicates
tbl_result = unique(tbl_result);
% tbl_result = unique(tbl_result(:, {'Movie', 'Image'}));

%% Quick screen of images for labeling?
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
if sum(strcmpi(tbl_result.Properties.VariableNames, 'Scorer'))
    check_scorer = sum(strcmpi(tbl_result.Scorer, name_scorer)) > 0;
else
    check_scorer = false;
end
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
    '5. A (near) perfect nest: >90% of the Nestlet is torn and the nest is a crater, with walls higher than mouse body height for >50% of its circumference.'
    '1? -> 5? -> 4? -> 2? -> 3?'};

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
    flag_data_changed = false;
    file_png = dir(fullfile(dir_dlc_labeled_data, sub_dir(i_sub).name, '*.png'));
    fprintf('\nMovie %3d of %3d: %s\n', i_sub, numel(sub_dir), sub_dir(i_sub).name);
    idx_rand = randperm(numel(file_png));
    % Randomize pic order
    for i_pic = 1:numel(file_png)
        fprintf('Image %3d of %3d (random order)', i_pic, numel(file_png));
        % Check if this file has been labeled by this scorer
        if sum(strcmpi(tbl_result.Properties.VariableNames, 'Movie'))
            mask_movie_img = strcmpi(tbl_result.Movie, sub_dir(i_sub).name) ...
                & strcmpi(tbl_result.Image, file_png(idx_rand(i_pic)).name);
            mask_scorer = strcmpi(tbl_result.Scorer, name_scorer);
            mask_double_scorer = numel(unique(tbl_result.Scorer(mask_movie_img))) > 1;
            if sum(mask_movie_img & (mask_scorer | mask_double_scorer))
                fprintf(' Already scored\n');
                continue;
            end
        end
        fprintf('\n');
        img = imread(fullfile(file_png(idx_rand(i_pic)).folder, file_png(idx_rand(i_pic)).name));
        image(img);
        set(gca, 'XTick', [], 'YTick', [], 'Box', 'off');
        axis equal tight;
        fprintf('%s\n', text_nest{:});
        score_input = NaN;
        while isempty(score_input) || isnan(score_input) || (score_input < 1 && score_input > 5)
            score_input = input('Nest Score (1-5, Deacon; 0 if unscorable for any reason, Ctrl-C to stop)? ');
        end
        i_row = size(tbl_result, 1) + 1;
        tbl_result.Movie{i_row} = sub_dir(i_sub).name;
        tbl_result.Image{i_row} = file_png(idx_rand(i_pic)).name;
        tbl_result.NestScore(i_row) = score_input;
        tbl_result.Scorer{i_row} = name_scorer;
        tbl_result.DateTimeScored(i_row) = datetime();
        flag_data_changed = true;
    end
    % At end of each movie write table to save a little time and try to minimize collisions?
    % But read and write to make sure no overwriting
    % Reload table in case other changes have been made to it during this time
    if flag_data_changed
        if exist(fullfile_tbl, 'file')
            tbl_temp = readtable(fullfile_tbl);
            if numel(tbl_temp)
                tbl_diff = setdiff(tbl_temp, tbl_result);
            else
                tbl_diff = table();
            end
        else
            tbl_diff = table();
        end
        % Add any unique rows from tbl_temp to tbl_result, then save
        tbl_result = [tbl_result; tbl_diff];
        writetable(tbl_result, fullfile(dir_tbl, file_tbl));
    end
end
warning('on', 'MATLAB:table:RowsAddedExistingVars');

% %% Interrater reliability
% tbl_result = readtable(fullfile(dir_tbl, file_tbl), 'Sheet', 'Results');
% [~, idx_unique] = unique(tbl_result(:, {'Movie', 'Image', 'Scorer'}));
% [name_scorer, ~, hash_scorer] = unique(tbl_result.Scorer);
% tbl_unique = tbl_result(idx_unique, :);
% tbl_unique.DateTimeScored = [];
% tbl_wide = unstack(tbl_unique, {'NestScore'}, {'Scorer'});
%
% i_plot = 0;
% for i_scorer = 1:numel(name_scorer)
%     for j_scorer = i_scorer+1:numel(name_scorer)
%         i_plot = i_plot+1;
%         subplot(1, 3, i_plot);
%         confusionchart(tbl_wide.(name_scorer{i_scorer}), tbl_wide.(name_scorer{j_scorer}))
%         ylabel(name_scorer{i_scorer});
%         xlabel(name_scorer{j_scorer});
%     end
% end
%
% % %% tbl_wide discrepancies
% % num_scorers = sum(~isnan(tbl_wide{:, {'Eyal', 'Riya', 'Tushya'}}), 2);
% % mask_multi_score = find(num_scorers > 1);
% % % tbl_wide(mask_multi_score, :)
% % mask_discrepancy = (~isnan(tbl_wide.Eyal) & ~isnan(tbl_wide.Riya) & tbl_wide.Eyal ~= tbl_wide.Riya) | ...
% %     (~isnan(tbl_wide.Eyal) & ~isnan(tbl_wide.Tushya) & tbl_wide.Eyal ~= tbl_wide.Tushya) | ...
% %     (~isnan(tbl_wide.Tushya) & ~isnan(tbl_wide.Riya) & tbl_wide.Tushya ~= tbl_wide.Riya);
% % tbl_wide(mask_discrepancy, :);
% % idx_disc = find(mask_discrepancy);
% % for i_disc = 1:numel(idx_disc)
% %     subj_name = find(tbl_wide.Movie{idx_disc(i_disc)} == '_', 1);
% %     subj_name = subj_name(1:end-1);
% %     file_png = fullfile(dir_dlc_labeled_data, subj_name, tbl_wide.Movie{idx_disc(i_disc)}, tbl_wide.Image{idx_disc(i_disc)});
% %     try
% %         img = imread(file_png);
% %         image(img);
% %         set(gca, 'XTick', [], 'YTick', [], 'Box', 'off');
% %         axis equal tight;
% %         tbl_wide(idx_disc(i_disc), :)
% %         pause;
% %     catch
% %         fprintf('File does not exist\n');
% %     end
% % end
%
% % %% specific discrepancies
% % % mask_discrepancy = tbl_wide.Eyal == 3 & tbl_wide.Riya == 2;
% % % mask_discrepancy = tbl_wide.Eyal == 2 & tbl_wide.Riya == 3;
% % % mask_discrepancy = tbl_wide.Tushya == 2 & tbl_wide.Riya == 3;
% % mask_discrepancy = tbl_wide.Tushya == 3 & tbl_wide.Riya == 2;
% % idx_disc = find(mask_discrepancy)
% % for i_disc = 1:numel(idx_disc)
% %     subj_name = find(tbl_wide.Movie{idx_disc(i_disc)} == '_', 1);
% %     subj_name = subj_name(1:end-1);
% %     file_png = fullfile(dir_dlc_labeled_data, subj_name, tbl_wide.Movie{idx_disc(i_disc)}, tbl_wide.Image{idx_disc(i_disc)});
% %     try
% %         img = imread(file_png);
% %         image(img);
% %         set(gca, 'XTick', [], 'YTick', [], 'Box', 'off');
% %         axis equal tight;
% %         tbl_wide(idx_disc(i_disc), :)
% %         pause;
% %     catch
% %         fprintf('File does not exist\n');
% %     end
% % end
%
%
% %% Load up prior labeled data
% dir_dlc_labeled_data = '\\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects\DLC\Camus-C-2023-08-30\labeled-data';
% filename_collected_data = 'CollectedData_C.csv';
% [movie_names, ~, hash_movie] = unique(tbl_wide.Movie);
% for i_movie = 1:max(hash_movie)
%     idx_movie = find(hash_movie == i_movie);
%     name_movie = movie_names{i_movie};
%     file_collected_data = fullfile(dir_dlc_labeled_data, name_movie, filename_collected_data);
%     if exist(file_collected_data, "file")
%         opt = detectImportOptions(file_collected_data);
%         opt.VariableNamesLine = 3;
%         tbl_collected = readtable(file_collected_data, opt);
%         for i_image = 1:numel(idx_movie)
%             temp_data = tbl_collected.NestletSquareCenter(strcmpi(tbl_collected.Var3, tbl_wide.Image{idx_movie(i_image)}));
%             flag_nestlet = isnumeric(temp_data) && numel(temp_data) && ~isnan(temp_data);
%             tbl_wide.LabelerNestletPresent(idx_movie(i_image)) = flag_nestlet;
%         end
%     end
% end
%
% %% Interrater reliability with prior label
% i_plot = 0;
% for i_scorer = 1:numel(name_scorer)
%     i_plot = i_plot+1;
%     subplot(1, numel(name_scorer), i_plot);
%     confusionchart(tbl_wide.(name_scorer{i_scorer}), double(tbl_wide.LabelerNestletPresent));
%     ylabel(name_scorer{i_scorer});
%     xlabel('DlcLabeler');
% end
%
% %% Load up Camus dlc data
% dir_camus = '\\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects\Camus\DataCamus';
% t_movie = TimeCounter(max(hash_movie));
% for i_movie = 1:max(hash_movie)
%     idx_movie = find(hash_movie == i_movie);
%     name_movie = movie_names{i_movie};
%     subj_name = name_movie(1:strfind(name_movie, '_')-1);
%     files_csv = dir(fullfile(dir_camus, subj_name, sprintf('%sDLC_*.csv', name_movie)));
%     if numel(files_csv)
%         tbl_dlc = DlcLoadCsv(fullfile(files_csv(end).folder, fullfile(files_csv(end).name)));
%
%         col_nest = tbl_dlc.Properties.VariableNames(startsWith(tbl_dlc.Properties.VariableNames, 'Nest'));
%         col_nest = col_nest(endsWith(col_nest, '_likelihood'));
%
%         for i_col = 1:numel(col_nest)
%             if 0==sum(strcmpi(tbl_wide.Properties.VariableNames, col_nest{i_col}))
%                 tbl_wide.(col_nest{i_col}) = nan(size(tbl_wide, 1), 1);
%             end
%         end
%
%         for i_image = 1:numel(idx_movie)
%             cell_token = regexp(tbl_wide.Image{idx_movie(i_image)}, 'img(\d*).png', 'tokens');
%             num_image = str2double(cell_token{1}) + 1;
%             tbl_wide(idx_movie(i_image), col_nest) = tbl_dlc(num_image, col_nest);
%         end
%     end
%     t_movie = t_movie.UpdateStep();
% end
%
% %% Compare Nestlet data
% clear hist_data
% for i_col = 1:numel(col_nest)
%     [hist_data(i_col, :), edges] = histcounts(tbl_wide.(col_nest{i_col}), 10);
% end
% clf;
% plot(edges(2:end), hist_data);
% axis tight;
%
% mean(mean(hist_data(:, 2:end-1), 2))
%
% %% Heat map by scores
%
% clf;
% [grid_raster, grid_peth] = AxesPeth(1, numel(name_scorer));
%
% i_plot = 0;
% for i_scorer = 1:numel(name_scorer)
%     % i_plot = i_plot+1;
%     % subplot(1, numel(name_scorer), i_plot);
%     tbl_temp = tbl_wide(~isnan(tbl_wide.(name_scorer{i_scorer})), :);
%     [sort_val, idx_sort] = sort(tbl_temp.(name_scorer{i_scorer}));
%     tbl_temp = tbl_temp(idx_sort, :);
%     temp_data = tbl_temp{:, col_nest};
%     plotset.groups = sort_val;
%
%     [grid_raster(i_scorer), grid_peth(i_scorer), plotset] = PlotRastersImagePethStruct(temp_data, [], plotset, grid_raster(i_scorer), grid_peth(i_scorer));
%
%     % imagesc(tbl_temp{:, col_nest});
%     % ylabel(name_scorer{i_scorer});
%     % xlabel('DlcLabeler');
% end
