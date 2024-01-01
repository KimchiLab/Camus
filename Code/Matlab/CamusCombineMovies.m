%% Load injection data
name_lightdark = 'Dark';
name_substance = {'Sal', 'Scop', 'LPS'};
[tbl_sub, tbl_inj] = CamusIdentifyInjections(name_substance, name_lightdark);
tbl_sub = CamusIdentifyVideos(tbl_sub);

%% Define output dir
dir_target = '\\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects\Camus\DataCamus\Summary';
if ~exist(dir_target, 'dir')
    mkdir(dir_target);
end

%% Find relevant files for each injection: Only for single mouse currently
[mouseid, ~, hash_mouseid] = unique(tbl_sub.MouseID);
% for i_mouse = 1:max(hash_mouseid)
for i_mouse = 1
    % Now process datetimes of each injection for this mouse
    idx_inj_mouse = find(hash_mouseid == i_mouse);
    dir_vid = cell(numel(idx_inj_mouse), 1);
    file_vid= cell(numel(idx_inj_mouse), 1);
    name_inj = cell(numel(idx_inj_mouse), 1);
    for i_inj = 1:numel(idx_inj_mouse)
        idx_inj = idx_inj_mouse(i_inj);
        dir_vid{i_inj} = tbl_sub.dir_vid{idx_inj};
        file_vid{i_inj} = tbl_sub.file_inj{idx_inj};
        name_inj{i_inj} = tbl_sub.Substance{idx_inj};
    end
end
fprintf('\n');

%% Prep to load movies
cell_vid = cell(numel(file_vid), 1);
widths = nan(size(cell_vid));
heights = nan(size(cell_vid));
for i_file = 1:numel(file_vid)
    cell_vid{i_file} = VideoReader(fullfile(dir_vid{i_file}, file_vid{i_file}{1}));
    widths(i_file) = cell_vid{i_file}.Width;
    heights(i_file) = cell_vid{i_file}.Height;
end

%% Prep image grid for output
num_row = 2;
num_col = ceil(numel(file_vid)/num_row);

close all;
clf;
h_fig = gcf;
h_fig.Color = [0 0 0];
h_fig.Position = [1 1 sum(widths)/num_col, sum(heights)/num_row];
boundaries = [0 1 0 1];
margins = [0 0];

grid_axes = AxesGrid(num_row, num_col, boundaries, margins);
clear h_img h_text;
for i_file = 1:numel(file_vid)
    h_img(i_file) = image(grid_axes(i_file), zeros(cell_vid{i_file}.Height, cell_vid{i_file}.Width, 3));
    h_text(i_file) = text(grid_axes(i_file), 5, 15, sprintf('%s %s', mouseid{i_mouse}, name_inj{i_file}));
end
set(h_text, 'Color', [1 0 0]);
set(h_text, 'FontSize', 16);
set(grid_axes, 'YDir', 'reverse', 'XTick', [], 'YTick', []);
axis(grid_axes, 'equal');
axis(grid_axes, 'tight');

%% Start extracting/saving frames
vid_write = VideoWriter(fullfile(dir_target, sprintf('%s-CamusCombineVid.avi', mouseid{i_mouse})));
open(vid_write);

max_frame = round(cell_vid{1}.FrameRate*60*15); % frame/sec * sec/min & min
num_frame_skip = 30;  % = # x increase in speed
idx_frame = 1:num_frame_skip:max_frame;

% Synchronize based on injection time

tic;
for i_frame = 1:numel(idx_frame)
    for i_file = 1:numel(file_vid)
        if idx_frame(i_frame) <= cell_vid{i_file}.NumFrames
            frame = read(cell_vid{i_file}, idx_frame(i_frame));
            h_img(i_file).CData = frame;
%             h_text(i_file).String = sprintf('%s %d', file_vid(i_file).name, idx_frame(i_frame));
        else
            % Got to next file/frame, keep total frame count and within file frame count
        end
    end
    % Write each frame to the file.
    currFrame = getframe(gcf);
    writeVideo(vid_write, currFrame);
    TimeUpdate(i_frame, numel(idx_frame), 100);
end
close(vid_write);
fprintf('Done\n\n');
