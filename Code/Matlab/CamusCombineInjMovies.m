%% Identify injection and video data
name_lightdark = 'Dark';
% name_substance = {'Sal', 'Scop', 'LPS'};
name_substance = {'Sal'};
% name_mouse = {'3454'};
name_mouse = {};
camus_dir = CamusDir();
dir_spreadsheet = camus_dir.spreadsheet;
[tbl_sub, tbl_inj] = CamusIdentifyInjections(dir_spreadsheet, name_substance, name_lightdark, name_mouse);
hour_post = 72; hour_pre = -0.5;
tbl_sub = CamusIdentifyVideos(tbl_sub, hour_post, hour_pre);
[~, idx_sort] = sort(tbl_sub.Substance); % Alphabetical by Substance name
tbl_sub = tbl_sub(idx_sort, :);

%% Load Camus frame timestamp info from csv
tbl_sub = CamusIdentifyFrameTimestamps(tbl_sub);
% for i_row = 1:size(tbl_sub, 1)
%     tbl_sub(i_row, :) = CamusIdentifyFrameTimestamps(tbl_sub(i_row, :));
% end

%% Define output dir
dir_target = fullfile(camus_dir.data_parent, 'Summary');
if ~exist(dir_target, 'dir')
    mkdir(dir_target);
end

%% Find relevant files for each injection: Only for single mouse currently
[mouseid, ~, hash_mouseid] = unique(tbl_sub.MouseID);
for i_mouse = 1:max(hash_mouseid)
    % Now process datetimes of each injection for this mouse
    idx_inj_mouse = find(hash_mouseid == i_mouse);
    dir_vid = cell(numel(idx_inj_mouse), 1);
    file_vid = cell(numel(idx_inj_mouse), 1);
    name_inj = cell(numel(idx_inj_mouse), 1);
    dts_frame_inj = cell(numel(idx_inj_mouse), 1);
    for i_inj = 1:numel(idx_inj_mouse)
        idx_inj = idx_inj_mouse(i_inj);
        dir_vid{i_inj} = tbl_sub.dir_vid{idx_inj};
        file_vid{i_inj} = tbl_sub.file_inj{idx_inj};
        name_inj{i_inj} = tbl_sub.Substance{idx_inj};
        % Redefine time according to injection timing
        dts_frame_inj{i_inj} = tbl_sub.dts_frame{idx_inj} - tbl_sub.dts_inj(idx_inj);
    end
end

%% Identify relevant frames
% Synchronize based on injection time
ts_start_overall = seconds(0);
ts_end_overall = hours(hour_post);
ts_step = seconds(10); % problem with 3450, seconds 10, around 1959? 5:26:10-20, i_inj=3; seconds 20, 3562 / 19:46:40, i_inj=1
ts_all = ts_start_overall:ts_step:ts_end_overall;
idx_frames = cell(numel(dts_frame_inj), 1);
for i_inj = 1:numel(dts_frame_inj)
    idx_frames{i_inj} = interp1(dts_frame_inj{i_inj}, 1:numel(dts_frame_inj{i_inj}), ts_all, 'nearest');
end

%% Prep to load one at a time and keep index. All movies at once takes too long
cell_vid = cell(numel(file_vid), 1);
idx_vid_loaded = nan(size(cell_vid));
widths = nan(size(cell_vid));
heights = nan(size(cell_vid));
tic_inj = tic;
for i_inj = 1:numel(file_vid)
    idx_vid_loaded(i_inj) = 1;
    cell_vid{i_inj} = VideoReader(fullfile(dir_vid{i_inj}, file_vid{i_inj}{idx_vid_loaded(i_inj)}));
    widths(i_inj) = cell_vid{i_inj}.Width;
    heights(i_inj) = cell_vid{i_inj}.Height;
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

grid_axes = AxesGrid(num_row, num_col, boundaries, margins)'; % Transpose to go across row first, rather than down column first
clear h_img h_text;
for i_file = 1:numel(file_vid)
    h_img(i_file) = image(grid_axes(i_file), zeros(heights(i_file), widths(i_file), 3));
    h_text(i_file) = text(grid_axes(i_file), 5, 15, sprintf('%s %s', mouseid{i_mouse}, name_inj{i_file}));
end
set(h_text, 'Color', [1 0 0]);
set(h_text, 'FontSize', 16);
set(grid_axes, 'YDir', 'reverse', 'XTick', [], 'YTick', []);
axis(grid_axes, 'equal');
axis(grid_axes, 'tight');


%% Cap movie duration limits
duration_per_movie = hours(12);
% duration_per_movie = hours(1); % Try not to make less than an hour for naming purposes below?
if duration_per_movie < ts_all(end)
    ts_div = ts_all / duration_per_movie;
