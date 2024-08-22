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
