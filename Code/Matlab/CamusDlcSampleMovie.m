%% Identify session and video data
name_lightdark = 'Dark';
name_substance = {'None'};
camus_dir = CamusDir();
dir_spreadsheet = camus_dir.spreadsheet;
[tbl_sub, tbl_session] = CamusIdentifyInjections(dir_spreadsheet, name_substance, name_lightdark, name_mouse);
hour_post = 1; hour_pre = -1;
tbl_sub = CamusIdentifyVideos(tbl_sub, hour_post, hour_pre);
[~, idx_sort] = sort(tbl_sub.Substance); % Alphabetical by Substance name
tbl_sub = tbl_sub(idx_sort, :);
tbl_sub = tbl_sub(1, :);

%% Load Camus frame timestamp info from csv
tbl_sub = CamusIdentifyFrameTimestamps(tbl_sub);

%% Define output dir
dir_target = fullfile(camus_dir.data_parent, 'Fig');
if ~exist(dir_target, 'dir')
    mkdir(dir_target);
end

%% Load DLC data
dir_server_parent = camus_dir.data_parent;
for i_row = 1:size(tbl_sub, 1)
    dir_server_sub = fullfile(dir_server_parent, tbl_sub.MouseID{i_row});
    cell_file_avi = tbl_sub.file_session{i_row};
    num_file_avi = numel(cell_file_avi);
    cell_table = cell(num_file_avi, 1);
    fprintf('\n%3d/%3d: Mouse %s (%d files)\n', i_row, size(tbl_sub, 1), tbl_sub.MouseID{i_row}, num_file_avi);
    t_file = TimeCounter(numel(tbl_sub.file_csv{i_row}), 1, 'File');
    for i_file = 1:num_file_avi  % No major speedup with parfor, neither on first loop nor second, and on third cache-ing? dominates
        source_filename = fullfile(dir_server_sub, cell_file_avi{i_file});
        [file_dir, file_name, file_ext] = fileparts(source_filename);
        file_dlc_csv = dir(sprintf('%sDLC*.csv', fullfile(file_dir, file_name)));
        % What to do if more than 1 type of DLC analysis: choose most recent, this occurs when DLC models have been updated, with a new name, and rerun
        if numel(file_dlc_csv) > 1
            [~, idx] = sort([file_dlc_csv.datenum], 'descend');
            fprintf('Found %d files for %s, using newest %s\n', numel(file_dlc_csv), file_name, file_dlc_csv(idx(1)).name);
            file_dlc_csv = file_dlc_csv(idx(1));
        elseif numel(file_dlc_csv) < 1
            fprintf('Found %d files for %s, skipping\n', numel(file_dlc_csv), file_name);
            continue;
        end
        cell_table{i_file} = DlcLoadCsv(fullfile(file_dir, file_dlc_csv.name));
    end
end

%% Find relevant files for each session: Only for single mouse currently
[mouseid, ~, hash_mouseid] = unique(tbl_sub.MouseID);
for i_mouse = 1:max(hash_mouseid)
    % Now process datetimes of each session for this mouse
    idx_session_mouse = find(hash_mouseid == i_mouse);
    dir_vid = cell(numel(idx_session_mouse), 1);
    file_vid = cell(numel(idx_session_mouse), 1);
    name_session = cell(numel(idx_session_mouse), 1);
    dts_frame_session = cell(numel(idx_session_mouse), 1);
    for i_session = 1:numel(idx_session_mouse)
        idx_session = idx_session_mouse(i_session);
        dir_vid{i_session} = tbl_sub.dir_vid{idx_session};
        file_vid{i_session} = tbl_sub.file_session{idx_session};
        name_session{i_session} = tbl_sub.Substance{idx_session};
        % Redefine time according to session timing
        dts_frame_session{i_session} = tbl_sub.dts_frame{idx_session} - tbl_sub.dts_session(idx_session);
    end
end

%% Identify relevant frames
% Synchronize based on session time
ts_start_overall = seconds(0);
ts_end_overall = hours(hour_post);
ts_step = seconds(10); % problem with 3450, seconds 10, around 1959? 5:26:10-20, i_session=3; seconds 20, 3562 / 19:46:40, i_session=1
ts_all = ts_start_overall:ts_step:ts_end_overall;
idx_frames = cell(numel(dts_frame_session), 1);
for i_session = 1:numel(dts_frame_session)
    idx_frames{i_session} = interp1(dts_frame_session{i_session}, 1:numel(dts_frame_session{i_session}), ts_all, 'nearest');
end

%% Prep to load one at a time and keep index. All movies at once takes too long
cell_vid = cell(numel(file_vid), 1);
idx_vid_loaded = nan(size(cell_vid));
widths = nan(size(cell_vid));
heights = nan(size(cell_vid));
tic_session = tic;
for i_session = 1:numel(file_vid)
    idx_vid_loaded(i_session) = 1;
    cell_vid{i_session} = VideoReader(fullfile(dir_vid{i_session}, file_vid{i_session}{idx_vid_loaded(i_session)}));
    widths(i_session) = cell_vid{i_session}.Width;
    heights(i_session) = cell_vid{i_session}.Height;
end

%% Prep image grid for output
num_row = 1;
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
    % h_text(i_file) = text(grid_axes(i_file), 5, 15, sprintf('%s %s', mouseid{i_mouse}, name_session{i_file}));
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
else
    ts_div = ts_all;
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
% Dlc points
tbl_dlc = cell_table{1};
p_thresh = 0.6;
dlc_p = tbl_dlc{:, 3:3:end} > p_thresh;
dlc_x = tbl_dlc{:, 1:3:end};
dlc_y = tbl_dlc{:, 2:3:end};