end
ts_start_movie = ts_start_overall:duration_per_movie:ts_end_overall-eps;
if numel(ts_start_movie) > 1
    if ts_start_movie(end) - ts_start_movie(end-1) == duration_per_movie
        ts_start_movie = ts_start_movie(1:end-1);
    end
end
if 1 == numel(ts_start_movie)
    ts_end_movie = ts_end_overall;
else
    ts_end_movie = [ts_start_movie(2:end), ts_end_overall];
end
idx_current_movie = 0;

%% Start extracting/saving frames
tic;
for i_ts = 1:numel(ts_all)
    if 0 == ts_div(i_ts) || ts_div(i_ts) > idx_current_movie
        if idx_current_movie > 0
            close(vid_write);
        end
        idx_current_movie = idx_current_movie + 1;
        vid_write = VideoWriter(fullfile(dir_target, sprintf('%s-CamusCombine_Hours%03.0fto%03.0f.avi', ...
            mouseid{i_mouse}, hours(ts_start_movie(idx_current_movie)), hours(ts_end_movie(idx_current_movie)))));
        open(vid_write);
    end
    for i_inj = 1:numel(file_vid)
        if ~isnan(idx_frames{i_inj}(i_ts))
            % Check what movie the frame belongs to
            idx_frame_overall = idx_frames{i_inj}(i_ts);
            idx_vid_for_frame = tbl_sub.idx_vid_for_frame{i_inj}(idx_frame_overall);
            if idx_vid_for_frame ~= idx_vid_loaded(i_inj)
                fprintf('Changing video for ts %d, inj %d: ', i_ts, i_inj);
                idx_vid_loaded(i_inj) = idx_vid_for_frame;

                % Delete just current cell_vid objects
                delete(cell_vid{i_inj});
                cell_vid{i_inj} = [];
                temp_cell_vid = cell_vid;
                clear cell_vid; % based on matlab online doc code for VideoReader
                cell_vid = cell(numel(file_vid), 1);
                for j_inj = [1:i_inj-1, i_inj+1:numel(temp_cell_vid)]
                    cell_vid(j_inj) = temp_cell_vid(j_inj);
                end
                clear temp_cell_vid;
                fprintf('Old vid obj deleted... ');
                cell_vid{i_inj} = VideoReader(fullfile(dir_vid{i_inj}, file_vid{i_inj}{idx_vid_loaded(i_inj)}));
                fprintf('New vid obj opened\n');

                % % Clear all cell_vid objects
                % clear cell_vid;
                % fprintf('Old vid obj deleted... ');
                % cell_vid = cell(numel(file_vid), 1);
                % for j_inj = 1:numel(file_vid)
                %     cell_vid{j_inj} = VideoReader(fullfile(dir_vid{j_inj}, file_vid{j_inj}{idx_vid_loaded(j_inj)}));
                % end
                % fprintf('New vid obj opened\n');

                % Next step is within the table?

                % Failing in R2022b on certain files much of the way in, 
                % something building up and needs to be cleared? 
                % Works if immediately clear and reopen, but did not seem to work using try/catch?!
            end

            try % Failing in R2022b on certain files much of the way in, something building up and needs to be cleared?
                frame = read(cell_vid{i_inj}, tbl_sub.idx_frame_in_vid{i_inj}(idx_frame_overall));
            catch
                for j_inj = 1:numel(file_vid)
                    delete(cell_vid{j_inj});
                end
                % Clear all cell_vid objects
                clear cell_vid;
                fprintf('Try/Catch: Old vid obj deleted... ');
                cell_vid = cell(numel(file_vid), 1);
                for j_inj = 1:numel(file_vid)
                    cell_vid{j_inj} = VideoReader(fullfile(dir_vid{j_inj}, file_vid{j_inj}{idx_vid_loaded(j_inj)}));
                end
                fprintf('Try/Catch: New vid obj opened\n');
                try
                    frame = read(cell_vid{i_inj}, tbl_sub.idx_frame_in_vid{i_inj}(idx_frame_overall));
                catch
                    % 3450_20231011-070555_Cam00.avi, NumFrames: 176587,
                    % but can't get 176579:?! No more frames available to read from file.
                    % persisted despite second reload, 
                    % will have to skip such frames
                    continue;
                end
            end
            h_img(i_inj).CData = frame;
            h_text(i_inj).String = sprintf('%s (%s) %s %s', ...
                string(ts_all(i_ts), 'hh:mm:ss'), ...
                string(tbl_sub.dts_frame{i_inj}(idx_frame_overall), 'h:mm a'), ...
                mouseid{i_mouse}, name_inj{i_inj});
        end
    end
    % Write each frame to the file.
    % fprintf('Get frame ');
    currFrame = getframe(gcf);
    % fprintf('Write video ');
    writeVideo(vid_write, currFrame);
    TimeUpdate(i_ts, numel(ts_all), 100);
end
close(vid_write);
fprintf('Done\n\n');
