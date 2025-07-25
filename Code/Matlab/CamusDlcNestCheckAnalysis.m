%% Add script directory/folder
% Get Path of current script, which should be in a GitHub folder
addpath(fileparts(matlab.desktop.editor.getActiveFilename));
addpath(fileparts(mfilename('fullpath')));
filePath = matlab.desktop.editor.getActiveFilename;
[str_match, idx_start, idx_end] = regexpi(filePath, 'GitHub', 'match');
github_dir = filePath(1:idx_end);
addpath(fullfile(github_dir, 'KimchiLabUtil', 'Matlab', 'Plot'));


%% Define dir/folders
dir_tbl = '\\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects\Camus\Nesting Camus';
dir_file_tbl = dir(fullfile(dir_tbl, 'CamusDlcNestChecks*.xlsx'));

file_tbl = dir_file_tbl(end).name;
% file_tbl = dir_file_tbl(i_file).name;
fullfile_tbl = fullfile(dir_tbl, file_tbl);
if exist(fullfile_tbl, 'file')
    tbl_result = readtable(fullfile_tbl);
else
    tbl_result = table();
end
dir_dlc_labeled_data = '\\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects\DLC\Camus-C-2023-08-30\labeled-data';

%% Show Interrater reliability
tbl_result = readtable(fullfile(dir_tbl, file_tbl));
[~, idx_unique] = unique(tbl_result(:, {'Movie', 'Image', 'Scorer'}));
[name_scorer, ~, hash_scorer] = unique(tbl_result.Scorer);
tbl_unique = tbl_result(idx_unique, :);
tbl_unique.DateTimeScored = [];
tbl_wide = unstack(tbl_unique, {'NestScore'}, {'Scorer'});

i_plot = 0;
for i_scorer = 1:numel(name_scorer)
    for j_scorer = i_scorer+1:numel(name_scorer)
        i_plot = i_plot+1;
        subplot(1, numel(name_scorer)*(numel(name_scorer)-1)/2, i_plot);
        confusionchart(tbl_wide.(name_scorer{i_scorer}), tbl_wide.(name_scorer{j_scorer}))
        ylabel(name_scorer{i_scorer});
        xlabel(name_scorer{j_scorer});
    end
end

%% Calculate interrater reliability: Krippendorff's Alpha for multiple raters, ordinal data, missing data
% >0.8 probably ok to use: https://www.sciencedirect.com/science/article/pii/S2215016123005411
data = tbl_wide{:, name_scorer}';
alpha = krippendorff_alpha(data, 'ordinal');
fprintf('%s: %.3f\n', file_tbl, alpha);


% %% tbl_wide discrepancies
% num_scorers = sum(~isnan(tbl_wide{:, name_scorer}), 2);
% mask_multi_score = find(num_scorers > 1);
% % flag discrepancies
% mask_discrepancy = false(size(tbl_wide, 1), 1);
% for i_scorer = 1:numel(name_scorer)
%     for j_scorer = i_scorer+1:numel(name_scorer)
%         mask_discrepancy = mask_discrepancy | ...
%             (~isnan(tbl_wide.(name_scorer{i_scorer})) & ~isnan(tbl_wide.(name_scorer{j_scorer})) & tbl_wide.(name_scorer{i_scorer}) ~= tbl_wide.(name_scorer{j_scorer}));
%     end
% end
% tbl_wide(mask_discrepancy, :);
% idx_disc = find(mask_discrepancy);
% clf;
% for i_disc = 1:numel(idx_disc)
%     subj_name = find(tbl_wide.Movie{idx_disc(i_disc)} == '_', 1);
%     subj_name = subj_name(1:end-1);
%     file_png = fullfile(dir_dlc_labeled_data, subj_name, tbl_wide.Movie{idx_disc(i_disc)}, tbl_wide.Image{idx_disc(i_disc)});
%     img = imread(file_png);
%     image(img);
%     set(gca, 'XTick', [], 'YTick', [], 'Box', 'off');
%     axis equal tight;
%     tbl_wide(idx_disc(i_disc), :)
%     pause;
% end

% %% specific discrepancies
% % mask_discrepancy = tbl_wide.Eyal == 3 & tbl_wide.Riya == 2;
% % mask_discrepancy = tbl_wide.Eyal == 2 & tbl_wide.Riya == 3;
% % mask_discrepancy = tbl_wide.Tushya == 2 & tbl_wide.Riya == 3;
% mask_discrepancy = tbl_wide.Tushya == 3 & tbl_wide.Riya == 2;
% idx_disc = find(mask_discrepancy)
% for i_disc = 1:numel(idx_disc)
%     subj_name = find(tbl_wide.Movie{idx_disc(i_disc)} == '_', 1);
%     subj_name = subj_name(1:end-1);
%     file_png = fullfile(dir_dlc_labeled_data, subj_name, tbl_wide.Movie{idx_disc(i_disc)}, tbl_wide.Image{idx_disc(i_disc)});
%     try
%         img = imread(file_png);
%         image(img);
%         set(gca, 'XTick', [], 'YTick', [], 'Box', 'off');
%         axis equal tight;
%         tbl_wide(idx_disc(i_disc), :)
%         pause;
%     catch
%         fprintf('File does not exist\n');
%     end
% end


