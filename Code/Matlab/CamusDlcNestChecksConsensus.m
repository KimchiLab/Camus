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

%% Setup scoring for discrepancies

name_scorer = 'Consensus';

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
fprintf('\n');


%% Identify discrepancies
tbl_image = unique(tbl_result(:, {'Movie', 'Image'}));
t_image = TimeCounter(size(tbl_image, 1));
for i_image = 1:size(tbl_image, 1)
    mask_movie_img = strcmpi(tbl_result.Movie, tbl_image.Movie(i_image)) ...
        & strcmpi(tbl_result.Image, tbl_image.Image(i_image));
    num_scorer = numel(unique(tbl_result.Scorer(mask_movie_img)));
    flag_consensus = sum(strcmpi(tbl_result.Scorer(mask_movie_img), 'Consensus')) > 0;
    scores = unique(tbl_result.NestScore(mask_movie_img));
    num_scores = numel(scores);
    if num_scorer <= 1
        fprintf('Movie %s, Image %s only has %d scorers, needs to be scored\n', tbl_image.Movie{i_image}, tbl_image.Image{i_image}, num_scorer);
    else
        if ~flag_consensus
            if num_scores > 1
                fprintf('Movie %s, Image %s\n', tbl_image.Movie{i_image}, tbl_image.Image{i_image});
    
                file_png = fullfile(dir_dlc_labeled_data, tbl_image.Movie{i_image}, tbl_image.Image{i_image});
    
                img = imread(file_png);
                image(img);
                set(gca, 'XTick', [], 'YTick', [], 'Box', 'off');
                axis equal tight;
                fprintf('%s\n', text_nest{:});
                fprintf('* Score discrepancy: ');
                fprintf('%d ', scores);
                fprintf('*\n');
                fprintf('Please enter consensus score: \n')
                score_input = NaN;
                while isempty(score_input) || isnan(score_input) || (score_input < 1 && score_input > 5)
                    score_input = input('Nest Score (1-5, Deacon; 0 if unscorable for any reason, Ctrl-C to stop)? ');
                end
                fprintf('\n');
                i_row = size(tbl_result, 1) + 1;
                tbl_result.Movie{i_row} = tbl_image.Movie{i_image};
                tbl_result.Image{i_row} = tbl_image.Image{i_image};
                tbl_result.NestScore(i_row) = score_input;
                tbl_result.Scorer{i_row} = name_scorer;
                tbl_result.DateTimeScored(i_row) = datetime();
            else
                i_row = size(tbl_result, 1) + 1;
                tbl_result.Movie{i_row} = tbl_image.Movie{i_image};
                tbl_result.Image{i_row} = tbl_image.Image{i_image};
                tbl_result.NestScore(i_row) = scores;
                tbl_result.Scorer{i_row} = name_scorer;
                tbl_result.DateTimeScored(i_row) = datetime();
            end
            writetable(tbl_result, fullfile(dir_tbl, file_tbl));
        end
    end
    t_image = t_image.UpdateStep();
end
