%% Identify movies


dir_vid = 'C:\DLC\VideosToProcess\3450';
file_vid = dir(fullfile(dir_vid, '3450*.avi'));


%% Prep to load movies
cell_vid = cell(numel(file_vid), 1);
widths = nan(size(cell_vid));
heights = nan(size(cell_vid));
for i_file = 1:numel(file_vid)
    cell_vid{i_file} = VideoReader(fullfile(dir_vid, file_vid(i_file).name));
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
%     h = text(grid_axes(i_file), 10, 10, );
    h_text(i_file) = text(grid_axes(i_file), 10, 10, sprintf('%s', file_vid(i_file).name));
end
set(h_text, 'Color', [1 0 0]);
set(h_text, 'FontSize', 16);
set(grid_axes, 'YDir', 'reverse', 'XTick', [], 'YTick', []);
axis(grid_axes, 'equal');
axis(grid_axes, 'tight');

%% Start extracting/saving frames
vid_write = VideoWriter(fullfile(dir_vid, 'CamusCombineVid.avi'));
open(vid_write);

max_frame = cell_vid{1}.FrameRate*60*1;
idx_frame = round(1:cell_vid{1}.FrameRate * 1:max_frame);

tic;
for i_frame = 1:numel(idx_frame)
    for i_file = 1:numel(file_vid)
        if idx_frame(i_frame) <= cell_vid{i_file}.NumFrames
            frame = read(cell_vid{i_file}, idx_frame(i_frame));
            h_img(i_file).CData = frame;
            h_text(i_file).String = sprintf('%s %d', file_vid(i_file).name, idx_frame(i_frame));
        end
    end
    % Write each frame to the file.
    currFrame = getframe(gcf);
    writeVideo(vid_write, currFrame);
    TimeUpdate(i_frame, numel(idx_frame), 100);
end
close(vid_write);
fprintf('Done\n\n');