%% Load up prior labeled data
dir_dlc_labeled_data = '\\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects\DLC\Camus-C-2023-08-30\labeled-data';
filename_collected_data = 'CollectedData_C.csv';
[movie_names, ~, hash_movie] = unique(tbl_wide.Movie);
for i_movie = 1:max(hash_movie)
    idx_movie = find(hash_movie == i_movie);
    name_movie = movie_names{i_movie};
    file_collected_data = fullfile(dir_dlc_labeled_data, name_movie, filename_collected_data);
    if exist(file_collected_data, "file")
        opt = detectImportOptions(file_collected_data);
        opt.VariableNamesLine = 3;
        tbl_collected = readtable(file_collected_data, opt);
        for i_image = 1:numel(idx_movie)
            temp_data = tbl_collected.NestletSquareCenter(strcmpi(tbl_collected.Var3, tbl_wide.Image{idx_movie(i_image)}));
            flag_nestlet = isnumeric(temp_data) && numel(temp_data) && ~isnan(temp_data);
            tbl_wide.LabelerNestletPresent(idx_movie(i_image)) = flag_nestlet;

            temp_data = tbl_collected(strcmpi(tbl_collected.Var3, tbl_wide.Image{idx_movie(i_image)}), {'NestN', 'NestNE', 'NestE', 'NestSE', 'NestS', 'NestSW', 'NestW', 'NestNW'});
            mask_valid = ~ismissing(temp_data);
            temp_data = [temp_data{:, mask_valid}];
            if numel(temp_data)
                num_nest = sum(~isnan(temp_data));
            else
                num_nest = 0;
            end
            tbl_wide.LabelerNumNestPointsPresent(idx_movie(i_image)) = num_nest;
        end
    end
end

%% Rater reliability with prior label
i_plot = 0;
for i_scorer = 1:numel(name_scorer)
    i_plot = i_plot+1;
    subplot(2, numel(name_scorer), i_plot);
    confusionchart(tbl_wide.(name_scorer{i_scorer}), double(tbl_wide.LabelerNestletPresent));
    ylabel(name_scorer{i_scorer});
    xlabel('DlcLabeler');

    subplot(2, numel(name_scorer), i_plot + numel(name_scorer));
    confusionchart(tbl_wide.(name_scorer{i_scorer}), double(tbl_wide.LabelerNumNestPointsPresent));
    ylabel(name_scorer{i_scorer});
    xlabel('DlcLabeler');
end

%% Load up Camus dlc data
dir_camus = '\\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects\Camus\DataCamus';
t_movie = TimeCounter(max(hash_movie));
for i_movie = 1:max(hash_movie)
    idx_movie = find(hash_movie == i_movie);
    name_movie = movie_names{i_movie};
    % subj_name = name_movie(1:strfind(name_movie, '_')-1);
    subj_name = name_movie(1:find(name_movie == '_', 1)-1);
    files_csv = dir(fullfile(dir_camus, subj_name, sprintf('%sDLC_*.csv', name_movie)));
    if numel(files_csv)
        tbl_dlc = DlcLoadCsv(fullfile(files_csv(end).folder, fullfile(files_csv(end).name)));

        col_nest = tbl_dlc.Properties.VariableNames(startsWith(tbl_dlc.Properties.VariableNames, 'Nest'));
        col_nest = col_nest(endsWith(col_nest, '_likelihood'));

        for i_col = 1:numel(col_nest)
            if 0==sum(strcmpi(tbl_wide.Properties.VariableNames, col_nest{i_col}))
                tbl_wide.(col_nest{i_col}) = nan(size(tbl_wide, 1), 1);
            end
        end

        for i_image = 1:numel(idx_movie)
            cell_token = regexp(tbl_wide.Image{idx_movie(i_image)}, 'img(\d*).png', 'tokens');
            num_image = str2double(cell_token{1}) + 1;
            tbl_wide(idx_movie(i_image), col_nest) = tbl_dlc(num_image, col_nest);
        end
    end
    t_movie = t_movie.UpdateStep();
end

%% Histograms of likelihood scores
clear hist_data
bin_edges = 0:0.05:1;
for i_col = 1:numel(col_nest)
    [hist_data(i_col, :), edges] = histcounts(tbl_wide.(col_nest{i_col}), bin_edges);