for i_ts = 1:numel(ts_all)
    if 0 == ts_div(i_ts) || ts_div(i_ts) > idx_current_movie
        if idx_current_movie > 0
            close(vid_write);
        end
        idx_current_movie = idx_current_movie + 1;
        % vid_write = VideoWriter(fullfile(dir_target, sprintf('%s-CamusCombine_Hours%03.0fto%03.0f.avi', ...
        % mouseid{i_mouse}, hours(ts_start_movie(idx_current_movie)), hours(ts_end_movie(idx_current_movie)))));
        % open(vid_write);
    end
    for i_session = 1:numel(file_vid)
        if ~isnan(idx_frames{i_session}(i_ts))
            % Check what movie the frame belongs to
            idx_frame_overall = idx_frames{i_session}(i_ts);
            idx_vid_for_frame = tbl_sub.idx_vid_for_frame{i_session}(idx_frame_overall);
            if idx_vid_for_frame ~= idx_vid_loaded(i_session)
                fprintf('Changing video for ts %d, session %d: ', i_ts, i_session);
                idx_vid_loaded(i_session) = idx_vid_for_frame;

                % Delete just current cell_vid objects
                delete(cell_vid{i_session});
                cell_vid{i_session} = [];
                temp_cell_vid = cell_vid;
                clear cell_vid; % based on matlab online doc code for VideoReader
                cell_vid = cell(numel(file_vid), 1);
                for j_session = [1:i_session-1, i_session+1:numel(temp_cell_vid)]
                    cell_vid(j_session) = temp_cell_vid(j_session);
                end
                clear temp_cell_vid;
                fprintf('Old vid obj deleted... ');
                cell_vid{i_session} = VideoReader(fullfile(dir_vid{i_session}, file_vid{i_session}{idx_vid_loaded(i_session)}));
                fprintf('New vid obj opened\n');

                % % Clear all cell_vid objects
                % clear cell_vid;
                % fprintf('Old vid obj deleted... ');
                % cell_vid = cell(numel(file_vid), 1);
                % for j_session = 1:numel(file_vid)
                %     cell_vid{j_session} = VideoReader(fullfile(dir_vid{j_session}, file_vid{j_session}{idx_vid_loaded(j_session)}));
                % end
                % fprintf('New vid obj opened\n');

                % Next step is within the table?

                % Failing in R2022b on certain files much of the way in, 
                % something building up and needs to be cleared? 
                % Works if immediately clear and reopen, but did not seem to work using try/catch?!
            end

            try % Failing in R2022b on certain files much of the way in, something building up and needs to be cleared?
                frame = read(cell_vid{i_session}, tbl_sub.idx_frame_in_vid{i_session}(idx_frame_overall));
            catch
                for j_session = 1:numel(file_vid)
                    delete(cell_vid{j_session});
                end
                % Clear all cell_vid objects
                clear cell_vid;
                fprintf('Try/Catch: Old vid obj deleted... ');
                cell_vid = cell(numel(file_vid), 1);
                for j_session = 1:numel(file_vid)
                    cell_vid{j_session} = VideoReader(fullfile(dir_vid{j_session}, file_vid{j_session}{idx_vid_loaded(j_session)}));
                end
                fprintf('Try/Catch: New vid obj opened\n');
                try
                    frame = read(cell_vid{i_session}, tbl_sub.idx_frame_in_vid{i_session}(idx_frame_overall));
                catch
                    % 3450_20231011-070555_Cam00.avi, NumFrames: 176587,
                    % but can't get 176579:?! No more frames available to read from file.
                    % persisted despite second reload, 
                    % will have to skip such frames
                    continue;
                end
            end
            if exist('h_pt', 'var')
                delete(h_pt);
            end
            h_img(i_session).CData = frame;
            % h_text(i_session).String = sprintf('%s (%s) %s %s', ...
            %     string(ts_all(i_ts), 'hh:mm:ss'), ...
            %     string(tbl_sub.dts_frame{i_session}(idx_frame_overall), 'h:mm a'), ...
            %     mouseid{i_mouse}, name_session{i_session});

            % Overlay DLC data
            idx_temp = tbl_sub.idx_frame_in_vid{i_session}(idx_frame_overall);
            hold on;
            for i_pt = 1:size(dlc_p, 2)
                if dlc_p(idx_temp, i_pt) > 0.6
                    h_pt(i_pt) = plot(dlc_x(idx_temp, i_pt), dlc_y(idx_temp, i_pt), '.r');
                    set(h_pt(i_pt), 'MarkerSize', 20);
                end
            end
        end
    end
    filename_out = fullfile('D:\KimchiLab Dropbox\Eyal Kimchi\Research\Grants\OtherPeople\PuneetOpal_R01_2024\Frames', sprintf('%06d', idx_temp));
    saveas(gcf,filename_out, 'png');
    % ExportPNG(filename_out);
    % Write each frame to the file.
    % fprintf('Get frame ');
    % currFrame = getframe(gcf);
    % imwrite(currFrame, filename_out);
    % fprintf('Write video ');
    % writeVideo(vid_write, currFrame);
    % TimeUpdate(i_ts, numel(ts_all), 100);
end
close(vid_write);
fprintf('Done\n\n');