end
clf;
% plot(edges(2:end), hist_data);
norm_data = bsxfun(@rdivide, hist_data, sum(hist_data, 2));
imagesc(norm_data);
colorbar();
clim([0 1]);
axis tight;
set(gca, 'YTick', 1:size(hist_data, 1), 'YTickLabel', col_nest);
set(gca, 'TickLabelInterpreter', 'none');
set(gca, 'XTick', 0.5:numel(bin_edges)+0.5, 'XTickLabel', bin_edges);
mean(mean(norm_data(:, 2:end-1), 2))


%% Heat map by score(r)s
boundaries = [0.1 0.98 0.1 0.93];
clf;
[grid_raster, grid_peth] = AxesPeth(1, numel(name_scorer), boundaries);
clear plotset
plotset.colors = {ColorPicker('red'); ColorPicker('orange'); ColorPicker('green'); ColorPicker('blue'); ColorPicker('purple'); ColorPicker('black')};
plotset.line_color_sep = ColorPicker('red');
plotset.flag_sort = true;

i_plot = 0;
for i_scorer = 1:numel(name_scorer)
    % i_plot = i_plot+1;
    % subplot(1, numel(name_scorer), i_plot);
    tbl_temp = tbl_wide(~isnan(tbl_wide.(name_scorer{i_scorer})), :);
    [sort_val, idx_sort] = sort(tbl_temp.(name_scorer{i_scorer}));
    tbl_temp = tbl_temp(idx_sort, :);
    mask_valid = sort_val > 0 & ~isnan(tbl_temp.(name_scorer{i_scorer}));
    tbl_temp = tbl_temp(mask_valid, :);
    temp_data = tbl_temp{:, col_nest};
    nest_mean_likelihood = mean(tbl_temp{:, col_nest(2:end)}, 2, 'omitnan');
    temp_data = [temp_data, nest_mean_likelihood];
    plotset.x_lim = [0.5 size(temp_data, 2) + 0.5];
    plotset.groups = sort_val(mask_valid);
    plotset.sort_vals = 1-tbl_temp.NestletSquareCenter_likelihood;
    % plotset.sort_vals = nest_mean_likelihood;

    [grid_raster(i_scorer), grid_peth(i_scorer), plotset] = PlotRastersImagePethStruct(temp_data, [], plotset, grid_raster(i_scorer), grid_peth(i_scorer));
    title(grid_raster(i_scorer), name_scorer{i_scorer});

    % imagesc(tbl_temp{:, col_nest});
    % ylabel(name_scorer{i_scorer});
    % xlabel('DlcLabeler');
end


%% Plot as summary stats
tbl_temp = tbl_wide(~isnan(tbl_wide.('Consensus')), :);
% data_nestlet = tbl_wide.NestletSquareCenter_likelihood;
data_nest = tbl_wide{:, col_nest(~startsWith(col_nest, 'Nestlet'))};
data_nest = mean(data_nest, 2, 'omitnan');
tbl_wide.NestLikelihood = data_nest;

tbl_temp = tbl_wide;
tbl_temp = tbl_temp(tbl_temp.Consensus > 0, :);

clf;
plotset = struct;
plotset.density_bandwith = 0.05;
plotset.avg_type = 'median';

plotset.x_lim = [0.5 6];
subplot(2, 1, 1);
[vals, plotset] = PlotTableGroupDataStruct(tbl_temp, 'NestletSquareCenter_likelihood', 'Consensus', [], plotset);
% , field_major, field_minor, plotset
xlabel('Consensus Deacon Nest Score');
ylabel(sprintf('Nestlet\nKeypoint Likelihood'));
ylim([0 1]);
set(gca, 'FontSize', 18);

subplot(2, 1, 2);
[vals, plotset] = PlotTableGroupDataStruct(tbl_temp, 'NestLikelihood', 'Consensus', [], plotset);
xlabel('Consensus Deacon Nest Score');
ylabel(sprintf('Mean Nest\nKeypoint Likelihoods'));
ylim([0 1]);
set(gca, 'FontSize', 18);

% Export Figure
dir_export = 'C:\Users\ekimc\OneDrive - Northwestern University\Animal Research\Camus System\Camus Paper\FirstDraft\Figures\Supplementary\Supplementary Figures';
ExportPicFullOrient(fullfile(dir_export, 'NestValidation'));

%% Export to R for ZOIB LME

col_export = {'Movie', 'Image', 'Consensus', 'NestletSquareCenter_likelihood', 'NestLikelihood'};
tbl_export = tbl_temp;
tbl_export = tbl_export(:, col_export);

mouse_names = regexp(tbl_export.Movie, '^[A-Za-z\d]*', 'match', 'ignorecase');
tbl_export.Mouse = vertcat(mouse_names{:});

dir_export = 'C:\Users\ekimc\OneDrive - Northwestern University\Animal Research\Camus System\Camus Paper\FirstDraft\Data';
file_export = sprintf('NestValidation-%s', DateTimestamp);
writetable(tbl_export, fullfile(dir_export, file_export));
